//===----------------------------------------------------------------------===//
// VEGA-FORK: TargetBackend for Apple AIR (air64) — Metal GPU kernels for the
// Radeon Pro Vega II, on an Intel Mac Pro.
//
// The upstream Metal backend is not published; this is the fork's own,
// written against a hardware-verified golden sample: an .air produced by
// Xcode 15.2's `metal` and proven to load and run on this machine's Vega II
// (spike S1). The profile replicated here, byte-for-byte where it matters:
//
//   target triple  air64-apple-macosx14.2.0
//   air.version    2.6.0        air.language_version  Metal 3.1.0
//   module flags   SDK 14.2, wchar_size 4, frame-pointer 2, air.max_* caps
//   kernels        !air.kernel = {fn, !{}, !args}; buffer args carry
//                  air.buffer/air.location_index == parameter order (the
//                  same order VegaRT binds at launch); trailing builtin
//                  params carry e.g. air.thread_position_in_grid
//   encoding       LLVM-17 bitcode (BitcodeWriter17), opaque pointers
//
// Legalization performed here (the open MetalAIRPass, v1):
//   1. Retarget the module to the AIR triple (datalayout already matches —
//      the stdlib target attr carries the AIR layout string).
//   2. Convert calls to the stdlib's `llvm.air.<builtin>[.dim]` shims into
//      trailing kernel parameters with the right AIR argument metadata.
//   3. Emit !air.kernel argument metadata for the leading parameters
//      (buffers by address space, by-value scalars as-is).
//   4. Stamp the module-level AIR metadata.
//
// Packaging shells out to `xcrun metallib` (precedent: mojo-build already
// shells to `xcrun dsymutil`), which also validates the AIR structurally.
//===----------------------------------------------------------------------===//

#include "KGEN/Compiler/ObjectCompiler.h"
#include "KGEN/Compiler/SaveAsmOutput.h"
#include "KGEN/ToolCommon/CompilationOptions.h"
#include "LLVM/Bitcode/17/BitcodeWriter17.h"
#include "LLVM/Transforms/LLVMIRDowngradePass.h"
#include "LLVM/Transforms/PointerRewriter.h"
#include "Target/Air/AirTraits.h"
#include "KGEN/Compiler/Target/TargetBackend.h"
#include "Target/TargetTraits.h"

#include "mlir/Dialect/LLVMIR/LLVMDialect.h"
#include "mlir/IR/Builders.h"
#include "mlir/IR/BuiltinOps.h"
#include "mlir/IR/Location.h"
#include "llvm/ADT/SmallString.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringExtras.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/DerivedTypes.h"
#include "llvm/IR/Function.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Metadata.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/PassManager.h"
#include "llvm/IR/Verifier.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Transforms/IPO/AlwaysInliner.h"
#include "llvm/Support/FileSystem.h"
#include "llvm/Support/MemoryBuffer.h"
#include "llvm/Support/Path.h"
#include "llvm/Support/Program.h"
#include "llvm/Support/raw_ostream.h"

#include <functional>
#include <optional>
#include <string>

namespace M::KGEN {
namespace {

constexpr const char *kAirTriple = "air64-apple-macosx14.2.0";

/// A filesystem-safe stem for retained artifacts, keyed on the module name.
///
/// Under SplitStrategy::PerExported each module is one kernel, so the module
/// name is what keeps one kernel's retained .ll/.air/.metallib from
/// overwriting another's. The fixed names this replaces meant the LAST kernel
/// of a multi-kernel build silently won, and the survivor could be a kernel
/// that passed while a different one failed.
static std::string artifactStem(llvm::StringRef name) {
  std::string stem;
  for (char c : name) {
    if (llvm::isAlnum(c) || c == '_' || c == '-' || c == '.')
      stem += c;
    else
      stem += '_';
  }
  if (stem.empty() || stem == "." || stem == "..")
    stem = "kernel";
  // A leading '.' hides the file; retained artifacts are for looking at.
  if (stem[0] == '.')
    stem[0] = '_';
  return stem;
}

/// Env-only AIR experiment knobs, dual-prefixed like the runtime's
/// (VEGA_AIR_* first, APPLEGPU_AIR_* accepted so probes written against the
/// sister fork run here). Upstream additionally reads a knob FILE invisible
/// to the kernel cache; deliberately not ported -- a knob this fork cannot
/// see in `ps` output is a knob a stale cache can silently lie about.
static std::optional<std::string> airKnob(llvm::StringRef key) {
  std::string vega = ("VEGA_" + key).str();
  if (const char *v = ::getenv(vega.c_str()))
    return std::string(v);
  std::string apple = ("APPLEGPU_" + key).str();
  if (const char *v = ::getenv(apple.c_str()))
    return std::string(v);
  return std::nullopt;
}
static bool airKnobEnabled(llvm::StringRef key, bool dflt) {
  auto v = airKnob(key);
  if (!v)
    return dflt;
  llvm::StringRef s(*v);
  return !(s == "0" || s.equals_insensitive("off") ||
           s.equals_insensitive("false") || s.equals_insensitive("no"));
}


//===----------------------------------------------------------------------===//
// Builtin shims: the stdlib emits calls to functions named
// `llvm.air.<builtin>` or `llvm.air.<builtin>.<dim>`; AIR wants them as
// trailing kernel parameters carrying metadata.
//===----------------------------------------------------------------------===//

struct BuiltinKind {
  llvm::StringRef shimBase;  // e.g. "thread_position_in_grid"
  llvm::StringRef airTag;    // e.g. "air.thread_position_in_grid"
};

constexpr BuiltinKind kBuiltins[] = {
    {"thread_position_in_grid", "air.thread_position_in_grid"},
    {"thread_position_in_threadgroup", "air.thread_position_in_threadgroup"},
    {"threadgroup_position_in_grid", "air.threadgroup_position_in_grid"},
    {"threads_per_threadgroup", "air.threads_per_threadgroup"},
    {"threads_per_grid", "air.threads_per_grid"},
    {"threadgroups_per_grid", "air.threadgroups_per_grid"},
    {"thread_index_in_simdgroup", "air.thread_index_in_simdgroup"},
    {"simdgroup_index_in_threadgroup", "air.simdgroup_index_in_threadgroup"},
    {"threads_per_simdgroup", "air.threads_per_simdgroup"},
    {"thread_index_in_threadgroup", "air.thread_index_in_threadgroup"},
};

// Parses "llvm.air.<base>[.<dim>]" into (kind, dim). dim: x=0,y=1,z=2, or
// nullopt for scalar builtins used undimensioned.
std::optional<std::pair<const BuiltinKind *, std::optional<unsigned>>>
parseBuiltinShim(llvm::StringRef name) {
  name.consume_front("llvm."); // pre-lowering spelling
  if (!name.consume_front("air."))
    return std::nullopt;
  std::optional<unsigned> dim;
  if (name.ends_with(".x") || name.ends_with(".y") || name.ends_with(".z")) {
    dim = name.back() - 'x';
    name = name.drop_back(2);
  }
  for (const BuiltinKind &kind : kBuiltins)
    if (name == kind.shimBase)
      return std::make_pair(&kind, dim);
  return std::nullopt;
}

//===----------------------------------------------------------------------===//
// AIR legalization (the open MetalAIRPass, v1)
//===----------------------------------------------------------------------===//

struct KernelBuiltinUse {
  const BuiltinKind *kind;
  bool anyDimensioned = false; // used with .x/.y/.z -> uint3 param
  llvm::SmallVector<llvm::CallInst *, 8> calls;
};

llvm::MDNode *mdStrings(llvm::LLVMContext &c,
                        llvm::ArrayRef<llvm::Metadata *> elts) {
  return llvm::MDNode::get(c, elts);
}

llvm::Metadata *mdI32(llvm::LLVMContext &c, uint32_t v) {
  return llvm::ConstantAsMetadata::get(
      llvm::ConstantInt::get(llvm::Type::getInt32Ty(c), v));
}

llvm::Metadata *mdStr(llvm::LLVMContext &c, llvm::StringRef s) {
  return llvm::MDString::get(c, s);
}

// Propagates a changed pointer address space through the use graph, mutating
// derived pointer-typed values (GEPs, phis, selects, bitcasts) in place.
void propagatePointerAS(llvm::SmallVectorImpl<llvm::Value *> &retype) {
  while (!retype.empty()) {
    llvm::Value *v = retype.pop_back_val();
    for (llvm::User *user : v->users()) {
      auto *inst = llvm::dyn_cast<llvm::Instruction>(user);
      if (!inst)
        continue;
      llvm::Type *want = nullptr;
      if (llvm::isa<llvm::GetElementPtrInst>(inst) ||
          llvm::isa<llvm::PHINode>(inst) || llvm::isa<llvm::BitCastInst>(inst))
        want = v->getType();
      else if (auto *sel = llvm::dyn_cast<llvm::SelectInst>(inst);
               sel && sel->getCondition() != v)
        want = v->getType();
      else if (auto *call = llvm::dyn_cast<llvm::CallInst>(inst)) {
        // A retyped pointer flowing into a call: retype the matching params
        // of DEFINED callees so their bodies see the new address space
        // (external callees are adapted at the call site by the
        // PointerRewriter's universal argument bitcasts).
        llvm::Function *callee = call->getCalledFunction();
        if (callee && !callee->isDeclaration()) {
          for (unsigned ai = 0, ae = call->arg_size(); ai != ae; ++ai) {
            if (call->getArgOperand(ai) == v && ai < callee->arg_size()) {
              llvm::Argument *param = callee->getArg(ai);
              if (param->getType() != v->getType() &&
                  param->getType()->isPointerTy()) {
                param->mutateType(v->getType());
                retype.push_back(param);
              }
            }
          }
        }
        continue;
      }
      if (want && inst->getType() != want &&
          llvm::isa<llvm::PointerType>(inst->getType())) {
        inst->mutateType(want);
        retype.push_back(inst);
      }
    }
  }
}

// Mojo's address-space numbering is NVPTX's (CONSTANT=4, LOCAL=5); AIR uses
// constant=2 and private=0. Remap module globals and propagate.
void remapAddressSpaces(llvm::Module &m) {
  auto mapAS = [](unsigned as) -> std::optional<unsigned> {
    if (as == 4)
      return 2u; // constant
    if (as == 5)
      return 0u; // thread-private
    return std::nullopt;
  };
  llvm::SmallVector<llvm::GlobalVariable *, 8> worklist;
  for (llvm::GlobalVariable &gv : m.globals())
    if (mapAS(gv.getAddressSpace()))
      worklist.push_back(&gv);
  for (llvm::GlobalVariable *gv : worklist) {
    unsigned newAS = *mapAS(gv->getAddressSpace());
    auto *replacement = new llvm::GlobalVariable(
        m, gv->getValueType(), gv->isConstant(), gv->getLinkage(),
        gv->hasInitializer() ? gv->getInitializer() : nullptr, "", gv,
        gv->getThreadLocalMode(), newAS, gv->isExternallyInitialized());
    replacement->takeName(gv);
    replacement->setAlignment(gv->getAlign());
    replacement->setUnnamedAddr(gv->getUnnamedAddr());
    gv->mutateType(replacement->getType());
    gv->replaceAllUsesWith(replacement);
    llvm::SmallVector<llvm::Value *, 16> retype;
    retype.push_back(replacement);
    propagatePointerAS(retype);
    gv->eraseFromParent();
  }
}

// Rewrites one kernel: builtin shim calls become trailing parameters; returns
// the new function (parameter lists are immutable, so the body is spliced
// into a fresh function) plus the per-argument AIR metadata list.
llvm::Function *legalizeKernel(llvm::Function &fn,
                               llvm::SmallVectorImpl<llvm::Metadata *> &argMD) {
  llvm::LLVMContext &c = fn.getContext();
  llvm::Module &m = *fn.getParent();

  // Collect builtin shim uses inside this kernel.
  llvm::SmallVector<KernelBuiltinUse, 4> uses;
  for (llvm::BasicBlock &bb : fn) {
    for (llvm::Instruction &inst : bb) {
      auto *call = llvm::dyn_cast<llvm::CallInst>(&inst);
      if (!call || !call->getCalledFunction())
        continue;
      auto parsed = parseBuiltinShim(call->getCalledFunction()->getName());
      if (!parsed)
        continue;
      KernelBuiltinUse *use = nullptr;
      for (KernelBuiltinUse &u : uses)
        if (u.kind == parsed->first)
          use = &u;
      if (!use) {
        uses.push_back({parsed->first, false, {}});
        use = &uses.back();
      }
      use->anyDimensioned |= parsed->second.has_value();
      use->calls.push_back(call);
    }
  }

  // New signature: original params + one param per used builtin kind.
  // Pointer params move to the AIR device address space (1): Mojo elaborates
  // device pointers as generic AS0, which NVPTX tolerates but AIR rejects —
  // this rewrite is the address-space half of the closed MetalAIRPass.
  llvm::LLVMContext &ctx_ = fn.getContext();

  // By-value scalar params become constant-address-space(2) pointer params —
  // AIR's model for MSL `constant T&` — loaded at entry; the runtime binds
  // them with setBytes at the same index. Generic pointers move to device
  // AS(1).
  //
  // A pointer parameter carrying byval of a STRUCT pointee is neither: it is
  // a marshaled argument pack (a capture aggregate the launcher passes as
  // bytes), and it becomes a constant-AS(2) pointer used directly — no entry
  // load, the body reads its fields through AS2 like Apple's own
  // `constant Caps&`. AirLowering attaches byval with the pointee type
  // converted where it still exists; by this point the parameter itself is
  // opaque, so the attribute is the only surviving witness of what it was.
  // Pointer loads out of the pack are turned into device pointers by
  // deviceizeCapturedPointers, which already handles AS2 sources.
  //
  // Before this rule the pack was typed device AS(1) — "caller says
  // constant, reflection says device" — and the launch bound host bytes as a
  // device address: kernels read garbage and the runtime refused later ones
  // with "unknown device address".
  llvm::SmallVector<llvm::Type *, 8> paramTypes;
  llvm::SmallVector<llvm::Type *, 8> scalarOrigTypes; // per-param, null if ptr
  llvm::SmallVector<llvm::Type *, 8> packTypes; // marshaled-pack pointee, or null
  for (auto [argIdx, ty] :
       llvm::enumerate(fn.getFunctionType()->params())) {
    llvm::Type *packTy = nullptr;
    if (auto *pt = llvm::dyn_cast<llvm::PointerType>(ty)) {
      if (llvm::Attribute byval =
              fn.getArg(argIdx)->getAttribute(llvm::Attribute::ByVal);
          byval.isValid()) {
        // A NON-EMPTY struct pointee. An opaque pointer's pointee converts
        // to the empty struct `{}`, and a mutable device buffer arrives with
        // exactly that shape -- accepting it here would type every opaque
        // device buffer a constant. The empty struct is the "pointee
        // unknown" case and means device, precisely the opposite of the pack
        // it resembles.
        if (llvm::Type *pTy = byval.getValueAsType();
            pTy && pt->getAddressSpace() == 0 && pTy->isStructTy() &&
            pTy->getStructNumElements() > 0)
          packTy = pTy;
      }
    }
    packTypes.push_back(packTy);
    if (packTy) {
      scalarOrigTypes.push_back(nullptr);
      paramTypes.push_back(llvm::PointerType::get(ctx_, 2));
    } else if (auto *pt = llvm::dyn_cast<llvm::PointerType>(ty)) {
      scalarOrigTypes.push_back(nullptr);
      paramTypes.push_back(pt->getAddressSpace() == 0
                               ? llvm::PointerType::get(ctx_, 1)
                               : ty);
    } else {
      scalarOrigTypes.push_back(ty);
      paramTypes.push_back(llvm::PointerType::get(ctx_, 2));
    }
  }
  unsigned firstBuiltinIdx = paramTypes.size();
  for (KernelBuiltinUse &use : uses)
    paramTypes.push_back(use.anyDimensioned
                             ? llvm::FixedVectorType::get(
                                   llvm::Type::getInt32Ty(c), 3)
                             : llvm::cast<llvm::Type>(
                                   llvm::Type::getInt32Ty(c)));

  auto *newTy =
      llvm::FunctionType::get(llvm::Type::getVoidTy(c), paramTypes, false);
  llvm::Function *newFn = llvm::Function::Create(
      newTy, fn.getLinkage(), fn.getAddressSpace(), "", &m);
  newFn->takeName(&fn);
  newFn->copyAttributesFrom(&fn);
  newFn->setCallingConv(fn.getCallingConv());

  // Splice the body and rewire the original arguments. Where a pointer
  // param changed address space, propagate the new pointer type through its
  // use graph (GEPs and friends), mutating derived pointer types in place.
  newFn->splice(newFn->begin(), &fn);
  llvm::IRBuilder<> entry(&newFn->getEntryBlock(),
                          newFn->getEntryBlock().begin());
  llvm::SmallVector<llvm::Value *, 16> retype;
  for (unsigned i = 0, e = fn.arg_size(); i != e; ++i) {
    llvm::Argument *oldArg = fn.getArg(i);
    llvm::Argument *newArg = newFn->getArg(i);
    if (scalarOrigTypes[i]) {
      // Scalar became constant-AS pointer: load the value at entry.
      llvm::Value *loaded =
          entry.CreateLoad(scalarOrigTypes[i], newArg,
                           llvm::Twine(oldArg->getName(), ".val"));
      oldArg->replaceAllUsesWith(loaded);
      newArg->setName(oldArg->getName());
      continue;
    }
    if (oldArg->getType() != newArg->getType()) {
      // Same representation, new address space: mutate the old arg's users.
      oldArg->mutateType(newArg->getType());
      retype.push_back(oldArg);
    }
    oldArg->replaceAllUsesWith(newArg);
    newArg->takeName(oldArg);
    if (!retype.empty() && retype.back() == oldArg) {
      retype.back() = newArg;
    }
  }
  propagatePointerAS(retype);

  // Replace shim calls with reads of the new parameters.
  for (unsigned u = 0; u < uses.size(); ++u) {
    llvm::Argument *arg = newFn->getArg(firstBuiltinIdx + u);
    for (llvm::CallInst *call : uses[u].calls) {
      llvm::Value *replacement = arg;
      auto parsed = parseBuiltinShim(call->getCalledFunction()->getName());
      if (uses[u].anyDimensioned) {
        unsigned dim = parsed->second.value_or(0);
        llvm::IRBuilder<> b(call);
        replacement = b.CreateExtractElement(arg, b.getInt32(dim));
      }
      // Shims return i32/i64 variants; adjust width if needed.
      if (replacement->getType() != call->getType()) {
        llvm::IRBuilder<> b(call);
        replacement =
            b.CreateZExtOrTrunc(replacement, call->getType());
      }
      call->replaceAllUsesWith(replacement);
      call->eraseFromParent();
    }
  }

  // Per-argument AIR metadata. Leading params: pointers become air.buffer
  // entries whose location_index is the parameter index — the exact order
  // VegaRT binds buffers at launch. By-value scalars are listed too, as
  // constant-address-space (2) buffers sized to the scalar: the entry load
  // above reads through that pointer and the runtime binds its bytes with
  // setBytes at the same index.
  // Original params only — builtin params get their own records
  // below, and scalarOrigTypes is sized to the original parameter list.
  for (unsigned i = 0; i != firstBuiltinIdx; ++i) {
    llvm::Argument *arg = newFn->getArg(i);
    bool isScalar = scalarOrigTypes[i] != nullptr;
    bool isPack = packTypes[i] != nullptr;
    unsigned as = isScalar || isPack
                      ? 2u
                      : llvm::cast<llvm::PointerType>(arg->getType())
                            ->getAddressSpace();
    // The pack's size must be the same number the launcher computed when it
    // packed the bytes (Mojo size_of of the argument's device type), or the
    // runtime's constant-binding size check would refuse the launch.
    unsigned size =
        isScalar
            ? static_cast<unsigned>(
                  m.getDataLayout().getTypeAllocSize(scalarOrigTypes[i]))
            : isPack ? static_cast<unsigned>(
                           m.getDataLayout().getTypeAllocSize(packTypes[i]))
                     : 4u;
    argMD.push_back(mdStrings(
        c, {mdI32(c, i), mdStr(c, "air.buffer"),
            mdStr(c, "air.location_index"), mdI32(c, i), mdI32(c, 1),
            mdStr(c, isScalar || isPack ? "air.read" : "air.read_write"),
            mdStr(c, "air.address_space"), mdI32(c, as ? as : 1),
            mdStr(c, "air.arg_type_size"), mdI32(c, size),
            mdStr(c, "air.arg_type_align_size"), mdI32(c, size),
            mdStr(c, "air.arg_type_name"),
            mdStr(c, isScalar || isPack ? "uint" : "void"),
            mdStr(c, "air.arg_name"), mdStr(c, arg->getName())}));
    if (!isScalar && !isPack)
      arg->addAttr(llvm::Attribute::get(c, "air-buffer-no-alias"));
  }
  for (unsigned u = 0; u < uses.size(); ++u) {
    unsigned idx = firstBuiltinIdx + u;
    argMD.push_back(mdStrings(
        c, {mdI32(c, idx), mdStr(c, uses[u].kind->airTag),
            mdStr(c, "air.arg_type_name"),
            mdStr(c, uses[u].anyDimensioned ? "uint3" : "uint"),
            mdStr(c, "air.arg_name"), mdStr(c, uses[u].kind->shimBase)}));
  }

  fn.eraseFromParent();

  // Drop now-unused `air.*` builtin declarations; the parameters replaced
  // every call, and stray unknown declarations have no place in AIR.
  llvm::SmallVector<llvm::Function *, 8> dead;
  for (llvm::Function &g : m)
    if (g.isDeclaration() && g.getName().starts_with("air.") && g.use_empty())
      dead.push_back(&g);
  for (llvm::Function *g : dead)
    g->eraseFromParent();
  return newFn;
}

// AIR runtime-function name mangling: the stdlib emits bare stems
// (`air.simd_shuffle_xor`); AIR's real functions carry type suffixes
// (`air.simd_shuffle_xor.u.i32`, `.f32`, `.f16` — from golden MSL probes).
// Integers use the unsigned spelling: shuffles move bits, not values.
std::optional<std::string> airTypeSuffix(llvm::Type *ty) {
  if (ty->isFloatTy())
    return ".f32";
  if (ty->isHalfTy())
    return ".f16";
  if (auto *it = llvm::dyn_cast<llvm::IntegerType>(ty)) {
    switch (it->getBitWidth()) {
    case 8:
      return ".u.i8";
    case 16:
      return ".u.i16";
    case 32:
      return ".u.i32";
    case 64:
      return ".u.i64";
    }
  }
  if (auto *vt = llvm::dyn_cast<llvm::FixedVectorType>(ty)) {
    if (auto inner = airTypeSuffix(vt->getElementType())) {
      std::string s = *inner;
      // ".f16" -> ".v2f16" style; ".u.i32" -> ".u.v2i32"
      size_t lastDot = s.rfind('.');
      return s.substr(0, lastDot + 1) + "v" +
             std::to_string(vt->getNumElements()) + s.substr(lastDot + 1);
    }
  }
  return std::nullopt;
}

// AIR runtime functions carry a type suffix; the stdlib emits bare stems.
// The math family additionally has a `fast_` variant selected by fast-math,
// which we do not enable, so the plain spelling is correct here.
bool needsAirTypeSuffix(llvm::StringRef name) {
  static const llvm::StringRef stems[] = {
      // shuffles / simd-group ops
      "air.simd_shuffle_xor", "air.simd_shuffle_down", "air.simd_shuffle_up",
      "air.simd_shuffle", "air.simd_sum",
      // No `air.simd_prefix_sum` exists; AIR spells them
      // air.simd_prefix_exclusive_sum / air.simd_prefix_inclusive_sum.
      "air.simd_prefix_exclusive_sum", "air.simd_prefix_inclusive_sum",
      "air.simd_min", "air.simd_max", "air.simd_product", "air.simd_ballot",
      // math
      "air.cos", "air.sin", "air.tan", "air.acos", "air.asin", "air.atan",
      "air.cosh", "air.sinh", "air.tanh", "air.exp", "air.exp2", "air.exp10",
      "air.log", "air.log2", "air.log10", "air.sqrt", "air.rsqrt",
      "air.fabs", "air.floor", "air.ceil", "air.rint", "air.trunc",
      "air.round", "air.fmin", "air.fmax", "air.fma", "air.pow", "air.powr",
      "air.fmod", "air.copysign", "air.frac", "air.divide", "air.recip"};
  for (llvm::StringRef stem : stems)
    if (name == stem)
      return true;
  return false;
}

void mangleAirOps(llvm::Module &m) {
  llvm::SmallVector<llvm::CallInst *, 16> calls;
  for (llvm::Function &fn : m)
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb)
        if (auto *call = llvm::dyn_cast<llvm::CallInst>(&inst))
          if (llvm::Function *callee = call->getCalledFunction())
            if (needsAirTypeSuffix(callee->getName()))
              calls.push_back(call);
  for (llvm::CallInst *call : calls) {
    llvm::Type *keyTy = call->arg_size() ? call->getArgOperand(0)->getType()
                                         : call->getType();
    auto suffix = airTypeSuffix(keyTy);
    if (!suffix)
      continue; // leaves the bare stem; fails loudly with a clear label
    std::string mangled =
        (call->getCalledFunction()->getName() + *suffix).str();
    llvm::FunctionCallee target = m.getOrInsertFunction(
        mangled, call->getFunctionType());
    // Golden AIR declares its runtime functions pure and non-throwing
    // (`nounwind willreturn memory(none) local_unnamed_addr`). Without
    // `memory(none)` the backend must assume the call clobbers memory, which
    // perturbs how dependent stores are lowered.
    if (auto *decl = llvm::dyn_cast<llvm::Function>(target.getCallee())) {
      decl->setDoesNotThrow();
      decl->setDoesNotAccessMemory();
      decl->setWillReturn();
      decl->setMustProgress();
      decl->setDoesNotFreeMemory();
      decl->setUnnamedAddr(llvm::GlobalValue::UnnamedAddr::Local);
    }
    call->setCalledFunction(target);
  }
}

// Device pointers captured in a kernel's packed argument buffer are loaded
// out of it as raw 64-bit addresses, i.e. as GENERIC (AS0) pointers. Apple
// silicon tolerates that — flat addressing — but AMD's Metal plugin must
// resolve every access to a buffer *resource descriptor* and null-derefs on
// a generic pointer: MTLCompilerService dies with SIGSEGV in
// ILTargetLowering::getPtrRsrcId <- getRsrcDescNode <- LowerSTORE, which the
// runtime reports only as "Compilation failed due to an interrupted
// connection: XPC_ERROR_CONNECTION_INTERRUPTED".
void deviceizeCapturedPointers(llvm::Module &m) {
  llvm::LLVMContext &c = m.getContext();
  for (llvm::Function &fn : m) {
    if (fn.isDeclaration())
      continue;
    llvm::SmallVector<llvm::Instruction *, 8> sources;
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb) {
        auto *resultTy = llvm::dyn_cast<llvm::PointerType>(inst.getType());
        if (!resultTy || resultTy->getAddressSpace() != 0)
          continue;
        // A pointer loaded out of the constant argument buffer (AS2) or out
        // of device memory (AS1) is itself a device pointer...
        if (auto *ld = llvm::dyn_cast<llvm::LoadInst>(&inst)) {
          auto *srcTy = llvm::dyn_cast<llvm::PointerType>(
              ld->getPointerOperand()->getType());
          if (srcTy && (srcTy->getAddressSpace() == 2 ||
                        srcTy->getAddressSpace() == 1))
            sources.push_back(ld);
        }
        // A pointer pulled out of a capture struct with extractvalue. The
        // fork did not handle these here -- the hoisting pass in
        // legalizeKernel rewrote them into real buffer parameters instead,
        // because AMD needs a bound resource and not merely a device-space
        // address. That pass is gone on Apple Silicon (it burns one of the
        // 31 buffer slots per captured pointer), so the address space has to
        // be corrected here instead.
        //
        // The aggregate is the capture blob, which legalizeKernel has already
        // turned into an AS2 `constant T&` param loaded at entry -- so the
        // extracted pointer is a device pointer, exactly as Apple's own
        // compiler types it (`%struct.Caps = type { float addrspace(1)*, .. }`).
        if (auto *ev = llvm::dyn_cast<llvm::ExtractValueInst>(&inst)) {
          llvm::Value *agg = ev->getAggregateOperand();
          // Walk the aggregate chain to its root before judging it. A
          // descriptor blob holding several tensors arrives as a struct of
          // structs, and the frontend pulls the per-tensor struct out first
          // and its pointer out second -- so the aggregate here is usually
          // another extractvalue, not the load. Testing only the immediate
          // aggregate deviceized whichever pointer the frontend happened to
          // extract in one step and left every other one generic, which on
          // AIR means it is not addressable at all: the kernel's stores went
          // to addrspace(1) and its loads to addrspace(0), so writes landed
          // and reads returned zero. That is a whole output buffer of zeroes
          // with nothing reported anywhere.
            // ...and the chain is not always a straight line. A kernel choosing
            // between two descriptors emits `select` on the WHOLE struct, and a
            // loop-carried one emits `phi`; the pointer is extracted from that. So
            // the walk has to branch, and a value counts only if EVERY root reaching
            // it is constant-buffer derived -- one non-buffer root and this is not
            // necessarily a device address.
            //
            // Third shape of the same defect (direct load, nested extractvalue, now
            // select/phi). address-spaces.md says it plainly: write one of these and
            // you must write all of them, or they surface weeks apart.
            std::function<bool(llvm::Value *, unsigned)> rootsAreBuffer =
                [&](llvm::Value *v, unsigned depth) -> bool {
              if (depth > 16)
                return false; // give up rather than chase a cycle
              if (llvm::isa<llvm::Argument>(v))
                return true;
              if (auto *ld = llvm::dyn_cast<llvm::LoadInst>(v)) {
                auto *srcTy = llvm::dyn_cast<llvm::PointerType>(
                    ld->getPointerOperand()->getType());
                return srcTy && (srcTy->getAddressSpace() == 2 ||
                                 srcTy->getAddressSpace() == 1);
              }
              if (auto *outer = llvm::dyn_cast<llvm::ExtractValueInst>(v))
                return rootsAreBuffer(outer->getAggregateOperand(), depth + 1);
              if (auto *sel = llvm::dyn_cast<llvm::SelectInst>(v))
                return rootsAreBuffer(sel->getTrueValue(), depth + 1) &&
                       rootsAreBuffer(sel->getFalseValue(), depth + 1);
              if (auto *phi = llvm::dyn_cast<llvm::PHINode>(v)) {
                for (llvm::Value *in : phi->incoming_values())
                  if (!rootsAreBuffer(in, depth + 1))
                    return false;
                return phi->getNumIncomingValues() > 0;
              }
              if (auto *ins = llvm::dyn_cast<llvm::InsertValueInst>(v))
                return rootsAreBuffer(ins->getAggregateOperand(), depth + 1);
              return false;
            };
            if (rootsAreBuffer(agg, 0))
              sources.push_back(ev);
        }
      }
    for (llvm::Instruction *src : sources) {
      // Round-trip through an integer rather than addrspacecast'ing.
      //
      // The fork used addrspacecast here, on the grounds that inttoptr
      // destroys the pointer provenance AMD's getPtrRsrcId needs to find a
      // buffer resource. That is an AMD constraint and it does not apply to
      // Apple Silicon, where the reverse is true: an integer round trip is
      // Apple's OWN idiom and addrspacecast is not used at all.
      //
      // Golden samples say so plainly. Casting a raw 64-bit address to a
      // device pointer in MSL:
      //
      //   %6 = inttoptr i64 %5 to float addrspace(1)*
      //
      // and across every sample taken from `xcrun metal -S -emit-llvm` --
      // plain buffers, capture structs with device pointers, raw-address
      // deref, simd ops -- there are ZERO addrspacecast instructions and ZERO
      // addrspace(0) pointers. AIR has no generic address space to cast from,
      // so a generic->device addrspacecast is a construct Apple's own
      // compiler never emits, and the value it produced did not address
      // device memory: test_function_mts wrote a grid of zeroes through one.
      llvm::Instruction *insertPt = src->getNextNode();
      if (!insertPt)
        continue;
      llvm::IRBuilder<> b(insertPt);
      llvm::Value *asInt = b.CreatePtrToInt(src, llvm::Type::getInt64Ty(c),
                                            src->getName() + ".addr");
      llvm::Value *cast = b.CreateIntToPtr(
          asInt, llvm::PointerType::get(c, 1), src->getName() + ".dev");
      // replaceUsesWithIf demands identical types, which an addrspacecast
      // deliberately does not have; rewrite the uses directly.
      // Skip BOTH instructions we just created. `asInt` is the one that
      // consumes `src` now; rewriting its operand to `cast` would make the
      // ptrtoint feed on the inttoptr derived from it -- a cycle.
      llvm::SmallVector<llvm::Use *, 8> uses;
      for (llvm::Use &u : src->uses())
        if (u.getUser() != cast && u.getUser() != asInt)
          uses.push_back(&u);
      for (llvm::Use *u : uses)
        u->set(cast);
      llvm::SmallVector<llvm::Value *, 16> retype{cast};
      propagatePointerAS(retype);
    }
  }
}

// Re-resolve overloaded memory intrinsics after address-space retyping.
//
// llvm.memcpy/memmove/memset encode their pointers' address spaces IN THE NAME
// (llvm.memcpy.p0.p0.i64). Retyping an argument to addrspace(1) without
// re-resolving leaves the call disagreeing with its own callee:
//
//   Call parameter type does not match function signature!
//     call void @llvm.memcpy.p0.p0.i64(ptr %a, ptr addrspace(1) %b, ...)
//
// The AIR reader reports that only as "Invalid record". Same family as the
// other retyping fallout, but here the consumer is a declaration whose
// identity depends on the types, so the fix is to look up the right overload
// rather than cast the operand back.
void refreshOverloadedMemIntrinsics(llvm::Module &m) {
  llvm::SmallVector<llvm::CallInst *, 8> calls;
  for (llvm::Function &fn : m)
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb)
        if (auto *call = llvm::dyn_cast<llvm::CallInst>(&inst))
          if (llvm::Function *callee = call->getCalledFunction())
            switch (callee->getIntrinsicID()) {
            case llvm::Intrinsic::memcpy:
            case llvm::Intrinsic::memcpy_inline:
            case llvm::Intrinsic::memmove:
            case llvm::Intrinsic::memset:
            case llvm::Intrinsic::memset_inline:
              calls.push_back(call);
              break;
            default:
              break;
            }
  for (llvm::CallInst *call : calls) {
    llvm::Intrinsic::ID id = call->getCalledFunction()->getIntrinsicID();
    bool isSet = id == llvm::Intrinsic::memset ||
                 id == llvm::Intrinsic::memset_inline;
    llvm::SmallVector<llvm::Type *, 3> tys;
    tys.push_back(call->getArgOperand(0)->getType()); // dst
    if (!isSet)
      tys.push_back(call->getArgOperand(1)->getType()); // src
    tys.push_back(call->getArgOperand(2)->getType()); // length
    llvm::Function *want =
        llvm::Intrinsic::getOrInsertDeclaration(&m, id, tys);
    if (want != call->getCalledFunction())
      call->setCalledFunction(want);
  }
}

// Drop addrspacecasts whose source and destination spaces are equal.
//
// Such a cast is invalid IR outright, and metallib rejects the WHOLE module
// for it rather than naming the instruction. They arise whenever one pass
// retypes a pointer that another pass had already cast.
void dropNoOpAddrSpaceCasts(llvm::Module &m) {
  llvm::SmallVector<llvm::AddrSpaceCastInst *, 8> dead;
  for (llvm::Function &fn : m)
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb)
        if (auto *cast = llvm::dyn_cast<llvm::AddrSpaceCastInst>(&inst))
          if (cast->getSrcAddressSpace() == cast->getDestAddressSpace())
            dead.push_back(cast);
  for (llvm::AddrSpaceCastInst *cast : dead) {
    cast->replaceAllUsesWith(cast->getPointerOperand());
    cast->eraseFromParent();
  }
}

//===----------------------------------------------------------------------===//
// AIR legality: valid LLVM is not the same as legal AIR
//===----------------------------------------------------------------------===//
//
// The LLVM verifier is target-agnostic by construction and sees none of this.
// The rule below is ported from the sibling Apple Silicon port, where it was
// validated against a known-good corpus; the false-positive fixes it carries
// (stack-spill recognition, and never abandoning the worklist) were paid for
// there and are kept verbatim.

/// The alloca a pointer expression is rooted at, or null.
const llvm::AllocaInst *allocaBaseOf(const llvm::Value *p) {
  for (unsigned i = 0; i < 8; ++i) {
    p = p->stripPointerCasts();
    if (const auto *a = llvm::dyn_cast<llvm::AllocaInst>(p))
      return a;
    if (const auto *g = llvm::dyn_cast<llvm::GetElementPtrInst>(p)) {
      p = g->getPointerOperand();
      continue;
    }
    return nullptr;
  }
  return nullptr;
}

/// Does this pointer trace back to an alloca? Private/stack memory is
/// legitimately addrspace(0); treating it as a defect rejects working kernels.
bool isAllocaDerived(const llvm::Value *v, unsigned depth = 0) {
  if (depth > 8)
    return false; // bounded: give up rather than chase a cycle
  llvm::SmallPtrSet<const llvm::Value *, 8> seen;
  llvm::SmallVector<const llvm::Value *, 8> work{v};
  while (!work.empty()) {
    const llvm::Value *cur = work.pop_back_val()->stripPointerCasts();
    if (!seen.insert(cur).second)
      continue;
    if (llvm::isa<llvm::AllocaInst>(cur))
      return true;
    if (auto *gep = llvm::dyn_cast<llvm::GetElementPtrInst>(cur)) {
      work.push_back(gep->getPointerOperand());
      continue;
    }
    if (auto *phi = llvm::dyn_cast<llvm::PHINode>(cur)) {
      for (const llvm::Value *in : phi->incoming_values())
        work.push_back(in);
      continue;
    }
    if (auto *sel = llvm::dyn_cast<llvm::SelectInst>(cur)) {
      work.push_back(sel->getTrueValue());
      work.push_back(sel->getFalseValue());
      continue;
    }
    // A pointer LOADED OUT of stack memory. `alloca [2 x ptr]` holding
    // pointers to other allocas is ordinary private indirection; treating the
    // reload as a device access produced 77 false positives over there. But a
    // device pointer SPILLED to the stack and reloaded is exactly what this
    // rule exists to catch, so "came off the stack" is not enough on its own:
    // follow it back to what was STORED into that slot, and accept only if
    // every store put something itself alloca-derived there.
    //
    // This case may only ESTABLISH privacy or decline to. It must not return
    // false, which would abandon the other work items and report a pointer
    // another path proves private (that mistake took their findings 77 -> 443).
    if (auto *ld = llvm::dyn_cast<llvm::LoadInst>(cur)) {
      if (const llvm::AllocaInst *base = allocaBaseOf(ld->getPointerOperand())) {
        bool sawStore = false, allPrivate = true;
        llvm::SmallPtrSet<const llvm::User *, 16> visited;
        llvm::SmallVector<const llvm::User *, 16> users(base->users());
        while (!users.empty() && allPrivate) {
          const llvm::User *u = users.pop_back_val();
          if (!visited.insert(u).second)
            continue;
          if (const auto *st = llvm::dyn_cast<llvm::StoreInst>(u)) {
            if (st->getValueOperand() != u->getOperand(1)) {
              sawStore = true;
              allPrivate = isAllocaDerived(st->getValueOperand(), depth + 1);
            }
            continue;
          }
          if (llvm::isa<llvm::BitCastInst>(u) ||
              llvm::isa<llvm::GetElementPtrInst>(u) ||
              llvm::isa<llvm::AddrSpaceCastInst>(u))
            users.append(u->user_begin(), u->user_end());
        }
        if (sawStore && allPrivate)
          return true;
      }
      continue;
    }
  }
  return false;
}

/// Loads/stores through a generic (addrspace(0)) pointer that is not
/// alloca-derived.
///
/// AIR has no generic address space. On this hardware such an access has no
/// buffer resource descriptor behind it, so the driver's compiler service
/// segfaults in getPtrRsrcId at PIPELINE CREATION -- reported to us only as
/// "XPC_ERROR_CONNECTION_INTERRUPTED" after ~200s of retries, with no file and
/// no line. (On a unified-memory GPU the identical IR instead reads zero,
/// silently.) Naming the instruction here turns the worst diagnostic in this
/// stack into an ordinary compile error.
std::string checkGenericDeref(llvm::Module &m) {
  std::string findings;
  unsigned count = 0;
  for (llvm::Function &fn : m) {
    if (fn.isDeclaration())
      continue;
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb) {
        const llvm::Value *ptr = nullptr;
        if (auto *ld = llvm::dyn_cast<llvm::LoadInst>(&inst))
          ptr = ld->getPointerOperand();
        else if (auto *st = llvm::dyn_cast<llvm::StoreInst>(&inst))
          ptr = st->getPointerOperand();
        if (!ptr || ptr->getType()->getPointerAddressSpace() != 0)
          continue;
        if (isAllocaDerived(ptr))
          continue;
        if (++count <= 8) {
          std::string one;
          llvm::raw_string_ostream os(one);
          inst.print(os);
          findings += "    in '" + fn.getName().str() + "':" + one + "\n";
        }
      }
  }
  if (count == 0)
    return {};
  if (count > 8)
    findings += "    ... and " + std::to_string(count - 8) + " more\n";
  return "AIR module dereferences " + std::to_string(count) +
         " generic (addrspace(0)) pointer(s) that are not alloca-derived. "
         "AIR has no generic address space: on this GPU each of these has no "
         "buffer resource descriptor behind it, and the driver's compiler "
         "service will segfault in getPtrRsrcId at pipeline creation, "
         "reported only as XPC_ERROR_CONNECTION_INTERRUPTED. Set "
         "VEGA_AIR_ALLOW_GENERIC=1 to emit anyway.\n" +
         findings;
}

// Fail early, in-process, with the verifier's own words.
//
// Invalid IR is not reported usefully downstream: the AIR reader says only
// "Invalid record", or the module survives every file-level check and takes
// down the driver's compiler service at pipeline creation. Running the
// verifier here turns that into a named diagnostic at the point of emission.
std::optional<std::string> verifyBeforeEmit(llvm::Module &m,
                                            llvm::StringRef stage) {
  std::string msg;
  llvm::raw_string_ostream os(msg);
  if (!llvm::verifyModule(m, &os)) {
    // Valid IR is not the same as legal AIR: the verifier is target-agnostic
    // and cannot see any of the following.
    if (!::getenv("VEGA_AIR_ALLOW_GENERIC")) {
      std::string illegal = checkGenericDeref(m);
      if (!illegal.empty())
        return illegal;
    }
    return std::nullopt;
  }
  return ("AIR module fails LLVM verification after " + stage +
          ". This is invalid IR, not an AIR restriction -- the AIR reader "
          "would report it only as \"Invalid record\", or the driver's "
          "compiler service would die at pipeline creation. Verifier says:\n" +
          msg)
      .str();
}

// Full-module AIR legalization.
// Inline every internal helper into its caller.
//
// This must run BEFORE any address-space legalization, not after. AIR has no
// call stack and Metal kernels are fully inlined regardless, so it costs
// nothing -- but doing it afterwards means every legalization pass reasons
// about a module that is about to change shape:
//
//   - deviceizeCapturedPointers never sees code the inliner brings in later,
//     leaving device pointers generic. On AMD that is a null resource
//     descriptor and a dead compiler service; on a unified-memory GPU the
//     same IR silently reads zero.
//   - propagatePointerAS retypes a defined callee's parameter with
//     mutateType, which changes the ARGUMENT but not the enclosing
//     FunctionType, and the two then disagree ("Argument value does not match
//     function argument type!").
//   - a kernel reaching threadgroup memory through a helper cannot have the
//     extern global rewritten to a parameter at all, because the parameter
//     does not exist inside the callee.
//
// Inline first and the whole question stops arising.
//
// (This fork inlines at the very start of legalizeModule, so the second
// lowerThreeWayCompares call upstream needs after its mid-pipeline inliner
// has no equivalent here: nothing inlines after this point.)
void inlineInternalHelpers(llvm::Module &m) {
  for (llvm::Function &fn : m)
    if (!fn.isDeclaration() && fn.hasLocalLinkage()) {
      fn.removeFnAttr(llvm::Attribute::NoInline);
      fn.addFnAttr(llvm::Attribute::AlwaysInline);
    }
  llvm::PassBuilder pb;
  llvm::LoopAnalysisManager lam;
  llvm::FunctionAnalysisManager fam;
  llvm::CGSCCAnalysisManager cgam;
  llvm::ModuleAnalysisManager mam;
  pb.registerModuleAnalyses(mam);
  pb.registerCGSCCAnalyses(cgam);
  pb.registerFunctionAnalyses(fam);
  pb.registerLoopAnalyses(lam);
  pb.crossRegisterProxies(lam, fam, cgam, mam);
  llvm::ModulePassManager mpm;
  mpm.addPass(llvm::AlwaysInlinerPass());
  mpm.run(m, mam);
}

/// Expand `llvm.scmp` / `llvm.ucmp` into selects. AIR has no three-way compare
/// instruction and no runtime function for one.
///
/// This is not something a kernel author writes. InstCombine SYNTHESISES it
/// from every ordinary spelling of "which of these two is bigger" -- the
/// `a < b ? -1 : (a > b ? 1 : 0)` chain, and `zext(a > b) - zext(b > a)` alike
/// -- so source that never mentions a three-way compare acquires one during
/// optimisation. It is valid LLVM, so the verifier passes it, and every check
/// in this backend passes it too; it surfaces at the Apple reader as an
/// undefined symbol named `llvm.scmp.i32.i64`, which identifies neither the
/// function it is in nor anything the author typed. Othello's Monte-Carlo
/// kernel hit exactly this, and the workaround in its source -- writing the
/// winner test as `Int(b > w) * 2 - Int(b != w)` -- exists only because of it.
///
/// Selects rather than the subtraction of two zexts, deliberately: that
/// subtraction is the canonical shape InstCombine matches, so emitting it here
/// would invite the fold straight back if any later pass runs it.
void lowerThreeWayCompares(llvm::Module &m) {
  llvm::SmallVector<llvm::CallInst *, 8> work;
  for (llvm::Function &fn : m)
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb)
        if (auto *call = llvm::dyn_cast<llvm::CallInst>(&inst))
          if (llvm::Function *callee = call->getCalledFunction())
            if (callee->getIntrinsicID() == llvm::Intrinsic::scmp ||
                callee->getIntrinsicID() == llvm::Intrinsic::ucmp)
              work.push_back(call);

  for (llvm::CallInst *call : work) {
    bool isSigned =
        call->getCalledFunction()->getIntrinsicID() == llvm::Intrinsic::scmp;
    llvm::Value *lhs = call->getArgOperand(0);
    llvm::Value *rhs = call->getArgOperand(1);
    // The result width is independent of the operand width -- `llvm.scmp.i32.i64`
    // compares two i64s and answers in i32 -- so every constant below is built
    // from the RESULT type and never from the operands.
    llvm::Type *resTy = call->getType();
    llvm::IRBuilder<> b(call);
    llvm::Value *gt =
        isSigned ? b.CreateICmpSGT(lhs, rhs) : b.CreateICmpUGT(lhs, rhs);
    llvm::Value *lt =
        isSigned ? b.CreateICmpSLT(lhs, rhs) : b.CreateICmpULT(lhs, rhs);
    llvm::Value *below = b.CreateSelect(
        lt, llvm::ConstantInt::getSigned(resTy, -1),
        llvm::ConstantInt::get(resTy, 0));
    llvm::Value *res =
        b.CreateSelect(gt, llvm::ConstantInt::get(resTy, 1), below);
    call->replaceAllUsesWith(res);
    call->eraseFromParent();
  }
}

llvm::Error legalizeModule(llvm::Module &m) {
  llvm::LLVMContext &c = m.getContext();
  m.setTargetTriple(llvm::Triple(kAirTriple));
  // FIRST: every pass below reasons about the inlined shape.
  inlineInternalHelpers(m);
  mangleAirOps(m);
  remapAddressSpaces(m);
  deviceizeCapturedPointers(m);
  // Both clean up after the address-space retyping above.
  refreshOverloadedMemIntrinsics(m);
  dropNoOpAddrSpaceCasts(m);
  // Inlined helpers are already folded in by inlineInternalHelpers above, so
  // no second pass after an inliner is needed here (unlike upstream, whose
  // inliner runs mid-pipeline).
  lowerThreeWayCompares(m);

  // Metal has no 64-bit floats anywhere (MSL has no `double`); emitting the
  // type produces bitcode the AIR reader rejects opaquely. Diagnose cleanly.
  for (llvm::Function &fn : m) {
    if (fn.isDeclaration())
      continue;
    for (llvm::BasicBlock &bb : fn)
      for (llvm::Instruction &inst : bb) {
        // Types Metal/AIR simply does not have. Emitting them yields
        // bitcode the driver rejects opaquely ("Compilation failed due to
        // an interrupted compilation"); diagnose at the source instead.
        auto unsupported = [](llvm::Type *ty) -> const char * {
          llvm::Type *scalar = ty->isVectorTy() ? ty->getScalarType() : ty;
          if (scalar->isDoubleTy() || scalar->isFP128Ty() ||
              scalar->isX86_FP80Ty())
            return "float64/float128";
          if (auto *it = llvm::dyn_cast<llvm::IntegerType>(scalar))
            if (it->getBitWidth() > 64)
              return "integers wider than 64 bits";
          return nullptr;
        };
        const char *bad = unsupported(inst.getType());
        for (llvm::Value *operand : inst.operands())
          if (!bad)
            bad = unsupported(operand->getType());
        if (bad)
          return llvm::createStringError(
              llvm::inconvertibleErrorCode(),
              "%s not supported on Metal/AIR (in kernel '%s'): Metal has "
              "neither a double nor a 128-bit integer type",
              bad, fn.getName().str().c_str());
      }
  }

  // Kernels: defined, externally-visible functions.
  llvm::SmallVector<llvm::Function *, 4> kernels;
  for (llvm::Function &fn : m)
    if (!fn.isDeclaration() && !fn.hasLocalLinkage())
      kernels.push_back(&fn);

  llvm::NamedMDNode *airKernels = m.getOrInsertNamedMetadata("air.kernel");
  for (llvm::Function *fn : kernels) {
    llvm::SmallVector<llvm::Metadata *, 8> argMD;
    llvm::Function *legal = legalizeKernel(*fn, argMD);
    legal->setCallingConv(llvm::CallingConv::C);
    airKernels->addOperand(llvm::MDNode::get(
        c, {llvm::ConstantAsMetadata::get(legal), llvm::MDNode::get(c, {}),
            llvm::MDNode::get(c, argMD)}));
  }

  // Module flags and AIR identification, per the golden sample.
  auto addFlag = [&](llvm::StringRef name, uint32_t value, uint32_t behavior) {
    m.addModuleFlag(static_cast<llvm::Module::ModFlagBehavior>(behavior), name,
                    value);
  };
  if (!m.getModuleFlag("wchar_size"))
    addFlag("wchar_size", 4, llvm::Module::Error);
  if (!m.getModuleFlag("frame-pointer"))
    addFlag("frame-pointer", 2, llvm::Module::Max);
  addFlag("air.max_device_buffers", 31, llvm::Module::Max);
  addFlag("air.max_constant_buffers", 31, llvm::Module::Max);
  addFlag("air.max_threadgroup_buffers", 31, llvm::Module::Max);
  addFlag("air.max_textures", 128, llvm::Module::Max);
  addFlag("air.max_read_write_textures", 8, llvm::Module::Max);
  addFlag("air.max_samplers", 16, llvm::Module::Max);
  if (!m.getModuleFlag("SDK Version")) {
    llvm::SmallVector<uint32_t, 2> sdk = {14, 2};
    m.addModuleFlag(llvm::Module::Warning, "SDK Version",
                    llvm::ConstantDataArray::get(c, sdk));
  }

  auto setVersionMD = [&](llvm::StringRef name,
                          llvm::ArrayRef<llvm::Metadata *> elts) {
    llvm::NamedMDNode *node = m.getOrInsertNamedMetadata(name);
    if (node->getNumOperands() == 0)
      node->addOperand(llvm::MDNode::get(c, elts));
  };
  setVersionMD("air.version", {mdI32(c, 2), mdI32(c, 6), mdI32(c, 0)});
  setVersionMD("air.language_version",
               {mdStr(c, "Metal"), mdI32(c, 3), mdI32(c, 1), mdI32(c, 0)});
  setVersionMD("air.compile_options",
               {mdStr(c, "air.compile.denorms_disable")});
  setVersionMD("air.source_file_name", {mdStr(c, "mojo-kernel")});
  llvm::NamedMDNode *ident = m.getOrInsertNamedMetadata("llvm.ident");
  if (ident->getNumOperands() == 0)
    ident->addOperand(llvm::MDNode::get(
        c, {mdStr(c, "MacVegaFork AIR backend (KGEN)")}));

  // The module is handed to Apple's clang-17-era `metal -x ir` as TEXT;
  // strip attributes whose llvm-22 textual spelling that parser rejects
  // (e.g. nocapture now prints as `captures(none)`, `range(...)` is new).
  auto scrub = [](llvm::Function &fn) {
    // Host-side target attributes are meaningless (and fatal) to the
    // driver's AIR->GCN compiler; the golden sample carries neither.
    fn.removeFnAttr("target-cpu");
    fn.removeFnAttr("target-features");
    fn.removeFnAttr("tune-cpu");
    // Ours, not Apple's: the exported-kernel mark stamped by AirLowering's
    // markExportedKernel, and the byval attributes carrying the marshaled-
    // argument-pack typing. Both did their job by legalizeKernel; neither
    // belongs in a module handed to the AIR reader.
    fn.removeFnAttr("air-kernel");
    // Only external declarations, to match the golden sample. LLVM requires
    // local linkage to imply dso_local ("GlobalValue with local linkage or
    // non-default visibility must be dso_local!"), so clearing it on internal
    // helpers produced invalid IR that the AIR reader silently tolerated.
    if (!fn.hasLocalLinkage())
      fn.setDSOLocal(false);
    for (llvm::Argument &arg : fn.args()) {
      arg.removeAttr(llvm::Attribute::ByVal);
      arg.removeAttr(llvm::Attribute::Captures);
      arg.removeAttr(llvm::Attribute::Range);
      arg.removeAttr(llvm::Attribute::Initializes);
      arg.removeAttr(llvm::Attribute::DeadOnUnwind);
      arg.removeAttr(llvm::Attribute::Writable);
    }
    fn.removeRetAttr(llvm::Attribute::Range);

    // And the same attributes where they actually appear: on the CALL, not on
    // the declaration. Stripping only the declaration leaves
    //
    //     %161 = tail call range(i64 0, 65) i64 @llvm.ctpop.i64(i64 %x)
    //
    // untouched, and this machine's AIR reader -- Apple metal 32023.101, a
    // clang-17 era front end -- rejects the whole module for it with
    //
    //     LLVM ERROR: Invalid bitcode file!
    //
    // which names no attribute, no function and no line. `range` is an
    // LLVM-19 attribute that our llvm-22 optimiser infers on ctpop and the
    // saturating-arithmetic intrinsics; it is pure range INFORMATION, so
    // dropping it costs nothing the reader could have used.
    //
    // Only othello reaches it in the example corpus, because it is the only
    // one doing bit-board popcounts, which is why this survived a full sweep
    // of the others. The sister fork does not see it either: its Metal
    // toolchain is 32023.830 and accepts the attribute.
    for (llvm::BasicBlock &bb : fn) {
      for (llvm::Instruction &inst : bb) {
        auto *call = llvm::dyn_cast<llvm::CallBase>(&inst);
        if (!call)
          continue;
        call->removeRetAttr(llvm::Attribute::Range);
        for (unsigned i = 0, e = call->arg_size(); i != e; ++i) {
          call->removeParamAttr(i, llvm::Attribute::Range);
          call->removeParamAttr(i, llvm::Attribute::Captures);
          call->removeParamAttr(i, llvm::Attribute::Initializes);
          call->removeParamAttr(i, llvm::Attribute::DeadOnUnwind);
          call->removeParamAttr(i, llvm::Attribute::Writable);
        }
      }
    }

    // Instruction FLAGS newer than the reader, for the same reason and with
    // the same cost: none. These are optimiser assertions, not semantics --
    // dropping them loses information the AIR reader never had a way to use.
    //
    //   trunc nuw / nsw   LLVM 19
    //   zext nneg         LLVM 18
    //   or disjoint       LLVM 18
    //
    // Apple's `metal -x ir` names this one where the bitcode reader does not.
    // Fed the same module as TEXT it says
    //
    //     error: expected type
    //       %28 = trunc nuw nsw i64 %18 to i32
    //
    // while the bitcode path says only "Unexpected bitcode file!" -- a
    // different error from the `range` attribute's "Invalid bitcode file!",
    // which is the one hint that they were two defects and not one. Passing a
    // rejected module back through `metal -x ir` is the cheapest way to make
    // this class of failure name itself.
    for (llvm::BasicBlock &bb : fn) {
      for (llvm::Instruction &inst : bb) {
        if (auto *tr = llvm::dyn_cast<llvm::TruncInst>(&inst)) {
          tr->setHasNoUnsignedWrap(false);
          tr->setHasNoSignedWrap(false);
          continue;
        }
        if (auto *nn = llvm::dyn_cast<llvm::PossiblyNonNegInst>(&inst)) {
          nn->setNonNeg(false);
          continue;
        }
        if (auto *dj = llvm::dyn_cast<llvm::PossiblyDisjointInst>(&inst))
          dj->setIsDisjoint(false);
      }
    }
  };
  for (llvm::Function &fn : m)
    scrub(fn);
  // Loop metadata does not go to the driver. Before the unroller existed this
  // module carried none; LLVM's unroller stamps `llvm.loop.unroll.disable`
  // on what it chose not to unroll, Apple's compiler honours that too, and
  // the measured difference upstream was Apple unrolling the remainder as it
  // sees fit (FMA-chain bench at 64 chains: 3,192 with the metadata, 3,373
  // without -- an 8x matmul loss was traced to the same leak). Dropping every
  // `!llvm.loop` attachment here is what makes the unroller's decisions
  // end at OUR module boundary.
  // AIR_KEEP_LOOP_MD=1 keeps it for a comparison.
  if (!airKnobEnabled("AIR_KEEP_LOOP_MD", false)) {
    if (airKnob("AIR_KEEP_LOOP_MD"))
      fprintf(stderr, "[air-knobs] AIR_KEEP_LOOP_MD=0\n");
    for (llvm::Function &fn : m)
      for (llvm::BasicBlock &bb : fn)
        for (llvm::Instruction &inst : bb)
          if (inst.hasMetadata(llvm::LLVMContext::MD_loop))
            inst.setMetadata(llvm::LLVMContext::MD_loop, nullptr);
  }
  return llvm::Error::success();
}

//===----------------------------------------------------------------------===//
// Backend
//===----------------------------------------------------------------------===//

class AirBackend final : public TargetBackend {
public:
  const TargetTraits *traits() const override { return &AirTraits::get(); }

  SplitStrategy splitStrategy(const CompilationOptions &) const override {
    return SplitStrategy::PerExported;
  }
  bool isOffload() const override { return true; }
  bool isBaseTarget() const override { return false; }

  /// The stdlib reaches AIR builtins through `llvm.call_intrinsic` ops named
  /// `llvm.air.*`, which are not real LLVM intrinsics and fail MLIR->LLVM
  /// translation. Rewrite them into plain calls to `air.*`-named external
  /// functions (legal names); the AIR legalizer converts those calls into
  /// trailing kernel parameters later.
  void
  prepareModuleForLowering(mlir::Operation *module,
                           const CompilationOptions &options) const override {
    auto moduleOp = llvm::dyn_cast<mlir::ModuleOp>(module);
    if (!moduleOp)
      return;
    mlir::SymbolTable symtab(moduleOp);
    llvm::SmallVector<mlir::LLVM::CallIntrinsicOp, 8> worklist;
    moduleOp.walk([&](mlir::LLVM::CallIntrinsicOp op) {
      if (op.getIntrin().starts_with("llvm.air."))
        worklist.push_back(op);
    });
    for (mlir::LLVM::CallIntrinsicOp op : worklist) {
      llvm::StringRef airName = op.getIntrin().drop_front(strlen("llvm."));
      mlir::OpBuilder b(op);
      auto fn = symtab.lookup<mlir::LLVM::LLVMFuncOp>(airName);
      if (!fn) {
        mlir::OpBuilder declBuilder(moduleOp.getBodyRegion());
        auto fnType = mlir::LLVM::LLVMFunctionType::get(
            op.getNumResults() ? op.getResult(0).getType()
                               : mlir::LLVM::LLVMVoidType::get(
                                     moduleOp.getContext()),
            llvm::to_vector(op.getArgs().getTypes()));
        fn = declBuilder.create<mlir::LLVM::LLVMFuncOp>(op.getLoc(), airName,
                                                        fnType);
        symtab.insert(fn);
      }
      auto call =
          b.create<mlir::LLVM::CallOp>(op.getLoc(), fn, op.getArgs());
      if (op.getNumResults())
        op.getResult(0).replaceAllUsesWith(call.getResult());
      op.erase();
    }
  }

  /// AIR has no LLVM codegen target. The TargetMachine (opt pipeline only —
  /// emission goes through emitObject/emitBitcode) is built for arm64, the
  /// same convention the upstream comment in CompilationOptions describes.
  CompilationOptions
  adjustOptionsForTargetMachine(const CompilationOptions &options,
                                llvm::StringRef moduleTriple) const override {
    CompilationOptions adjusted = options;
    adjusted.targetTriple = AirTraits::get().codegenTriple(moduleTriple);
    adjusted.targetCpu = "generic";
    adjusted.targetFeatures = "";
    return adjusted;
  }

protected:
  std::optional<unsigned> sharedMemoryAddressSpace() const override {
    return 3; // AIR threadgroup memory
  }

public:
  /// D7, resolved upstream 2026-09-06 (oracles findings/d7-unrolled-matmul.md)
  /// for Apple's GPU; the same physics holds for this card. A GCN lane is
  /// scalar: the wave is the SIMD unit, MSL vectors stop at four wide, and a
  /// `<16 x float>` fmul has no unit to land on. SLP vectorization of a fully
  /// unrolled register matmul folds scalar FMAs into wide ops that Apple's
  /// AIR->GCN compiler then has to scalarize back, at a loss (measured 9%
  /// on an M4; measured on this card in the W4 gate below). Off by default;
  /// the knob puts it back for a comparison.
  bool wantsVectorization() const override {
    return airKnobEnabled("AIR_VECTORIZE", false);
  }

  /// VectorCombine separately from SLP: AIR_VECTOR_COMBINE (default follows
  /// AIR_VECTORIZE). The two pull in opposite directions on this target --
  /// SLP packing of scalars costs the fully unrolled matmul under Apple's
  /// compiler, while VectorCombine's folding of insert/extract chains around
  /// SIMD-typed accumulators is what lets the loop unroller see a small
  /// body -- so they are measured apart.
  bool wantsVectorCombine() const override {
    if (auto v = airKnob("AIR_VECTOR_COMBINE")) {
      fprintf(stderr, "[air-knobs] AIR_VECTOR_COMBINE=%s\n", v->c_str());
      return airKnobEnabled("AIR_VECTOR_COMBINE", false);
    }
    return wantsVectorization();
  }

  /// LLVM's partial/runtime loop unroller, at its standard O3 position, on by
  /// default: the shared pipeline has no unroller of its own, and a rolled
  /// GPU loop pays its counter, compare and branch per useful instruction.
  /// Measured upstream (oracles findings/d7-unrolled-matmul.md): the FMA-
  /// chain bench 411 -> 1,922 GFLOP/s at one chain and the M4's full
  /// 3.6 TFLOP/s from eight, checksums identical; the register matmuls and
  /// STREAM unchanged. AIR_UNROLL=0 turns it off for a comparison.
  bool wantsPartialUnrolling() const override {
    if (auto v = airKnob("AIR_UNROLL"))
      fprintf(stderr, "[air-knobs] AIR_UNROLL=%s\n", v->c_str());
    const bool on = airKnobEnabled("AIR_UNROLL", true);
    if (on)
      applyUnrollThresholdsOnce();
    return on;
  }

  /// LLVM's unroll thresholds are tuned for CPUs and count IR instructions:
  /// a SIMD[16] accumulator updated lane by lane is 64 instructions to the
  /// unroller and 16 FMAs to the GPU, so the default partial threshold of
  /// 150 lets it unroll twice and no more. With the body-size gate below
  /// keeping large and branching loops out, the threshold can be generous:
  /// AIR_UNROLL_PARTIAL_THRESHOLD (default 1024) and a count cap of 32. Set
  /// once per process through LLVM's option registry; nothing else in this
  /// process runs the unroller (the host pipeline has none).
  static void applyUnrollThresholdsOnce() {
    static bool done = false;
    if (done)
      return;
    done = true;
    unsigned partial = 1024;
    if (auto v = airKnob("AIR_UNROLL_PARTIAL_THRESHOLD")) {
      fprintf(stderr, "[air-knobs] AIR_UNROLL_PARTIAL_THRESHOLD=%s\n",
              v->c_str());
      partial = (unsigned)atoi(v->c_str());
    }
    auto &opts = llvm::cl::getRegisteredOptions();
    auto set = [&](llvm::StringRef name, unsigned value) {
      auto it = opts.find(name);
      if (it == opts.end()) {
        fprintf(stderr, "[air-knobs] LLVM option '%s' not registered; unroll "
                        "thresholds left at LLVM's defaults\n",
                name.str().c_str());
        return;
      }
      // An occurrence, not just a value: LLVM's unrolling preferences take a
      // command-line override only when the option has one.
      it->second->addOccurrence(1, name, std::to_string(value));
    };
    set("unroll-partial-threshold", partial);
    set("unroll-max-count", 32);
  }

  /// The body-size gate for that unroller: AIR_UNROLL_LIMIT instructions
  /// (default 128; 0 = no limit). Chosen against the benches: the FMA-chain
  /// loop body is 4-70, the rolled matmuls' inner loops under 40, and the
  /// source-unrolled K-steps that must be left alone 150-700.
  /// AIR_UNROLL_GATE=wide admits multi-block loops that touch only
  /// threadgroup memory and make no calls; the default is single-block loops
  /// only (measured upstream: the wide gate with the 1024 partial threshold
  /// takes a rolled matmul from 957 to 794 GFLOP/s, the narrow one leaves it
  /// alone).
  bool unrollSingleBlockOnly() const override {
    if (auto v = airKnob("AIR_UNROLL_GATE")) {
      fprintf(stderr, "[air-knobs] AIR_UNROLL_GATE=%s\n", v->c_str());
      return *v != "wide";
    }
    return true;
  }

  unsigned unrollBodyLimit() const override {
    if (auto v = airKnob("AIR_UNROLL_LIMIT")) {
      fprintf(stderr, "[air-knobs] AIR_UNROLL_LIMIT=%s\n", v->c_str());
      return (unsigned)atoi(v->c_str());
    }
    return 128;
  }

  /// D7 experiment knob. AIR_OPT_LEVEL=0|1|2 replaces the shared O3 pipeline
  /// for the DEVICE module with PassBuilder's default pipeline at that level;
  /// unset or 3 leaves the shared pipeline in charge.
  bool buildLLVMPipeline(llvm::ModulePassManager &mpm, llvm::PassBuilder &pb,
                         const CompilationOptions &) const override {
    auto lvl = airKnob("AIR_OPT_LEVEL");
    if (!lvl)
      return false;
    fprintf(stderr, "[air-knobs] AIR_OPT_LEVEL=%s\n", lvl->c_str());
    if (*lvl == "0") {
      mpm = pb.buildO0DefaultPipeline(llvm::OptimizationLevel::O0);
      return true;
    }
    if (*lvl == "1") {
      mpm = pb.buildPerModuleDefaultPipeline(llvm::OptimizationLevel::O1);
      return true;
    }
    if (*lvl == "2") {
      mpm = pb.buildPerModuleDefaultPipeline(llvm::OptimizationLevel::O2);
      return true;
    }
    return false;
  }

  /// Runs after the TargetMachine exists and BEFORE optimizeLLVMModule. This
  /// is where the host target attributes have to come off every function.
  ///
  /// KGEN's LLVM lowering stamps `target-cpu`, `target-features` and
  /// `tune-cpu` on each lowered function from the kgen.target attr
  /// (attachTargetPassthroughAttrs). For an AIR target the feature string is
  /// "+metal3_2,+air2_7_0"-shaped, and the TargetMachine is x86_64 -- AIR has
  /// no LLVM subtarget, so we borrow the host's for the opt pipeline. The
  /// first optimizer pass that asks `TM.getSubtargetImpl(F)` builds a
  /// subtarget FROM THAT ATTRIBUTE, and LLVM's feature parser answers, on
  /// every GPU compile, "'+metal3_2' is not a recognized feature for this
  /// target (ignoring feature)".
  ///
  /// Harmless to the output -- the scrub in legalizeModule strips the same
  /// attributes before emission, and the AIR reader never sees them -- but
  /// the scrub runs after the whole pipeline, which is after the warning. So
  /// it was noise on every build (this fork's builds have carried it since
  /// the first AIR emission), and a warning nobody reads is the kind that
  /// hides the one that matters. This does the per-function half, at the one
  /// point that is early enough. Declarations too: getSubtargetImpl is asked
  /// about callees as well as bodies.
  void finalizeModuleForTarget(llvm::Module &module, llvm::TargetMachine &,
                               llvm::StringRef) const override {
    // D7 experiment knob: AIR_SHARED_ALIGN=N raises every threadgroup
    // global's alignment to N before the opt pipeline, so alignment inference
    // can stamp vector loads from them with more than the element's 4.
    if (auto sa = airKnob("AIR_SHARED_ALIGN")) {
      long n = atol(sa->c_str());
      if (n >= 8 && (n & (n - 1)) == 0)
        for (llvm::GlobalVariable &g : module.globals())
          if (isSharedMemoryGlobal(g) &&
              g.getAlign().valueOrOne().value() < (uint64_t)n)
            g.setAlignment(llvm::Align((uint64_t)n));
    }
    for (llvm::Function &fn : module) {
      fn.removeFnAttr("target-cpu");
      fn.removeFnAttr("target-features");
      fn.removeFnAttr("tune-cpu");
    }
  }

  void emitBitcode(llvm::Module &module,
                   llvm::raw_pwrite_stream &os) const override {
    // Deliberately NOT legalized. emitBitcode serves the --emit bitcode views
    // (EmitAs::LLVM_BITCODE / LLVM_OPT_BITCODE in ObjectCompiler.cpp), whose
    // point is to show the module as the pipeline produced it; the
    // reader-compatible AIR artifact is emitObject's metallib alone. Running
    // legalizeModule here as well would also corrupt any module that later
    // goes through emitObject: it is not idempotent (each run appends another
    // !air.kernel operand per kernel).
    M::KGEN::LLVM::WriteBitcode17ToFile(module, os,
                               /*ShouldPreserveUseListOrder=*/false,
                               /*Index=*/nullptr, /*GenerateHash=*/false,
                               /*ModHash=*/nullptr);
  }

  ErrorOr<BufferRef> emitAssembly(llvm::Module &module,
                                  EmitContext &ctx) const override {
    // Legalized textual IR: the debugging/`--emit=asm` view of the AIR.
    if (llvm::Error err = legalizeModule(module))
      return Error("AIR legalization failed: " +
                   llvm::toString(std::move(err)));
    WriteableBufferRef buf = WriteableBuffer::get();
    module.print(*buf, nullptr); // WriteableBuffer is a raw_pwrite_stream
    return buf;
  }

  ErrorOr<BufferRef> emitObject(llvm::Module &module,
                                EmitContext &ctx) const override {
    if (llvm::Error err = legalizeModule(module))
      return Error("AIR legalization failed: " +
                   llvm::toString(std::move(err)));

    // Gate: invalid IR must not reach the encoder. Downstream it is reported
    // only as "Invalid record", or it survives every file-level check and
    // kills the driver's compiler service at pipeline creation -- a symptom
    // shared by a dozen unrelated defects. VEGA_AIR_NO_VERIFY=1 downgrades
    // this to a warning if it ever blocks work it should not.
    if (auto bad = verifyBeforeEmit(module, "AIR legalization")) {
      // Keep the rejected module for postmortem; the gate is the diagnosis.
      if (const char *keep = ::getenv("VEGA_KEEP_AIR")) {
        std::error_code ec;
        llvm::raw_fd_ostream dbg(std::string(keep) + "/" +
                                     artifactStem(module.getName()) +
                                     ".rejected.ll",
                                 ec);
        if (!ec)
          module.print(dbg, nullptr);
      }
      if (::getenv("VEGA_AIR_NO_VERIFY"))
        llvm::errs() << "[air-verify] " << *bad << "\n";
      else
        return Error(*bad);
    }

    // Retained artifacts are named per kernel (see artifactStem):
    // VEGA_KEEP_AIR=<dir> collects <kernel>.pre.ll here -- the canonical
    // IR as legalized, before the LLVM-17 downgrade pipeline -- then
    // <kernel>.post.ll after it, and <kernel>.air / <kernel>.metallib below.
    std::string stem;
    if (const char *keep = ::getenv("VEGA_KEEP_AIR")) {
      stem = artifactStem(module.getName());
      std::error_code ec;
      llvm::raw_fd_ostream dbg(std::string(keep) + "/" + stem + ".pre.ll", ec);
      if (!ec)
        module.print(dbg, nullptr);
    }

    // Downgrade modern IR constructs to what the LLVM-17-era AIR reader
    // accepts (in-tree pass, built for exactly this).
    {
      llvm::PassBuilder pb;
      llvm::LoopAnalysisManager lam;
      llvm::FunctionAnalysisManager fam;
      llvm::CGSCCAnalysisManager cgam;
      llvm::ModuleAnalysisManager mam;
      pb.registerModuleAnalyses(mam);
      pb.registerCGSCCAnalyses(cgam);
      pb.registerFunctionAnalyses(fam);
      pb.registerLoopAnalyses(lam);
      pb.crossRegisterProxies(lam, fam, cgam, mam);
      llvm::ModulePassManager mpm;
      // Metal kernels are conventionally fully inlined, and AMD's backend
      // cannot trace a buffer resource across a call boundary — a store
      // The published Metal emission machinery, by its own declarations:
      // BitcodeWriter17.cpp:15 — "for writing Metal bitcode"; Apple's AIR
      // reader is LLVM-18-based (BitcodeWriter17.cpp ~1765) and requires
      // typed POINTER records (opaque record code 25 presents as "Failed to
      // upgrade function bitcode" at pipeline creation).
      // LLVMIRDowngradePass is the published MetalAIRPass skeleton
      // (LLVMIRDowngradePass.cpp:184) — lifetime-intrinsic downgrading
      // today; our legalizeModule above supplies the body that upstream
      // kept closed. PointerRewriter un-opaques for the writer.
      mpm.addPass(LLVMIRDowngradePass());
      mpm.addPass(PointerRewriter());
      mpm.run(module, mam);
    }

    // Post-pipeline view, immediately before bitcode serialization: after
    // LLVMIRDowngradePass + PointerRewriter. Distinct from .pre.ll above;
    // these two used to be written at this same point under different
    // names, so the "pre" file was a copy of the post one and neither
    // survived a multi-kernel build.
    if (const char *keep = ::getenv("VEGA_KEEP_AIR")) {
      std::error_code ec;
      llvm::raw_fd_ostream dbg(std::string(keep) + "/" + stem + ".post.ll",
                               ec);
      if (!ec)
        module.print(dbg, nullptr);
    }

    // Emission: AIR bitcode via the cooperating PointerRewriter +
    // BitcodeWriter17 pair (typed POINTER records), wrapped in the bitcode
    // wrapper header, packaged by `xcrun metallib`.
    llvm::SmallVector<char, 0> bc;
    {
      llvm::raw_svector_ostream bcos(bc);
      M::KGEN::LLVM::WriteBitcode17ToFile(module, bcos,
                                          /*ShouldPreserveUseListOrder=*/false,
                                          /*Index=*/nullptr,
                                          /*GenerateHash=*/false,
                                          /*ModHash=*/nullptr);
    }
    llvm::SmallString<128> airPath, libPath;
    if (llvm::sys::fs::createTemporaryFile("vega-kernel", "air", airPath))
      return Error("failed to create temporary .air file");
    if (llvm::sys::fs::createTemporaryFile("vega-kernel", "metallib", libPath))
      return Error("failed to create temporary .metallib file");
    {
      std::error_code ec;
      llvm::raw_fd_ostream out(airPath, ec);
      if (ec)
        return Error("failed to open temporary .air for writing");
      // WriteBitcode17ToFile emits the bitcode wrapper header itself.
      out.write(bc.data(), bc.size());
    }

    // Retain the .air before xcrun touches it: the temp file is removed the
    // moment packing succeeds or fails, which was exactly the one moment the
    // copy used to be made -- a reader that rejects the bitcode (sometimes
    // including modern LLVM's own; writer bugs exist) left nothing to look at.
    if (const char *keep = ::getenv("VEGA_KEEP_AIR"))
      llvm::sys::fs::copy_file(airPath,
                               (std::string(keep) + "/" + stem + ".air"));

    llvm::ErrorOr<std::string> xcrun = llvm::sys::findProgramByName("xcrun");
    if (!xcrun)
      return Error("xcrun not found; the AIR emitter needs Xcode");
    llvm::SmallString<128> errPath;
    if (llvm::sys::fs::createTemporaryFile("vega-metal", "err", errPath))
      return Error("failed to create temporary stderr file");
    llvm::SmallVector<llvm::StringRef, 12> args = {
        *xcrun, "-sdk", "macosx", "metallib", airPath, "-o", libPath};
    std::optional<llvm::StringRef> redirects[3] = {
        std::nullopt, std::nullopt, llvm::StringRef(errPath)};
    std::string errMsg;
    int rc = llvm::sys::ExecuteAndWait(*xcrun, args, std::nullopt, redirects,
                                       0, 0, &errMsg);
    if (rc != 0) {
      std::string toolErr;
      if (auto buf = llvm::MemoryBuffer::getFile(errPath))
        toolErr = (*buf)->getBuffer().str();
      llvm::sys::fs::remove(errPath);
      llvm::sys::fs::remove(libPath);
      // Keep the rejected .air for postmortem; the error names its path.
      return Error(Twine("xcrun metallib failed (rc=") + Twine(rc) +
                   ") on " + airPath + ": " + toolErr + errMsg);
    }
    llvm::sys::fs::remove(errPath);

    // Retained metallib, same per-kernel stem as the .air/.ll artifacts.
    if (const char *keep = ::getenv("VEGA_KEEP_AIR"))
      llvm::sys::fs::copy_file(libPath,
                               (std::string(keep) + "/" + stem + ".metallib"));
    auto libBufOr = llvm::MemoryBuffer::getFile(libPath);
    if (!libBufOr) {
      llvm::sys::fs::remove(libPath);
      return Error("failed to read packed metallib");
    }
    llvm::sys::fs::remove(airPath);
    llvm::sys::fs::remove(libPath);
    if (!libBufOr) {
      llvm::sys::fs::remove(libPath);
      return Error("failed to read packed metallib");
    }
    llvm::sys::fs::remove(libPath);

    WriteableBufferRef out = WriteableBuffer::get();
    *out << (*libBufOr)->getBuffer();
    return out;
  }

  ErrorOr<BufferRef> createArchive(llvm::MutableArrayRef<BufferRef>,
                                   llvm::StringRef,
                                   EmitContext &) const override {
    return Error("AirBackend::createArchive is not wired");
  }
};

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wglobal-constructors"
RegisterTargetBackend<AirBackend> registerAirBackend;
#pragma GCC diagnostic pop

} // namespace
} // namespace M::KGEN

# ===----------------------------------------------------------------------=== #
# AIR: one shim stem, many signatures, in more than one kernel.
#
# Ported IN SHAPE from the sister fork's test_air_overload_symbols.mojo: the
# property tested is theirs and identical -- `air.*` names get none of LLVM's
# per-overload mangling, so every operand combination of a stem must resolve
# to its own declaration or the first signature translated wins and the next
# call asserts/crashes. The stems are not: theirs mixes the simdgroup_matrix
# MMA family (`air.simdgroup_matrix_*multiply_accumulate`, full-signature
# suffixes), which this card does not have -- spikes/s1-metal-smoke measures
# "simdgroup_matrix NO (pipeline: SC compilation failure)" -- and its target
# is apple-m4. Ours mixes the payload-suffixed stems that DO exist here
# (shuffle_xor / sum across f16/f32/int32), which exercise the same
# one-stem-many-signatures collision in mangleAirOps.
#
# It is a COMPILE test: reaching codegen at all is the assertion. Both
# kernels go through SEPARATE `_compile_code` invocations, i.e. separate
# modules; the same-module shape is not reachable through `_compile_code`
# (SplitStrategy::PerExported hands the object backend one kernel per
# module).
# ===----------------------------------------------------------------------=== #
# CHECK: compiled True True

from std.gpu.primitives import warp
from max.gpu.host import get_gpu_target
from max.gpu.host.compile import _compile_code
from std.sys.info import _accelerator_arch


def _pair[
    a: DType, width: Int, b: DType
](d_ptr: UnsafePointer[Scalar[DType.float32], MutAnyOrigin]):
    # One stem (shuffle_xor) at several (type, width) signatures -- halves go
    # wide, f32/i32 only shuffle at width 1 (_shuffle_apple_helper's
    # constraint) -- and a second stem (sum) at a further mix: the
    # cross-product the suffixing has to tell apart.
    var x = SIMD[a, width](1)
    var y = warp.shuffle_xor(x, UInt32(1))
    var s = warp.sum(SIMD[b, 4](2))
    d_ptr[0] = Scalar[DType.float32](y[0]) + Scalar[DType.float32](s)


def kernel_mixed_stems(
    d_ptr: UnsafePointer[Scalar[DType.float32], MutAnyOrigin]
):
    _pair[DType.float16, 4, DType.float32](d_ptr)
    _pair[DType.float32, 1, DType.int32](d_ptr)
    _pair[DType.int32, 1, DType.float16](d_ptr)


# The same stems in a different mix, compiled as a SECOND invocation (its own
# module). What it covers: a second compilation over the same stems with the
# signatures in a different order, in one process.
def kernel_mixed_stems_again(
    d_ptr: UnsafePointer[Scalar[DType.float32], MutAnyOrigin]
):
    _pair[DType.float16, 8, DType.int32](d_ptr)
    _pair[DType.float32, 1, DType.float32](d_ptr)
    _pair[DType.float16, 4, DType.float16](d_ptr)  # first in kernel one, last here


def main():
    # Compiling for the accelerator is the whole test: a signature collision
    # aborts the compiler rather than producing a diagnostic, so any regression
    # shows up here as a crash, not a wrong answer.
    var one = _compile_code[
        kernel_mixed_stems,
        target=get_gpu_target[_accelerator_arch()](),
        emission_kind="llvm",
    ]()
    var two = _compile_code[
        kernel_mixed_stems_again,
        target=get_gpu_target[_accelerator_arch()](),
        emission_kind="llvm",
    ]()
    print("compiled", one.asm != "", two.asm != "")

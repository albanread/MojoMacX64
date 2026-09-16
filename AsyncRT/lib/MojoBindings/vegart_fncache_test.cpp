// VegaRT compiled-function cache: the regression gate, and it needs no GPU.
// Links the real VegaRT.cpp against stubbed VegaRTMetal_* entry points, so
// every claim the cache makes -- hit, miss, shared handle, refcount, race,
// teardown order -- is checked on the CPU with no Metal device in sight.
// That matters here: on this Mac both GPUs share IOAcceleratorFamily2, so a
// test that needs the Vega II cannot be run casually.
//
// Build and run without bazel:
//   clang++ -std=c++17 -O1 -g -arch x86_64 -I AsyncRT/lib/MojoBindings \
//       -o /tmp/vegart_fncache_test \
//       AsyncRT/lib/MojoBindings/vegart_fncache_test.cpp \
//       AsyncRT/lib/MojoBindings/VegaRT.cpp && /tmp/vegart_fncache_test
#include "VegaRTInternal.h"
#include <atomic>
#include <cstdio>
#include <cstring>
#include <string>
#include <chrono>
#include <thread>
#include <vector>

// ---- stubbed Metal backend -------------------------------------------------
struct VRMetalCtx { int tag = 7; };
struct VRMetalBuf { int tag = 8; };
struct VRMetalFunc { std::string name; std::string bytes; int32_t dyn; };

static std::atomic<int> g_loads{0}, g_destroys{0}, g_ctxDestroys{0};
static std::atomic<int> g_destroysBeforeCtxDestroy{0};

extern "C" {
int VegaRTMetal_deviceCount(void) { return 1; }
const char *VegaRTMetal_createContext(VRMetalCtx **out, int, char *n, size_t nc,
                                      char *a, size_t ac) {
  *out = new VRMetalCtx();
  snprintf(n, nc, "%s", "Stub Vega (Apple Metal)");
  snprintf(a, ac, "%s", "gfx906");
  return nullptr;
}
void VegaRTMetal_destroyContext(VRMetalCtx *c) {
  g_ctxDestroys.fetch_add(1);
  g_destroysBeforeCtxDestroy.store(g_destroys.load());
  delete c;
}
const char *VegaRTMetal_mtlDevice(VRMetalCtx *, void **o) { *o = nullptr; return nullptr; }
const char *VegaRTMetal_synchronize(VRMetalCtx *) { return nullptr; }
const char *VegaRTMetal_memInfo(VRMetalCtx *, size_t *f, size_t *t) { *f = *t = 0; return nullptr; }
size_t VegaRTMetal_maxAlloc(VRMetalCtx *) { return 0; }
int VegaRTMetal_getAttribute(VRMetalCtx *, int, int *o) { *o = 0; return 0; }
const char *VegaRTMetal_createBuffer(VRMetalBuf **o, void **d, VRMetalCtx *, size_t, bool) { *o = new VRMetalBuf(); *d = *o; return nullptr; }
const char *VegaRTMetal_createSubBuffer(VRMetalBuf **o, void **d, VRMetalBuf *, size_t, size_t) { *o = new VRMetalBuf(); *d = *o; return nullptr; }
void VegaRTMetal_destroyBuffer(VRMetalBuf *b) { delete b; }
void *VegaRTMetal_hostPtr(VRMetalBuf *) { return nullptr; }
const char *VegaRTMetal_mtlBuffer(VRMetalBuf *, void **o, size_t *off) { *o = nullptr; *off = 0; return nullptr; }
const char *VegaRTMetal_copyHtoD(VRMetalBuf *, const void *, size_t) { return nullptr; }
const char *VegaRTMetal_copyDtoH(void *, VRMetalBuf *, size_t) { return nullptr; }
const char *VegaRTMetal_copyDtoD(VRMetalBuf *, VRMetalBuf *, size_t) { return nullptr; }
const char *VegaRTMetal_copyRawHtoD(VRMetalCtx *, uint64_t, const void *, size_t) { return nullptr; }
const char *VegaRTMetal_copyRawDtoH(VRMetalCtx *, void *, uint64_t, size_t) { return nullptr; }
const char *VegaRTMetal_fill(VRMetalBuf *, uint64_t, size_t) { return nullptr; }
const char *VegaRTMetal_loadFunction(VRMetalFunc **out, VRMetalCtx *,
                                     const char *fn, const char *data,
                                     size_t len, int32_t dyn) {
  g_loads.fetch_add(1);
  // A real newLibraryWithData is tens of microseconds; make the race window
  // wide enough that the concurrent test actually exercises the adopt path.
  std::this_thread::sleep_for(std::chrono::milliseconds(2));
  auto *f = new VRMetalFunc{fn ? fn : "", std::string(data, len), dyn};
  *out = f;
  return nullptr;
}
void VegaRTMetal_destroyFunction(VRMetalFunc *f) { if (f) { g_destroys.fetch_add(1); delete f; } }
const char *VegaRTMetal_launch(VRMetalCtx *, VRMetalFunc *, const uint32_t *,
                               const uint32_t *, uint32_t, void *const *,
                               const uint64_t *, const bool *, uint32_t) { return nullptr; }

// ---- the ABI under test ----------------------------------------------------
struct DeviceContextOpaque; struct DeviceFunctionOpaque;
const char *AsyncRT_DeviceContext_create(const DeviceContextOpaque **, const char *, int);
void AsyncRT_DeviceContext_release(const DeviceContextOpaque *);
const char *AsyncRT_DeviceContext_loadFunction(const DeviceFunctionOpaque **,
                                               const DeviceContextOpaque *,
                                               const char *, const char *,
                                               const char *, size_t, int32_t,
                                               const char *, int32_t);
void AsyncRT_DeviceFunction_release(const DeviceFunctionOpaque *);
void AsyncRT_DeviceContext_strfree(const char *);
}

static int fails = 0;
static void check(bool ok, const char *what) {
  printf("  %-58s %s\n", what, ok ? "ok" : "FAIL");
  if (!ok) fails++;
}

// An "MTLB" blob, so the sniff rule in the real backend would take the
// metallib path. Contents are irrelevant to the stub.
static std::string blob(const char *tag, size_t pad) {
  std::string s = "MTLB"; s += tag; s.append(pad, 'x'); return s;
}

typedef const DeviceFunctionOpaque *FnH;
static FnH load(const DeviceContextOpaque *c, const char *mod, const char *fn,
                const std::string &b, int32_t dyn = -1) {
  FnH h = nullptr;
  const char *e = AsyncRT_DeviceContext_loadFunction(&h, c, mod, fn, b.data(),
                                                     b.size(), dyn, "none", 3);
  if (e) { printf("  load error: %s\n", e); AsyncRT_DeviceContext_strfree(e); fails++; }
  return h;
}

int main() {
  const DeviceContextOpaque *ctx = nullptr;
  if (const char *e = AsyncRT_DeviceContext_create(&ctx, "metal", 0)) {
    printf("create failed: %s\n", e); return 1;
  }

  const std::string A = blob("aaaa", 4096), B = blob("bbbb", 4096);
  const char *MODA = "0F1E2D3C4B5A69788796A5B4C3D2E1F0"; // XXH3-128 hex shape
  const char *MODB = "FFEEDDCCBBAA99887766554433221100";

  printf("named-module path (compile_function / enqueue_function[k])\n");
  FnH h1 = load(ctx, MODA, "kern", A);
  FnH h2 = load(ctx, MODA, "kern", A);
  check(g_loads == 1, "second load of the same kernel is a cache hit");
  check(h1 == h2, "both callers get the same DeviceFunction handle");

  AsyncRT_DeviceFunction_release(h1);
  AsyncRT_DeviceFunction_release(h2);
  check(g_destroys == 0, "releasing every caller handle destroys nothing");

  FnH h3 = load(ctx, MODA, "kern", A);
  check(g_loads == 1 && h3 == h1, "still cached after all handles released");
  AsyncRT_DeviceFunction_release(h3);

  printf("keys that must MISS\n");
  FnH d1 = load(ctx, MODA, "other_kern", A);
  check(g_loads == 2, "different function name in the same module");
  FnH d2 = load(ctx, MODB, "kern", B);
  check(g_loads == 3, "different module");
  FnH d3 = load(ctx, MODA, "kern", A, 32768);
  check(g_loads == 4, "different maxDynamicSharedBytes");
  check(d3 != h1, "  ...and it is a distinct handle");
  AsyncRT_DeviceFunction_release(d1);
  AsyncRT_DeviceFunction_release(d2);
  AsyncRT_DeviceFunction_release(d3);

  printf("empty-module path (DeviceExternalFunction / asm String)\n");
  int before = g_loads;
  FnH e1 = load(ctx, "", "kern", A);
  check(g_loads == before + 1, "empty module name does not collide with 'M' keys");
  FnH e2 = load(ctx, "", "kern", A);
  check(g_loads == before + 1, "same bytes hash to the same key: cache hit");
  check(e1 == e2, "  ...and the same handle");
  FnH e3 = load(ctx, nullptr, "kern", B);
  check(g_loads == before + 2, "different bytes under a null module name miss");
  AsyncRT_DeviceFunction_release(e1);
  AsyncRT_DeviceFunction_release(e2);
  AsyncRT_DeviceFunction_release(e3);

  printf("two threads loading the same kernel\n");
  const int N = 8;
  int loadsBefore = g_loads, destroysBefore = g_destroys;
  std::vector<FnH> got(N, nullptr);
  std::vector<std::thread> ts;
  for (int i = 0; i < N; i++)
    ts.emplace_back([&, i] { got[i] = load(ctx, "RACERACERACERACERACERACERACERACE", "hot", A); });
  for (auto &t : ts) t.join();
  bool same = true;
  for (int i = 1; i < N; i++) same = same && got[i] == got[0];
  int raced = g_loads - loadsBefore;
  int losers = g_destroys - destroysBefore;
  check(same, "all threads observe one shared handle");
  check(raced >= 1 && raced <= N, "each racer may compile; none is lost");
  check(losers == raced - 1, "every racer that lost is destroyed, exactly once");
  printf("    (%d threads -> %d compiles, %d losers destroyed)\n", N, raced, losers);
  for (int i = 0; i < N; i++) AsyncRT_DeviceFunction_release(got[i]);

  printf("teardown\n");
  int live = g_loads - g_destroys;
  int destroysAtTeardown = g_destroys;
  AsyncRT_DeviceContext_release(ctx);
  check(g_ctxDestroys == 1, "the Metal context is destroyed once");
  check(g_destroys == destroysAtTeardown + live, "every cached function is destroyed exactly once");
  check(g_destroysBeforeCtxDestroy == destroysAtTeardown,
        "cached functions die AFTER destroyContext drains the queue");

  printf("\n%s  (%d loads, %d destroys)\n", fails ? "FAILED" : "ALL PASS",
         (int)g_loads, (int)g_destroys);
  return fails ? 1 : 0;
}

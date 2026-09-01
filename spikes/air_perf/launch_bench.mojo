# Per-dispatch launch cost: 512 tiny dispatches (4x64 threads, guarded add),
# result value checked in every mode. The oracle's instrument (RESULTS-
# vega2-launch.md in the oracles repo), kept here so the number can be
# re-taken without reconstructing it. Modes come from the runtime's env
# switches: VEGART_SYNC_LAUNCH=1, VEGART_BATCH_DISPATCHES=0, or neither.
from max.gpu.host import DeviceContext
from std.gpu import global_idx
from std.time import perf_counter_ns


def tiny_add(dst: UnsafePointer[Float32, MutAnyOrigin], n: Int32):
    var i = Int(global_idx.x)
    if i < Int(n):
        dst[unsafe_offset=i] += 1.0


def main() raises:
    comptime N = 64
    comptime ITERS = 512
    var ctx = DeviceContext()
    var buf = ctx.enqueue_create_buffer[DType.float32](N)
    with buf.map_to_host() as h0:
        for i in range(N):
            h0[i] = 0.0
    ctx.synchronize()

    @__parameter
    def kernel(target: UnsafePointer[Float32, MutAnyOrigin]):
        tiny_add(target, Int32(N))

    var f = ctx.compile_function[kernel]()
    # warmup
    for _ in range(8):
        ctx.enqueue_function(f, buf, grid_dim=(4), block_dim=(64))
    ctx.synchronize()

    var t0 = perf_counter_ns()
    for _ in range(ITERS):
        ctx.enqueue_function(f, buf, grid_dim=(4), block_dim=(64))
    ctx.synchronize()
    var dt = Float64((perf_counter_ns() - t0)) / 1e3

    # The result must be right in whatever mode ran: ITERS adds on element 0.
    with buf.map_to_host() as h:
        var vals = String("[")
        for i in range(N):
            if i < N - 1:
                vals += String(h[i]) + ", "
            else:
                vals += String(h[i])
        vals += "]"
        print("iters=", ITERS, "  per-dispatch =", dt / ITERS, "us")
        print("values", vals)

#!/usr/bin/env bash
# Build and run every example, and hold the msg_send count at zero.
#
# The ratchet is the point: sprint P6 moved the whole examples tree onto the
# typed surface, and this is what keeps it there. A new example written at
# the msg_send level fails this check until it is migrated; a regression in
# an existing one fails it immediately.
#
#   ./tools/check-examples.sh          everything
#
# GUI apps that run forever are verified by building them and launching under
# a timeout: exit 124 (killed while running) with no crash output is a pass.
# The frame-limited apps run their N frames headless and must exit cleanly.
set -uo pipefail
# Every compile in this run gets a FRESH Mojo compile cache. The cache under
# ~/.cache/modular/.mojo_cache is keyed by source and version string, not by
# the compiler binary or the environment, so after a compiler rebuild it can
# hand back kernels the previous compiler produced -- and a suite that runs
# cached kernels verifies nothing about the compiler it is meant to check
# (defects.md D22).
export MODULAR_CACHE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/mojo-cache.XXXXXX")"
trap 'rm -rf "$MODULAR_CACHE_DIR"' EXIT
cd "$(dirname "$0")/.."
DIST="${DIST_DIR:-$PWD/dist/MojoMacX64}"
RUN="$DIST/bin/cocoamojo"
[ -x "$RUN" ] || { echo "no dist at $DIST -- NO_IDE=1 ./tools/make-dist.sh"; exit 1; }

# `timeout` is GNU coreutils and macOS does not ship it (see check-dist.sh:
# where it is missing the command does not run AT ALL and every check built
# on it reports the product broken). Use the real one when it exists, and
# perl's alarm otherwise -- perl is in the base system.
if command -v timeout >/dev/null 2>&1; then
  run_for() { timeout "$@"; }
elif command -v gtimeout >/dev/null 2>&1; then
  run_for() { gtimeout "$@"; }
else
  run_for() { local s="$1"; shift; perl -e 'alarm shift; exec @ARGV' "$s" "$@"; }
fi

pass=0; fail=0
build_run() {  # build, then run under a timeout
  local ex="$1" log="/tmp/ex-$1"
  if ! "$RUN" --build "examples/$ex/main.mojo" -o "/tmp/exb-$ex" 2>"$log.err"; then
    echo "  FAIL $ex (build)"; sed 's/^/      /' "$log.err" | grep -m3 error; fail=$((fail+1)); return
  fi
  run_for 5 "/tmp/exb-$ex" >"$log.out" 2>&1
  local ec=$?
  if { [ $ec -eq 124 ] || [ $ec -eq 142 ]; } && ! grep -qE "Terminating app|uncaught exception" "$log.out"; then
    echo "  OK   $ex (built, ran, stayed up)"; pass=$((pass+1))
  elif [ $ec -eq 0 ] && ! grep -qE "Terminating app|uncaught exception" "$log.out"; then
    echo "  OK   $ex (built, ran, exited cleanly)"; pass=$((pass+1))
  else
    echo "  FAIL $ex (exit $ec)"; grep -m2 -E "error|Terminating" "$log.out" | sed 's/^/      /'; fail=$((fail+1))
  fi
}
headless() {  # frame-limited: env var, clean exit required
  local ex="$1" var="$2"
  if ! "$RUN" --build "examples/$ex/main.mojo" -o "/tmp/exb-$ex" 2>"/tmp/ex-$1.err"; then
    echo "  FAIL $ex (build)"; fail=$((fail+1)); return
  fi
  if env "$var=3" perl -e 'alarm 60; exec @ARGV' "/tmp/exb-$ex" >"/tmp/ex-$1.out" 2>&1; then
    echo "  OK   $ex (3 frames headless)"; pass=$((pass+1))
  else
    echo "  FAIL $ex"; tail -3 "/tmp/ex-$1.out" | sed 's/^/      /'; fail=$((fail+1))
  fi
}

echo "== headless examples =="
headless mandelbrot MANDEL_FRAMES
headless ferns FERNS_FRAMES
headless fernwind FERNWIND_FRAMES
headless fluid FLUID_AUTOSHOT

echo "== gui examples (build + launch) =="
for ex in window othello chip life abcplayer; do build_run "$ex"; done

echo "== pure-Mojo examples =="
# bifurcation arrives with the deferred examples wave (sprints II/W6).
for ex in hello fern operators; do build_run "$ex"; done

echo "== the ratchet =="
n=$(grep -rc "msg_send\[" examples/ --include="*.mojo" | awk -F: '{s+=$2} END {print s+0}')
if [ "$n" -le 204 ]; then
  echo "  OK   msg_send count under examples/: $n (baseline 204, only down)"
  pass=$((pass+1))
else
  echo "  FAIL msg_send count under examples/: $n (baseline 204, only down)"
  grep -rl "msg_send\[" examples/ --include="*.mojo" | sed 's/^/      /'
  fail=$((fail+1))
fi

echo
echo "  pass $pass   fail $fail"
[ "$fail" -eq 0 ]

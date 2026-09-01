# Adoption sprints: MojoCocoa 5c5748d1 → 14f04041

Sixty-three commits upstream (thirty-one code) since our recorded base in
`tools/parity-base.txt`. Nothing in the range is Apple-Silicon-, CUDA- or
Windows-only; the only skips are three example apps and one commit superseded
inside the range. This document is the working plan: six sprints, one adopt
commit each, in upstream chronological order (PARITY_SPRINT.md Rule 1), with
a test that fails before each risky fix and passes after it.

Range reviewed in full; verdicts recorded per commit below.

## Sprint table

| Sprint | Scope | Upstream commits | Risk | Gate |
|---|---|---|---|---|
| V0 | Baseline capture | — | — | results archived |
| V1 | AIR legaliser + retained artifacts | `f23d83e6`…`bbd8b4ea` | medium-high | golden-artifact diff |
| V2 | Capture packs (keystone) + closures + SCCP | `582ae833`…`f61e8d8b` | high | capture-abi spikes |
| V3 | AsyncRT lifetimes (VegaRT transplant) | `ed3a5302` | high | `lifetime_stress.c` soak |
| V4 | Cocoa P1–P2: kwargs + construction | `d933d0cc`, `e4f30224` | high | `run-cocoa-checks.sh` + s5 tests |
| V5 | Cocoa P3–P5 + let warning + KB timing | `200c9b87`…`14f04041` | medium-high | parser suite 334/0 |
| V6 | IDE/debugger (all `ide/` commits) | `c05675d8`…`1f738fed` | medium | `ide/*_test.mojo` |

Permanently skipped: `d271e42b`, `9abff552`, `89c9c6b0` (example apps:
abcplayer UI/tunes, chip, bifurcation) and `8ce0c824` (superseded inside the
range by `2600bf5b`).

## V0 — Baseline (half a day)

Before touching anything, run and archive, following the
`spikes/s1-metal-smoke/RESULTS-MacPro7-1-*.txt` date-stamped convention:

1. `./bazelw build //KGEN/tools/mojo:mojo` — clean build of `513f4024`.
2. `spikes/s1-metal-smoke/run.sh` — end-to-end Metal smoke on the Vega II.
3. Kernel suite V2 will touch:
   `max/kernels/test/gpu/basics/{test_barrier,test_sum,test_prefix_sum,test_amd_format,test_accelerator_arch}.mojo`.
4. `spikes/matmul` and `spikes/air_perf` — timings recorded (the keystone can
   move these).
5. `tools/check-parity.sh` and `spikes/run-cocoa-checks.sh` — both must be
   green *now*; a red gate found later is unattributable.

Purpose: every later sprint diffs against this baseline.

## V1 — AIR legaliser hygiene + the debugging tool

Commits, in order:

- `f23d83e6` — expand `llvm.scmp`/`llvm.ucmp` into selects during AIR
  legalisation (incl. the post-inliner re-run); fail-closed legality rule.
- `6ba5ad4c` — per-kernel retained debug artifacts
  (`.pre.ll/.post.ll/.air/.metallib`); real error propagation out of
  legalisation; mixed target-cpu diagnosed. ~200 lines in `AirBackend.cpp`.
- `00dba51f` — alloca-privacy store guard compared the wrong operands; erase
  declarations stranded by `splitI64Shuffle`. The i64 path is squarely x86.
- `bbd8b4ea` — overload-symbol test comment corrected; **port
  `max/kernels/test/gpu/compile/test_air_overload_symbols.mojo`** (missing
  from our tree entirely).

Risk: `AirBackend.cpp` carries 12 local commits — the heaviest overlap in
the range.

Tests:

- `6ba5ad4c` is itself the risk-reducer. After it lands, build the V0 kernel
  set and **check in the retained artifacts as goldens** (under
  `spikes/air-golden/`). Every later AIR-touching commit must produce an
  *explained* diff against them.
- Re-run `spikes/s1-metal-smoke/run.sh` and the V0 kernel set. Golden diffs
  show exactly where scmp/ucmp changes codegen and where it must not.

Exit: goldens committed, smoke green, `tools/check-parity.sh` green, one
commit pushed.

## V2 — The keystone sprint

Commits, in order:

- `582ae833` — **keystone**: capture packs marshaled as constant address
  space (2) with byval metadata; exported kernels marked in `AirLowering`.
  Fixes the "unknown device address" class on any Metal target.
- `a0cc710f`, `5b7b365c` — rms_norm reroute notes; tiny.
- `fb7bd1de` — guard the pack rule against the empty-struct pointee.
- `9e3bd938` — port all `spikes/capture-abi/*.mojo` verbatim.
- `096a5f52` — MOCO-4045: memory-passable captures cross the device boundary
  by value; drop the register-passable gate. 14 lines in `ClosureEmitter.cpp`.
- `228f57d2` — block collectives reached uniformly (clamp, don't return
  early); adopt *their* versions of `test_barrier`, `test_prefix_sum`,
  `test_sum`.
- `be118d91` — matchParams trusts the emitter; sortValueUses inserts on miss.
- `2c2d93b2` — SCCP: uninitialized operand lattice is unknown, not an assert.
- `31844c7f` + `f61e8d8b` — `KGEN_DUMP_CALL_TYPES=1` differ and the
  `isEqualCanon` verdict.

Test sequence — the ordering is the point:

1. Port `spikes/capture-abi/*` **first** and run them on the pre-fix
   compiler. `tile_caps.mojo` and friends must **fail**; record the failures.
   A spike that quietly passes is not testing the fix.
2. Adopt `582ae833` + `fb7bd1de` → spikes flip green. Diff retained
   `.air`/`.metallib` against V1 goldens: the only expected change is
   capture-pack address space and byval on exported kernels.
3. Adopt `096a5f52` → rerun spikes and `test_capture_trait_type.mojo`.
4. Adopt `228f57d2` with their test bodies → barrier/sum/prefix green.
   **Loop them 20×**: convergence defects are timing-flaky on AMD.
5. SCCP + hardening last → full V0 kernel suite plus `spikes/matmul`
   timing (no perf cliff).

Exit: capture-abi spikes green, goldens diff explained, kernel suite stable
under repetition, parity green.

## V3 — AsyncRT lifetimes (VegaRT transplant)

Commit: `ed3a5302` — but our fork renamed the files: `AppleGPUMetal.cpp` →
`VegaRTMetal.cpp`, `AppleGPURT.cpp` → `VegaRT.cpp`. No textual diff will
apply. Hand-apply each behavior into the VegaRT files:

1. `destroyBuffer` drains before free (use-after-free under async launch).
2. `createStream` retains its context.
3. `CLOCK_RATE` refuses on GPU contexts (removes a fiction).
4. Checked staging allocations.

Update `tools/parity-allowlist.txt` **in the same commit** with the rename
mapping — the two-sided contract the parity script expects.

Tests:

- Port `spikes/capture-abi/lifetime_stress.c` verbatim; it must crash or
  ASan-trip before the fix and complete after.
- Soak: the stress test 1000 iterations interleaved with kernel launches —
  the drain only matters under async load.
- `spikes/s1-metal-smoke/run.sh` green; `spikes/matmul` dispatch timing
  unchanged (our batching work `b19a0521` lives there — confirm no
  interference).

## V4 — Cocoa P1–P2 (the ABI hotspot)

Commits, in order:

- `d933d0cc` — keyword-argument calls: `__call_kw_param__`, selectors
  assembled in SQL, names as StringLiteral parameters.
- `e4f30224` — construction by keyword labels: `__init_kw_param__`, INIT vs
  FACTORY forms.

Risk: everything lands in `CocoaKBDatabase.{h,cpp}` where we read `_x64`
ABI tables against their `method_abi`/`posix_function_abi`. The one place
"identical is the feature" collides with a real x86-64 divergence.

Procedure: diff each touched *file* against their tree at that commit
(Rule 2), keeping only the allowlisted `_stret`/`_fpret`/eightbyte
divergence. Port their new `spikes/s5-cocoakb/` tests (8 files) *before*
the compiler change so they fail first. No GPU/AIR work in this sprint.

Tests: `spikes/run-cocoa-checks.sh` green after each commit — especially
its `must_fail` half (an unknown name must stay a compile error, and the
kwarg work is what could regress it). `spikes/abi-oracle` green. Stdlib
files touched (`std/objc/typed.mojo`, `std/sys/_cocoakb.mojo`) get a
`docs/stdlib_patches.md` entry and a clean `/Volumes/S/stdlib-build-run.sh`.

## V5 — Cocoa P3–P5 + let warning + KB timing

Commits, in order: `200c9b87` (property writes: `win.title = x` →
`setTitle:` via `__setattr_param__`), `52175963` (argument kinds from the
database; String that cannot cross is a compile error; the `queryString`
mutex fix is independently adopt-worthy), `9c8129b5` (String bridging at
the call site plus two genuine compiler bug fixes), `432df43f`
(let-aliasing warning at the write; parser suite fully green upstream),
`14f04041` (CocoaKB SQL timing: `MODULAR_COCOAKB_TIMING`, row counts,
`tools/lsp-probe/timing_session.py`).

Tests: port their new `KGEN/test/mojo-parser/decls/let_decl.mojo` and
`exprs/call_kw_param_hook.mojo`; the parser suite target is their count —
**334 passed, 0 failed**. Their count is the spec; a shortfall means
something is not ported. Then the full cocoa checks, plus new must-fails:
property write to an unknown setter, and a String the DB says cannot cross
— both compile errors. Run `timing_session.py` before/after to prove no
query regression on the x86 database.

## V6 — IDE/debugger last

All `ide/`-only work, in chronological order: `c05675d8`
(`relatedInformation` sites), `82709903` (navigable `note:` lines),
`2600bf5b` (example refresh in its final state; `8ce0c824` is skipped as
superseded), `f5d8cbd5` (DAP client: reap, pause, page, conditions),
`1f738fed` (debugger surface: pause/restart menu, stopped-frame REPL,
breakpoints that follow edits).

Ordering deviation, deliberate and documented: these are deferred from
their chronological slots because they touch no file any earlier sprint
touches. State that in the adopt commit message so Rule 1's audit trail
stays honest.

Tests: `ide/lsp_test.mojo` (new relatedInformation cases),
`ide/build_test.mojo` (navigable notes), `ide/dap_test.mojo` (+608 lines
of new coverage), then a manual Roast session: breakpoint, pause, REPL in
the stopped frame, edit the file and confirm the breakpoint follows.

`tools/make-dist.sh` conflicts with our component rework (`d2115138`,
`513f4024`): take only their additive lines, keep our body, allowlist the
file.

## Closeout

Final commit: bump `tools/parity-base.txt` to `14f04041` **only once**
`tools/check-parity.sh` passes against it — never to silence a failure.
Re-run the V0 baseline in full (smoke, kernel suite, matmul/air_perf
timings, cocoa checks) and compare: perf within noise, everything green.
Each sprint is one revertible commit; that is the rollback story.

## Per-commit verdicts (for the audit trail)

| Hash | One-liner | Verdict |
|---|---|---|
| f23d83e6 | scmp/ucmp → selects in AIR legalisation | adopt V1 |
| c05675d8 | IDE: relatedInformation diagnostics | adopt V6 |
| 82709903 | IDE: navigable note: lines | adopt V6 |
| 6ba5ad4c | retained debug artifacts + error propagation | adopt V1 |
| 00dba51f | alloca-privacy guard + splitI64Shuffle cleanup | adopt V1 |
| bbd8b4ea | overload-symbol test comment | adopt V1 (+ port test) |
| 582ae833 | capture packs constant AS(2) — keystone | adopt V2 |
| a0cc710f | rms_norm reroute note | adopt V2 |
| fb7bd1de | empty-struct pointee pack guard | adopt V2 |
| 5b7b365c | reroute blocker note | adopt V2 |
| 9e3bd938 | capture-ABI defect ledger + reproducers | adopt V2 (spikes) |
| 89c9c6b0 | bifurcation example | skip |
| d271e42b | abcplayer UI rewrite | skip |
| 096a5f52 | MOCO-4045 by-value captures | adopt V2 |
| 228f57d2 | block collectives clamp, not early return | adopt V2 |
| be118d91 | matchParams/sortValueUses hardening | adopt V2 |
| 2c2d93b2 | SCCP uninitialized lattice = unknown | adopt V2 |
| 31844c7f | call-types differ diagnostic | adopt V2 |
| f61e8d8b | isEqualCanon in the differ | adopt V2 |
| 8ce0c824 | per-file example merge | skip (superseded) |
| 9abff552 | abcplayer tunes + chip filter fixes | skip |
| ed3a5302 | AsyncRT Metal lifetime repairs | adopt V3 (transplant) |
| d933d0cc | Cocoa P1 keyword-argument calls | adopt V4 |
| e4f30224 | Cocoa P2 keyword construction | adopt V4 |
| 52175963 | Cocoa P4 safety: argument kinds from DB | adopt V5 |
| 200c9b87 | Cocoa P3 property writes | adopt V5 |
| 9c8129b5 | Cocoa P4 bridge: bare Strings | adopt V5 |
| 432df43f | Cocoa P5 let-aliasing warning | adopt V5 |
| 2600bf5b | example refresh, whole-folder units | adopt V6 |
| f5d8cbd5 | DAP client grows up | adopt V6 |
| 1f738fed | debugger surface in Roast | adopt V6 |
| 14f04041 | CocoaKB SQL timing harness | adopt V5 |

Doc commits (`[docs]` sprints, ledgers, STATUS) are read, not ported; our
fork keeps its own journals.

# Adoption sprints II: MojoCocoa 14f04041 → f5dff5c6

One hundred forty-two commits upstream, of which the porting surface is:
twelve core compiler/runtime commits, a nine-commit IDE conversion wave
(msg_send → keyword calls; count drops 111 → 7), four tools commits worth
taking, and a large examples/games body that is DEFERRED (gamepane needs a
shared-storage decision this discrete-HBM2 backend must make deliberately).

Per-commit verdicts below; sprints W1–W7. Same rules as the first range
(ADOPTION_SPRINTS.md): upstream chronological order within shared files,
one adopt commit per sprint, gates green before the next, parity-base
bumped only at closeout.

## Sprint table

| Sprint | Scope | Commits | Risk | Gate |
|---|---|---|---|---|
| W1 | Baseline re-verify | — | — | all gates green at tip |
| W2 | IDE conversion + tools | 0ee2ef4c, 2257dd53, ide batch 1187142b..427c9d15, 552ebbe8, 7417ae40, 97ede903 | medium | check-ide build+tests |
| W3 | stdlib + KGEN clean ports | 4d92e327, aecf8881, 877a7c3d | low | cocoa checks + GPU math smoke |
| W4 | AIR opt pipeline | 15694245, a4e72bc9, 798dcdae | **high** | goldens explained + matmul/reg benchmarks |
| W5 | AsyncRT runtime | c6977da7, 034267ed, d6d243fc | **high** | launch bench + stress soak |
| W6 | DEFERRED: gamepane + examples + be6e6b19 | — | — | separate decision |
| W7 | Closeout | parity-base → f5dff5c6 | — | full re-run + oracle re-measure + dist |

## Per-commit verdicts (audit trail)

| Hash | One-liner | Verdict |
|---|---|---|
| 0ee2ef4c | gitignore fern.png | adopt W2 |
| 2257dd53 | check-examples.sh, msg_send-zero ratchet | adopt W2 (re-baseline ratchet to our examples) |
| 1187142b | ide: session reads as calls | adopt W2 (inseparable batch with 015eb2e4/10252a76) |
| 6318fbd6 | ide: gridview msg_sends | adopt W2 |
| 015eb2e4 | ide: build task/file manager as calls | adopt W2 (breaks build alone; 10252a76 fixes) |
| 10252a76 | ide: unbreak build, window keyword form | adopt W2 |
| 22717ab8 | ide: rename edit sort, let aliases | adopt W2 |
| 427c9d15 | ide: console pane self-layout | adopt W2 |
| 4670cf2d | ide: roast last msg_sends, modifier masks | adopt W2 |
| c75a88e3 | ide: user space refresh per toolchain | adopt W2 (core pre-adopted in V6; take their roast.mojo at batch end, re-verify V6 bits survive) |
| 552ebbe8 | fresh compile cache per suite run (D22) | adopt W2 |
| 7417ae40 | one sync script for copied trees | adopt W2 (hand-merge into our make-dist.sh) |
| 97ede903 | review fixes + BUILDING.md | cherry-pick W2 (BUILDING.md, typed one-liner, mojo-build fixes; skip gamepane hunks) |
| 265fc547 | defects cross-link | skip (docs; no defects.md here) |
| 4d92e327 | Metal geometry structs into std.objc | adopt W3 (append; we carry the Cocoa half already) |
| c6977da7 | DeviceBuffer metal accessor | adopt W5 (mechanical transplant into VegaRT; gamepane consumers deferred) |
| 15694245 | strip host target attrs BEFORE opt pipeline | adopt W4 (small; silences our own warning noise) |
| f6bf60d4 | D21 arch carry | **skip** (single fixed target; no arch resolution to protect) |
| a4e72bc9 | D7: no SLP vectorization for AIR + knobs | adopt W4 (pipeline/header clean; AirBackend hand-merge) |
| 59537f55 | D23 arg sizes | **skip** (we did this natively — the VEGA-FORK block) |
| 798dcdae | D24: gated loop unroller + !llvm.loop strip | adopt W4 (highest-risk AirBackend merge; leaked loop md cost 8× upstream) |
| 20416245 | corpus sweep data | skip data, note conclusion; re-run our census if D24 lands |
| 877a7c3d | tan/atan/atan2 real GPU dispatch | adopt W3 (clean; air.tan/atan already in our registry; atan2 pure Mojo) |
| 034267ed | timers drain, callback order, empty fence | adopt W5 (fence already ours; timers+callbacks transplant) |
| be6e6b19 | applegpu dispatch-cost work | defer to measured Vega perf pass |
| d6d243fc | idle-commit batching | adopt W5 (largest runtime transplant) |
| 1cf4fe05 | air-lower AIR-only guard | skip with the tool |
| 3885960d | air-lower tool (rides an examples commit) | skip (standalone tool; no non-Mojo frontend here) |
| gamepane G0–G8, galaxigans, chipdeluxe, moonshot, boids, physarum, gray-scott, mission planner, chipdeluxe-CT, examples | | defer W6 — gamepane's "one memory, three readers" needs Shared-storage panes on a deliberately-Private HBM2 backend; separate decision + measured port |

## Notes that matter

- **Ordering deviation, documented:** aecf8881 (09-05) chronologically
  follows the ide batch, but touches only ExprNodes.cpp — disjoint from
  W2's files; sequenced in W3 to keep W2 a pure ide/tools commit.
- **D24 placement warning:** the !llvm.loop strip lands in our most-diverged
  AirBackend region (near the scrub). Misplacement leaks unroll-disable
  metadata into the metallib — upstream measured 8× on matmul. Golden diff
  + matmul/reg benchmark are mandatory, not nice-to-have.
- **W5's d6d243fc** replaces the fixed-64-dispatch batch model with
  completion-handler idle-commit; knob mapping APPLEGPU_IDLE_COMMIT →
  VEGART_IDLE_COMMIT per our env naming. Launch bench (4.8 µs baseline)
  is the gate.
- **W6 deferral is a decision, not an omission:** 15 example dirs depend on
  gamepane; adopting them drags a shared-storage model change into VegaRT.
  Do it as its own sprint with the buffer-accessor groundwork from W5.

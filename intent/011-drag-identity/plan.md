# Plan: A drag carries the same identity with or without a locus

Written 2026-12-24 from [spec](spec.md) · Status: approved 2026-12-31 with the spec's three answers; stage 1 built · Branch: `intent-011-drag-identity`

Two stages. Each is merged to `main` when complete, which deploys it.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/construction/construction.dart` | `anchorable` in the pass result; adoption only when anchorable; coasting reports 0 | 1 |
| `lib/domain/tools/drag_session.dart` | both sessions anchor on `anchorable` | 1 |
| `lib/domain/projective/tolerances.dart` | `coastingClosing` deleted | 1 |
| `test/domain/projective/tracing/recompute_along_path_test.dart` | `anchorable` and no adoption at a met end; in stage 2, the exclusion test reversed | 1, 2 |
| `test/domain/tools/drag_session_tracing_test.dart` | unchanged in stage 1; a locus added to its reduced figure in stage 2 | 2 |
| `lib/domain/construction/construction.dart` | the locus half of `excluded` removed, its comment replaced | 2 |
| `test/application/persistence/locus_fixture_regression_test.dart` | the hyperbola document's round trips with its locus; the `no-locus.rgl` sample; the "self-healing" test's comment brought up to date | 2 |
| `docs/DECISIONS.md` | §"A coasting slot does not hold the anchor" rewritten for the field; §"Locus on tracing" and the Phase 113/134 record amended; requirement 6 recorded | 1, 2 |
| `intent/README.md` | status | 1, 2 |

## Order of work

**Stage 1: the anchor and the adopted branches cannot disagree**

1. **Baseline**: analyze, VM suite, browser suite, and the two benchmarks. Counts recorded here.
2. **Failing tests**: a pass ending with its pair met reports `anchorable: false` and leaves `branchIndex` as it found it; a pass ending with a slot coasting reports `closing: 0` and `anchorable: true`.
3. **The field, the gated adoption, the two sessions**, and `coastingClosing` deleted, until step 2 and the `ba735af0` regression test pass. DECISIONS in the same commit.
4. **Gate**: analyze, both suites, the round-trip simulation from `harness/` (288 of 288). Merge, check the runs.

**Stage 2: a locus chain is traced**

5. **Failing tests**: the hyperbola document with its locus trades once per trip, per leg, per trip and as one gesture, and its settled locus is three strokes through J; the reversed exclusion test.
6. **The exclusion removed.** DECISIONS in the same commit.
7. **The stranding measurement**, from `harness/`: 200 sequences on `no-locus.rgl`, and the same run on every other locus fixture (`locus-miss.json`, `locus-miss-2.json`, `locus3.json`, `apatitos-topos.rgl`) with a driver drag and a free-point drag. A sample of it goes into the suite. Numbers recorded here.
8. **The benchmarks** again, against step 1.
9. **Gate, then a look** in Chrome on the reported document and on `no-locus.rgl`. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| A pinned test relies on adoption at a met end (stage 1, requirement 5) | Not yet measured; step 3's full run finds it. If the claim is one the spec reverses it is changed and recorded here. If it is a real dependence, requirement 5 falls back to restoring the indices in the two sessions, and the spec is amended |
| Stranding that the 200 sequences did not reach | Step 7 widens it to every locus fixture and to free-point drags, which the measurement so far did not cover. One stranded sequence stops stage 2: the exclusion stays, stage 1 has still shipped, and the intent records why |
| Tracing chain slots costs frames their budget | Measured so far on one document: 0.45 ms to 0.70 ms a frame, no bails. Step 8 measures the benchmarks. A frame that newly bails is a finding to report, not to tune away |
| A saved document's `branchIndex` reads differently | It does not: adoption writes the index that names the same root after a canonical relabel, which is what untraced points already rely on. The v1 fixtures load unchanged; step 4 and step 9 run them |
| The measurement was made with a temporary flag, not the final code | Steps 5 to 7 repeat every number on the real change |

## Progress and gotchas

**Before any code, 2026-12-31 at `1ac67ec5`.** The spec's measurements were made before intent 025 changed the traced pass, so they were repeated with the same temporary flag. They stand: `no-locus.rgl`, 200 sequences, 116 842 frames, 0 stuck, 0 bails and no gesture ending on the driver's root, with the exclusion on and off; the hyperbola document with its locus never trades with the exclusion on, and trades once per trip in all 72 gestures with it off, its locus three strokes through J each time. Without the locus, 288 of 288.

**Stage 1.**

1. Baseline: analyze clean, 5983 VM tests, 52 browser tests.
2. and 3. The field `anchorable`, the gated adoption, both sessions on it, `coastingClosing` deleted. Four tests in `recompute_along_path_test.dart`; the one for a met end fails when adoption is not gated. The regression test of `ba735af0` passes unchanged. The risk that a pinned test relies on adoption at a met end did not come true: no existing test changed.
4. Gate: analyze clean, 5987 VM tests, 52 browser tests, the round-trip simulation 288 of 288, and with pointer noise the parity of the crossings in 288 of 288.

Two small departures. An end where the pair met still reports `closing` 0, not its tiny ratio: 0 is what it reported before, and the ratio of two separations both near 1e-6 is not tiny. And `benchmark/detour_cost_probe.dart` spells out the result's type, so it changed too.

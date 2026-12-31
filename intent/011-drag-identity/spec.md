# Spec: A drag carries the same identity with or without a locus

Written 2026-12-24 from [intent](intent.md) · Status: approved with the plan 2026-12-31, built the same day; one line of the acceptance is not met, see the end of the [plan](plan.md)

## What was measured first

The intent assumed outcome 1 was the hard part, on the strength of Phase 134's result: 7 of 12 gesture sequences on `no-locus.rgl` stranded with the exclusion lifted. That was re-measured on 2026-12-24 at `12f09ead`, with the exclusion switched off by a temporary flag and then reverted. The scripts are kept in [`harness/`](harness/).

| Measurement, through the drag session | Exclusion on (today) | Exclusion off |
|---|---|---|
| `no-locus.rgl`, 200 randomized sequences of 7 gestures (116 842 frames): locus stuck on the driver's root | 0 | 0 |
| Same: gesture ends with G on the driver's root; bailed frames | 0 of 1400; 0 | 0 of 1400; 0 |
| Same, exclusion off and `ba735af0` undone | n/a | 0 stuck of 24 |
| `locus-hyperbola-chords.rgl` with its locus, 72 gestures: F and G trade once per trip | never | every trip |
| Same: the settled locus is three strokes on the hyperbola and passes through J | 72 of 72 | 72 of 72 |
| Same: frames ending exactly on the tangency point (as a snap gives), 4 patterns | n/a | trades every trip |
| The whole VM suite | 4610 pass | 1 fails: the test that pins the exclusion |
| Wall time, hyperbola document, 5952 frames | 2.7 s | 4.2 s |

So the stranding Phase 134 measured does not reproduce: the engine has moved since (named crossings in Phase 135, the work budget in 139, lagging passes in 189). It does not depend on today's anchor fix either. Nothing else pinned moves.

## Requirements

1. **Intersection points in a locus chain are traced during a drag**, by both sessions, like any other. The locus itself stays out of the walk and is swept once at the end of the pass, as now.
2. **With a locus present, a round trip through a tangency trades the pair once**, and a second trip trades it back. The traced point may land on another arm of its own locus; the locus is the same curve.
3. **The pass result says whether its end state can be anchored on, in a field of its own**: `anchorable`, false only when the tightest candidate pair closed to within `doubleRootEpsilon`. Both drag sessions advance their anchor on that field.
4. **`closing` is a ratio and nothing else.** A pass that ends with a slot coasting reports 0 again, the most cautious opening, and is anchorable. `coastingClosing` is deleted.
5. **A pass that is not anchorable adopts no branch.** The indices it leaves are the ones its path started with, so a held anchor and the stored indices always describe the same state.
6. **A point downstream of a complex pair is dropped, not followed**, outside a detour. This is recorded; no code changes for it.

Unchanged: how a locus is swept and drawn; the detour half-plane; drags across sheets in space; the static bail; the frame budget's rule; the save format; every golden.

## Design

**The result record gains `anchorable`** (`Construction.recomputeAlongPath`, `recomputeAlongParameterPath`, and the single-step early return, which is anchorable). The sessions replace `result.closing > 0` with `result.anchorable` and keep `closing.clamp(_minStartStep, 1.0)` for the opening step.

**Adoption moves behind the same test.** The write-back of `branchIndex` at the end of a pass runs only when the pass is anchorable. Seed memory is still written either way: it is what the next pass resumes a coasting slot from.

**The exclusion loses its locus half.** `excluded` keeps the off-sheet intersections of intent 004 and nothing else. The comment that gives the exclusion's three reasons is replaced by one line pointing at DECISIONS.

*Rejected: keeping the sentinel.* It works, and it makes a number mean two things; that is how this defect got in.

*Rejected: restoring the indices in the session when it holds the anchor.* Both sessions would need it, a third would forget it, and the engine is where the adoption is written.

*Rejected for requirement 6: following the point through the complex region.* With requirements 3 to 5 a coasting slot costs nothing, and the measurements above find nothing that needs it. Following it would make a traced frame and a static solve disagree about whether the point exists.

## Acceptance

- The table above becomes tests: the 200-sequence `no-locus.rgl` run (as a smaller pinned sample in the suite, and the full run recorded in the plan), and the hyperbola document's round trips with its locus, per leg, per trip and as one gesture.
- The regression test from `ba735af0` passes unchanged.
- `grep coastingClosing` finds nothing in `lib/` or `test/`.
- The test that pins the exclusion is rewritten to pin the opposite, and it is the only existing test whose claim changes.
- `benchmark/locus_docs_bench.dart` and `drag_budget_bench.dart` before and after, recorded in the plan. No frame over its budget that was under it.
- A look in Chrome on the reported document: E out and back, F and G trade, J changes arm, the locus does not move.

## Answered for this spec, to confirm or change with the plan

The intent's three questions were not answered before this was written, so these are Claude's answers:

- **Outcome 3 is its decision only** (requirement 6).
- **The traced point may change arm** (requirement 2).
- **One intent, two stages**: the result field first, the exclusion second, each merged when complete.

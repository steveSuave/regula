# Intent: A drag carries the same identity with or without a locus

Author: SLevantis, drafted with Claude · Status: taken forward to a spec and a plan on 2026-12-24 at the user's word; its three open questions are answered in the spec by Claude, to confirm or change when the plan is approved

## Problem

Dragging a point out through a tangency and back should trade the two intersection points once, and a second trip should trade them back (DECISIONS §"A round trip is honest"). Whether that happens today depends on what else is in the document. Reproduced on 2026-12-24 with `test/fixtures/locus-hyperbola-chords.rgl`: E slides on a line through a circle's centre, F and G are the circle's meets with the perpendicular at E, J is the meet of lines IF and GH, and a locus traces J as E moves.

| Document | E dragged out of the circle and back |
|---|---|
| As saved, with the locus | F and G never trade. Each frame is one static step with no detour |
| The locus deleted, before commit `ba735af0` | F and G traded on every trip in 12 of 288 simulated gestures. The outcome was the parity of the number of frames spent outside |
| The locus deleted, after `ba735af0` | F and G trade once per trip in 288 of 288 |

Three things are behind this, and they are one subject: what identity a drag carries from frame to frame, and when.

- **An intersection point in a locus chain is not traced during a drag** (`Construction`, the exclusion at the top of the traced pass; Phases 113 and 134). Adding a locus to a figure changes how its points behave. The exclusion is there because the last attempt to lift it left 7 of 12 randomized gesture sequences on `no-locus.rgl` with a point on the wrong root for good, against 0 of 12 with the exclusion.
- **A held anchor and adopted branches can disagree.** A pass adopts branch indices at its end. When the session then holds its path anchor, the next frame restarts from the anchor with indices that belong to a later state. `ba735af0` stopped the common trigger, by making a pass that ends with a slot coasting report `coastingClosing` (1e-12) instead of 0. That is a sentinel in a field that is otherwise a ratio, and the case where the roots really met still holds the anchor after adopting.
- **A point downstream of a complex pair loses its value.** Outside the circle J has no candidates, because an intersection of complex carriers is refused outside a detour. That is what made the slot coast.

## Proposed outcome

1. **A figure drags the same way with a locus as without one.** Intersection points in a locus chain are traced, and a round trip through a tangency trades them once.
2. **The anchor and the adopted branches cannot disagree.** The pass result says in a field of its own whether its end state can be anchored on, both drag sessions read that field, and `coastingClosing` is deleted. `closing` is a ratio again and nothing else.
3. **A decision, recorded in DECISIONS, on whether a point downstream of a complex pair is followed or dropped**, with the code matching it.

**Not in this intent**

- How a locus is swept or drawn. The sweep keeps its own seeding and its own walk.
- The detour half-plane. A round trip keeps trading; this intent does not reopen that choice.
- Drags in space across sheets, which stay as intent 004 left them.
- The prover.

## Affected users and systems

- Everyone who drags a figure that has a locus in it.
- `lib/domain/construction/construction.dart` (the traced pass and its result), `lib/domain/tools/drag_session.dart` (both sessions), `lib/domain/projective/tolerances.dart`, and possibly `intersection_point.dart` for outcome 3.
- DECISIONS §"Locus on tracing", §"A round trip is honest", §"A coasting slot does not hold the anchor".
- The save format does not change.

## Constraints

- **`no-locus.rgl` is the acceptance test for outcome 1**, not the hyperbola document: the randomized gesture sequences that stranded 7 of 12 must strand none, at the session level and through the command path.
- **A stranded point is worse than a point that does not trade.** If outcome 1 cannot be had without stranding, the exclusion stays and the intent says so.
- **No sentinel value is left in the pass result**, and the regression test added with `ba735af0` (`drag_session_tracing_test.dart`, "a slot that coasts does not hold the anchor") passes unchanged.
- **Pinned outcomes do not move** unless the spec names the fixture and says why: the tracing checksums, the 120c round-trip tests, the locus fixtures.
- **A drag frame stays inside its budget.** Tracing more slots costs trials; the Phase 139 step budget and the Phase 116 gate still hold.
- **The figure never lies.** When tracing cannot vouch for a frame it lags or bails to a static solve, as now.

## Open questions, to answer at acceptance

- **Is outcome 3 in, or only its decision?** Following J through the complex region removes the coasting altogether, but it changes what a static solve and a traced pass agree on. The alternative is to record that such a point is dropped and leave the code as it is.
- **With a locus present, should the traced point be allowed to change arm?** In the reported document a trade of F and G puts J on the mirrored arm of its own hyperbola. The locus is the same curve either way, so nothing drawn changes but J.
- **One intent or two?** Outcome 2 is small and safe on its own. Outcome 1 is the hard one and may end in "the exclusion stays".

## What the spec found (2026-12-24)

The constraint above expected outcome 1 to risk stranding. Re-measured with the exclusion switched off, nothing strands on `no-locus.rgl` in 200 gesture sequences and one existing test fails, the one that pins the exclusion. See the [spec](spec.md).

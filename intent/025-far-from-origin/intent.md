# Intent: a figure works the same wherever it is drawn, and a circle of radius 2 is not a dot

Author: SLevantis, drafted with Claude · Status: draft 2026-12-27 (express), **waiting for one decision, below**; no spec, no plan, no code

## Problem

Two reported figures sit about 840 units from the coordinate origin and are about 8 units across. Both misbehave there, and neither does when the same figure is moved to the origin.

| Figure | At (774, −324) | At (0, 0) |
|---|---|---|
| [right-angle-flicker](figures/right-angle-flicker.rgl): C′ taken once round its circle, 1440 positions | angle BAC loses its right-angle square at 19 | at none |
| [tangency-trade](figures/tangency-trade.rgl): C dragged until chord BC leaves the circle of radius 3, and back | D and E change sides after a fast drag and not after a slow one: 3 of 3 at up to 8 frames a leg, 0 of 3 at 33 and 60 | change sides once per trip, always |

DECISIONS §"A round trip is honest" says the second figure must trade once per trip at any speed.

**How a figure gets there without anyone meaning it.** The app opens at one pixel per unit with the origin in the canvas's top-left corner, so the middle of an empty sheet is about 840 units out and the axes are marked in steps of 50 or 100. The user needed circles of radius 2, 3 and 4. They came out as dots a few pixels wide, and had to be zoomed into where they stood.

There are three causes, found on 2026-12-27:

1. **`intersectLineConic` solves from two points on the line that nearly coincide** when the line passes near the origin. A meet can then land 1e-6 units off its curve. All conics are affected: the worst found was 2.5e-6 for a circle, 2.9e-6 an ellipse, 1.5e-6 a hyperbola, 4.8e-6 a parabola.
2. **Tracing during a drag measures how close two roots are as an angle seen from the origin.** `TracedBranch.setBalance` corrects this, and only locus sweeps call it.
3. **The stored coefficients have already lost the digits.** A circle keeps centre² − radius², and a line its offset from the origin. At an exact tangency the two roots come out 3.6e-6 apart even from an accurate solver, and tracing accepts a meeting only below `doubleRootEpsilon`, 1e-6. So the pass runs out of budget or bails, and the trade is lost.

## The decision

**A. Repair the line–conic solver only.** It fixes the first figure. Tried in a scratch copy for circles: the square is lost at 0 of 1440 positions, and one test that expects exactly −2.0 gets −2.0000000000000004. It does not fix the second figure, nor does adding cause 2's repair: with both, trips toward B never trade.

**B. Compute every figure in a frame near itself (recommended).** The kernel works in coordinates relative to a point near the figure, and adds that point back where coordinates leave the kernel. It addresses all three causes at once, for every conic and every other kernel operation. The evidence is the right-hand column above, which is today's code on a figure that is already near its origin. The frame itself has not been prototyped.

B is a larger change than an express intent usually holds. A could ship first, but B makes most of it unnecessary.

**The default view alone is not enough.** Both figures, about 8 units across, moved to different distances and run on today's code:

| Distance from the origin | Square lost, of 1440 positions | Trips that trade correctly, of 30 |
|---|---|---|
| 0, 5, 10 | 0 | 30 |
| 20 | 0 | 25 |
| 40 | 0 | 22 |
| 80 | 0 | 19 |
| 160 | 0 | 18 |
| 320 | 2 | 15 |
| 839 | 19 | 7 |

At 50 pixels per unit with the origin in the middle, a 1500-pixel window reaches 15 units each way. A new figure would start where both work, and one pan of the canvas would take it to where trips begin to fail. Existing documents and links stay where they are. So the view is worth changing for its own sake (outcomes 4 and 5), and B is still what repairs the defect.

## Proposed outcome

1. Lines meet circles, ellipses, hyperbolas and parabolas as accurately far from the origin as near it.
2. The first figure keeps its square all the way round.
3. With B: the second figure trades D and E once per trip, at any drag speed.
4. **An empty sheet opens with the origin in the middle and the axes marked in ones**, at about 50 pixels per unit. File > New and the view reset agree with it.
5. **A circle drawn with a typed radius can be seen as a circle.** On an empty sheet outcome 4 does this for a radius of 2. At any other zoom, a circle that would come out as a dot, or larger than the window, brings the view to it. Otherwise the view does not move.

**Not in this intent**

- Deciding a right angle by proof instead of by the 1e-9 tolerance.
- Whether a round trip should trade at all. That stays as DECISIONS has it.
- Figures that are themselves very large, or have parts very far apart. One frame cannot be near everything.

## Constraints

- **No tolerance is loosened** to make a figure pass.
- **A saved document or a link opens exactly as it does now**, with its own view. **Saved files, displayed coordinates and measured values do not change.** With B the frame is internal, and the format version does not move.
- **Branch order does not change** on real transverse meets (`test/v1_oracle/`).
- Both figures become regression tests, the second through `DragSession` and the command it commits.

## For the spec

- **Re-centring on the chord's midpoint is not the answer for A.** It was tried on all four conics. Circles and ellipses came out below 1e-10 and hyperbolas at 2e-8, but a parabola got worse (1e-2), because the midpoint runs off to infinity as the line nears the axis direction.
- For B: how the frame's origin is chosen, and when it may move. It must not move during a gesture.
- For outcome 4: find everything that assumes one pixel per unit, such as default sizes in world units, the tests' canvas, and the hyperbolic and space views.
- For outcome 5: the sizes that count as a dot and as too large, and whether a segment of typed length follows the same rule.
- Intent 011 changes the same traced pass. Whichever is built second is measured again.

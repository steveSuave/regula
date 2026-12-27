# Spec: a figure works the same wherever it is drawn, and a circle of radius 2 is not a dot

Written 2026-12-27 from [intent](intent.md) · Status: draft, waiting on the plan's approval

## What was measured first

The recommended approach was prototyped in a scratch copy, as a global shift ([`harness/prototype.patch`](harness/prototype.patch); a prototype, not the design). Both figures, about 8 units across:

| | Today, at 839 units | Prototype |
|---|---|---|
| Right-angle figure: positions that lose the square, of 1440 | 19 (error up to 8e-8) | 0 at every distance tried up to 5000 (up to 3e-15) |
| Tangency figure, shift only: trips that trade correctly, of 192 | 7 of 30 in a shorter run | 174 to 192, depending on where the shift lands |
| Tangency figure, shift and re-centred tracing measure | — | 192 of 192 for each of six shifts, up to 72 units off the figure's centre |
| VM suite with no shift (goldens excluded) | passes | 4 tests move, all in tracing: three pin how many trials a crossing costs, and it costs fewer; one reads a bound in the old measure (0.309 against 0.3) |

So the shift and the measure are both needed, and together they are enough. The line–conic solver does not have to change for either figure.

## Requirements

**The view**

1. **An empty sheet opens at 50 pixels per unit with the origin in the middle of the canvas**, so the axes are marked in ones. Launch, File > New, and the view reset agree, in the plane and in the space view. A hyperbolic or elliptic document keeps its own framing.
2. **A saved document or a link opens as it does now**, and one with no stored view still opens at one pixel per unit from the corner.
3. **A circle or segment made with a typed size is visible when it is made.** If a circle's radius, or a segment's length, would be under 12 pixels, or the object would not fit the canvas, the view centres on it at a scale where it takes half the canvas's shorter side. Otherwise the view does not move. This covers both typed-radius circles and the typed-length segment. Undo removes the object and leaves the view.

**Dragging**

4. **A traced drag measures how close two roots are in the figure's own frame**: centred on its points, scaled by their extent, fixed for the length of a pass. Every comparison in the pass uses it: seeding, matching, acceptance, the collision measurement and the collision checks.

**The kernel**

5. **Homogeneous values are written relative to an origin near the figure.** `projPoint`, `projLine` and `conic` are relative; `position`, `line`, `circle`, commands, the file, the axes and every displayed number stay in world coordinates.
6. **The origin is zero, and every value is bitwise what it is today, while the figure is near the world origin**, and always in a hyperbolic or elliptic document.
7. **The origin moves only between gestures**, on loading and after a command. Moving it changes no branch, no stored parameter and no saved number.
8. **A saved number that was not edited is written back exactly.** A free point stores its world coordinates and derives its kernel value, because subtracting and adding back is not exact.

No tolerance changes. The format version does not move.

## Design

**Where the shift is applied.** At the conversions that already separate the kernel from its views: `ProjPoint.lift` and `toVec2`, `ProjLine.lift` and `toLineEq`, `ConicMatrix.lift` and `toCircleEq`, a free point's coordinates, the drag path, the chart evaluators in `Construction` and `Locus`, and a glued point, which is evaluated beside its host rather than in world coordinates. The kernel's own internal conversions stay relative.

**How an object knows its origin.** It is carried, not global: the construction gives it to the free points, and a derived object takes it from its parents. Values with different origins must never meet, so building an object from parents that disagree is an assertion failure. Tools make free points at nine sites; they go through one function that sets the origin.

**Which origin.** The middle of the box round the free points, rounded to whole units; zero while that is within a few figure-widths of the world origin. The exact distance is set by measurement in the plan. It moves again only when the figure has left its neighbourhood, so small edits do not move it.

**Space.** Only the base plane's coordinates are shifted. Another plane's are already its own, and space values stay in world coordinates, so the shift is undone where the base plane lifts.

*Rejected: shifting the whole document when it is loaded.* Undo holds positions, a point glued to a line stores its distance from the foot of the world origin, and the hyperbolic plane is centred there. A locus through such a point would become a different curve.

*Rejected: higher-precision arithmetic.* It would slow every drag frame, and leave the tracing measure wrong.

*Rejected: repairing the line–conic solver as part of this.* Neither figure needs it. See the limits.

## Areas of concern

- **Things that may depend on the origin without saying so**: the order of non-real meets of two conics, and the pencil angle of a parabola. Both must answer as they would at zero shift, because files store them.
- **Tools preview objects before adding them**, which is where origins could be mixed.
- **Presentation code that reads kernel values directly**: painter, hit tester, ink, screen figure, labels.
- **Tests that build kernel values by hand** are right to assume zero, and stay as they are.
- **Intent 011 changes the same traced pass.** Whichever is built second is measured again.

## Limits that remain

- **A figure whose parts are very far apart** has no origin near all of them, and a small circle far from the rest can still meet a line with today's error. The plan measures this and records it. If it shows in an ordinary figure, the solver repair becomes its own change.
- **A right angle is still judged within 1e-9**, not proved.

## Acceptance

- Both reported figures, at distances 0 to 5000: no position loses the square, and every trip trades D and E exactly once, for the drag speeds in `harness/`, through `DragSession` and its command.
- Every fixture, moved by (774, −324) and compared with itself unmoved: the same objects defined, the same branches, positions equal but for the move. Hyperbolic and elliptic fixtures are excluded.
- Every fixture saved again without edits has the same numbers, bit for bit.
- Goldens do not move.
- On an empty sheet, a typed radius of 2 and one of 200 are both visible, on a desktop window and a phone layout.
- The drag benchmarks before and after: no frame over its budget that was under it.

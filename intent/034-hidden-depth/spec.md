# Spec: what is inside a round solid keeps its depth, and a point behind a solid is drawn behind it

Written 2027-01-02 from [intent](intent.md), accepted the same day with its five questions answered as proposed · Status: drafted, with the [plan](plan.md); **the plan waits for approval**

## Requirements

**What a round solid hides**

1. A sphere, a cone, a cylinder and a part of one (a cap, a frustum, a wedge) do not hide a point of ink that is inside them by more than the hidden-ink margin.
2. They hide, as today, a point behind them and a point on their surface that has the solid in front of it: the far half of a circle of a sphere, the far part of a great-circle arc, the far half of a cone's base rim seen from above.
3. They hide nothing in front of them and nothing on the near surface, as today.
4. A stroke that passes through a round solid is dashed behind it and whole from where it enters through the far surface.
5. A polyhedron hides as today, also what is inside it. A solid inside a round solid is still hidden by its own faces, so a cube in its sphere is drawn as the cube alone is.
6. A round solid's own outline is still not asked of that solid.
7. Ink on a surface does not change between whole and dashed by rounding: the change at the far surface is taken the margin inside, as the change at the near surface is today.

**A point behind a solid**

8. A point that the hiders hide is painted faint, its halo, dot and name, by `farSideAlpha`.
9. A point glued to a sphere, a cone or a cylinder is asked about its own surface by `isOnFarSideOfItsSurface` as today, and about every other hider as any point is. Its host's hider is left out.
10. The canvas's `hitBehindSolid` and the painter's faintness are one function. A tapped point is ringed as hidden exactly when it is painted faint.
11. With the camera straight down, or no visible solid, no point is faint by requirement 8. A glued point on the far side of its surface is faint in plan as it is today.
12. A point that is hidden by Hide and shown through "show hidden" multiplies the two factors, as a glued point does today.

**What does not change**

13. Nothing in `lib/domain/`. No kind, no attribute, no file version.
14. A figure with no round solid paints the same pixels, apart from points behind a polyhedron (requirement 8).

## Design

### One more condition on a round hider

A round hider answers today with one number: the length of the view ray, from the point towards the viewer, that runs inside the solid (`inFrontOf`). With the ray's stretch inside the solid running from depth `far` to depth `near`, that is `near − max(depth, far)`, and the point is hidden when it exceeds the margin.

The new answer keeps that test and adds one: **the point is not inside by more than the margin**, `depth − far ≤ margin`.

| Where the point is | `near − max(depth, far)` | `depth − far` | Today | After |
|---|---|---|---|---|
| In front, or on the near surface | 0 | the chord, or more | seen | seen |
| Inside | part of the chord | more than the margin | hidden | **seen** |
| On the far surface | the chord | 0, to rounding | hidden | hidden |
| Behind | the chord | negative | hidden | hidden |
| On the outline | 0, to rounding | 0, to rounding | seen | seen |

The first test still decides the outline, where the chord goes to nothing, so requirement 7 holds there as it did. The second decides the far surface, with the same margin on the other side of it.

It is one rule for `SphereHider` and `RoundHider`, and a part of a round solid is a `RoundHider`, so it follows with no code of its own. `FaceHider` is not touched.

### Where the answer can change along a stroke

`cutsAlong` names the places; `hiddenBehind` decides each stretch between two at its middle, so a place too many costs nothing and a place too few is a wrong stroke.

- **`SphereHider`** names the outline crossings and the crossings of the sphere taken the margin deeper. It gains the crossings of the sphere taken the margin *nearer*: the same quadratic with `z0` measured from `depth + margin`.
- **`RoundHider`** names the crossings of the picture's polygon and the stretch of the stroke, shifted by the margin, that `RoundShape.span` holds. It gains the same stretch for the stroke shifted the other way.

A curve decided at its own points (`hiddenAlongCurve`) asks `hides` only, and needs nothing.

### Flat ends

Ink in the base of a cone or a cylinder seen from above is on the far surface, so it stays hidden whole, as today. That is requirement 2, and it has a consequence the look must judge: a prism in a cylinder shows its top face and its near side edges whole, and its bottom face dashed all round, where the prism alone shows the front of its bottom face. See the areas of concern.

### A point behind a solid (`isPointBehindSolid`)

A function in `hiders.dart`, of a point, the `Hiders` and the viewport:

- false when the point has no place in space;
- true when `isOnFarSideOfItsSurface` says so;
- otherwise whether any hider hides the point at its screen place and depth, leaving out the hider of the solid the point is glued to (`Hiders.own`, by the host's id).

The painter's `dim` reads it in place of `isOnFarSideOfItsSurface`. The canvas's `_isBehindSolid` becomes a call to it. The painter already holds the frame's `Hiders`; the canvas builds them per tap, as today.

The cost in the painter is one `hides` per point and hider whose box holds the point. A box test comes first.

### What follows without code

- **A sphere's centre** is inside it, so it is not hidden: not faint, and not ringed when tapped. Intent 018's sentence "a sphere's own centre does" stops being true and DECISIONS says so.
- **The foot of a pyramid's height** is behind a face: faint, and ringed when tapped, as it is ringed today.
- **A cube's far corners in its sphere** are on the sphere's far surface and behind the cube's own faces: faint either way.
- **The end of a generator on the far part of a side** is on the far surface: faint. Intent 030's leftover.
- **A free point in the base plane behind a cylinder**: faint. Intent 022's and 030's leftover.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| One question, asked of the occluder | The change is inside `hides` and `cutsAlong`. The painter's ink, the painter's points and the tapped point all call them |
| The figure never lies | The far surface has the margin the near surface has; the table above is the proof by cases, and a test walks a point through the five rows |
| No file changes | None |
| Presentation only | `hidden_line.dart`, `round_outline.dart`, `hiders.dart`, `geometry_painter.dart`, `geometry_canvas.dart` |
| The browser gate | The answers are numbers and are tested in the VM. Goldens are regenerated on macOS and their diffs read |

## Decisions taken at acceptance (2027-01-02)

1. All round solids, and parts of them, not the sphere alone.
2. A line through a sphere is whole while inside it.
3. A sphere's centre stops being ringed as hidden.
4. A point inside a polyhedron is faint.
5. Two stages: requirements 1 to 7, then 8 to 12.

## Areas of concern

- **Ink in a flat end seen from inside stays dashed.** A pyramid in a cone has its base dashed all round, and a prism in a cylinder its bottom face. It is what "on the surface, as today" says, and it may read as half a repair. The alternative is that a flat end does not hide what lies in it, which needs the hider to know which of its surfaces the ray left by. Stage A ends with a look at both figures, and the plan stops there for a decision before it merges. Decided 2027-01-02: it stays dashed.
- **A cone's height and a cylinder's axis become whole lines.** Accepted with the intent. Every golden with one moves.
- **Which goldens move is not known until they are regenerated.** Candidates by name: `round_solids_above_light`, `round_solids_below_light`, `round_sections_light`, `round_part_light`, `sphere_kinds_light`, `more_spheres_light`, `hidden_curves_light`, `point_on_sphere_light`, `point_on_side_light`, `great_circle_arc_light`, `spherical_triangle_light`; and in stage B any with a point behind a polyhedron, `solid_kinds_light`, `space_measures_light`, `space_quantities_light`, `section_corners_light` among them. Each diff is read, and a change that is not a stroke inside a round solid or a point behind a solid is a defect.
- **Tests that state today's rule** are rewritten, not deleted: `hidden_behind_test.dart`'s group "a sphere hides what is behind it, and what is inside it" and its segment through the centre, and `round_outline_test.dart`'s random strokes through a cone and a cylinder, which compare the intervals with a per-point answer.
- **A point on the outline of another solid** changes between faint and not as the camera turns. It changes once, at the frame the edge through it changes, and the margin is the edges' own.
- **Every point asks every hider each frame.** A figure of a hundred points and a hundred faces is ten thousand box tests. Measured in stage B before it merges.

## Not in this spec

As in the intent: a polyhedron that does not hide its inside, a style that makes a solid hide nothing, two strengths of hidden ink, the names and values of strokes behind a solid, and the hit test at phone size.

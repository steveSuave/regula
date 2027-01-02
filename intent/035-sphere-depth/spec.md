# Spec: a sphere looks like a sphere

Written 2027-01-02 from [intent](intent.md), accepted the same day with its six questions answered as proposed · Status: built with four departures, which the [plan](plan.md) lists: the gap of requirement 6 is four pixels, a circle drawn on the equator replaces it (requirement 9), the function is `roundEquator` with `equatorInkOf`, and a part's stretch needed no field on its picture

## Requirements

**The equator**

1. A sphere in the space view is drawn with its equator: the great circle in the plane through its centre parallel to the base plane.
2. The near half is a whole line and the far half is dashed at the hidden ink's opacity. Which is which is the hiders' answer at the equator's own points, the sphere's own hider included.
3. Anything else in front of the equator hides it as it hides any stroke: a cube in front of the sphere dashes the equator where it covers it.
4. The equator is stroked in the sphere's colour at half the sphere's stroke width. A sphere with dashes of its own gives them to the seen half, as it gives them to its outline.
5. It is hidden with its sphere, and shown faint with it under "show hidden".
6. It is not drawn where it would lie on the outline: when the gap between the two on screen is under one pixel at its widest. Looking straight down is the case.
7. It is not drawn for a sphere too large on screen to be walked whole (past `largeRadiusThreshold`), which is drawn as an arc of its outline today.
8. A part of a sphere (a cap) draws the stretch of the equator on its kept side, by the same rules, and none when the equator does not reach it.
9. A sphere that carries a great circle as an object still gets its equator. An object that is the equator itself is stroked over it.

**What the equator is not**

10. It is not an object. It has no name and no label, takes no tap, is glued to by nothing, is met by nothing, and is not in the file.
11. It is not part of the selection halo or the highlight, which go round the outline as today.
12. It does not hide anything and is not asked by the hit test.

**What does not change**

13. Nothing in `lib/domain/` or `lib/application/`. No kind, no attribute, no file version.
14. The planar view, and a space view with no sphere, paint the same pixels.
15. A cone and a cylinder are drawn as today.

## Design

### The equator as ink (`sphereEquator`)

A function in `round_outline.dart`, beside `sphereOutline`: of a viewport and a `SphereShape`, the equator as one closed `InkCurve`, or null by requirements 6 and 7.

- Its point at parameter `u` is `centre + (p·cos 2πu + q·sin 2πu)·radius`, with `p` and `q` two unit vectors of the base plane. It is known exactly at every parameter, so it is not a curve of chords: a chord between two points of a sphere sags inside it, and since intent 034 what is inside is seen. `hiddenAlongCurve` decides such a curve at its own points, as it does a circle drawn on a sphere.
- Its steps are the outline's (`inkCurveStepPx` along its length on screen).
- The gap of requirement 6 is `radius·(1 − |n·v|)` in pixels, with `n` the base plane's normal and `v` the unit view direction: the equator's minor half-axis is `radius·|n·v|`.

### The painter strokes it

In `_drawObject`'s branch for a round solid, after the outline, and only when `pointRadiusExtra == 0` (so not in the halo or the highlight pass):

- the hiders are all whose box meets the equator's, **the sphere's own included**. `_drawCurveSplit` leaves the own hider out, rightly, for the outline; the equator is on the surface, not on the outline, and its far half is hidden by its own sphere and nothing else.
- the hidden stretches are `hiddenAlongCurve`'s, with slivers absorbed as for every curve;
- the seen stretches are stroked in the sphere's paint at half its width, the hidden ones at `hiddenInkAlpha` with the hidden dash.

The stroking of stretches is what `_drawCurveSplit` does in its second half. That half is lifted into a helper both call, so there is one piece of code that turns intervals into strokes.

The sphere's paint already carries the hidden-object factor, so requirement 5 follows.

### A cap

`roundPartPicture` gains one field, `equator`: for a part of a sphere, the kept stretch of the equator as a `RoundPartStroke` given by parameter, found by the `CutRoundShape.keptTurn` the outline uses. It is not among `curves`, so it is not in the region's hull, the halo or the hit test. The painter strokes it as it strokes a whole sphere's.

A cap that keeps the equator whole draws it whole; one that keeps an arc draws the arc, which ends on the cut circle.

### Where it sits in the order of painting

With the sphere's own stroke: after the tints, at the sphere's place in the object order. A circle drawn on the sphere later is stroked over it.

### What follows without code

- **Several spheres** have parallel equators, since each is parallel to the base plane.
- **A sphere inside a cube** has its equator dashed behind the cube's front faces, by requirement 3.
- **A cube in its sphere** is not touched by the equator: the equator hides nothing.
- **A point glued to the sphere** is faint on the far side as today; when it is on the equator it is faint exactly where the equator is dashed, since both ask the same surface.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| The figure never lies | The equator is the great circle's true picture at every parameter, and its dashes are `hiddenAlongCurve`'s answer from the frame's hiders. No half is assumed to be the far one |
| No file changes | None. No switch in this intent |
| Presentation only | `round_outline.dart`, `geometry_painter.dart` |
| The planar view is untouched | The branch is the space view's; requirement 6 covers a space view looking straight down |
| The browser gate | The intervals are numbers and are tested in the VM. One browser case samples the near and the far half, as the existing one does for a drawn equator. Goldens are regenerated on macOS and their diffs read |

## Decisions taken at acceptance (2027-01-02)

1. The equator alone. No shaded tint.
2. Parallel to the base plane, for every sphere.
3. A sphere with a great circle drawn on it still gets its equator.
4. No switch to turn it off.
5. The outline's colour at about half its width, the far half as hidden ink; settled by looking in both themes.
6. One stage.

## Areas of concern

- **Half the width may be too faint or too strong.** Requirement 4 is the starting value. The look in both themes settles it before the merge, and the number changes in one constant.
- **The two places the equator touches the outline.** There the chord through the sphere goes to nothing and the margin decides. A drawn equator passes through them today without flicker (`hidden_curves_test.dart`); the sphere's own equator takes the same path and gets a test of its own while the camera turns.
- **Near the pole view** the equator is a thin ring just inside the outline before requirement 6 removes it. Whether one pixel is the right gap is for the look.
- **A figure full of construction.** A sphere with a cube in it, its diagonals and a drawn circle gains one more curve. Decision 4 says no switch; if the look says otherwise, that is a new intent with an attribute.
- **Which goldens move.** Every one with a sphere in a tilted view: `sphere_kinds_light`, `more_spheres_light`, `hidden_curves_light`, `point_on_sphere_light`, `spherical_triangle_light`, `round_solids_above_light`, `round_solids_below_light`, `round_sections_light`, `round_part_light`, and any of the `space_*` with a sphere. Each diff is read: a change that is not an equator is a defect.
- **`hidden_curves_light` draws an equator as an object.** The two coincide, and the object's stroke must cover the thinner one with no fringe. Read enlarged.
- **Cost.** One more curve per sphere per frame, asked of the hiders at its steps. A sphere of 300 px radius is about 600 steps. Measured with a figure of twenty spheres.

## Not in this spec

As in the intent: a shaded tint, meridians and parallels, the equator or a small circle as an object, a switch, and the other leftovers of intent 034.

# Spec: a point that slides on a cone or a cylinder

Written 2027-01-01 from [intent](intent.md) · Status: approved 2027-01-01 with the [plan](plan.md), its five decisions as recommended

The intent was accepted on 2027-01-01 with its five questions answered as proposed: an angle round the axis and a share of the height are stored; the point can be dragged to a cone's apex and away, and keeps its angle there; it stops at the ends; the angle is the base circle's; and it does not pass through the apex.

"The side" below is the curved surface of a cone or a cylinder, without its flat ends.

## Requirements

**Placing** (stage A)

1. **With the Point tool, a tap on the side of a cone or a cylinder puts a point on it**, under the finger, on the part that faces the viewer. Right or oblique.
2. **What is nearer the finger than the surface still wins**, in the order the Point tool has today: an existing point is taken, then a circle or a line within reach takes the point as its own.
3. **A tap on a flat end is not a tap on the side.** It does what it does today.
4. **The side takes the tap only where it is in front of the active plane's ground**, as a sphere does.

**Moving** (stage A)

5. **A drag moves the point over the side**, under the finger while the finger is over the part of the side the point is on.
6. **The point stays on the part it was grabbed on**, facing the viewer or facing away. Turning the view brings any place to the front.
7. **It stops at the ends.** A finger carried past the base or the far rim leaves the point on the rim, on the same line of the side. A finger carried off sideways leaves it on the outline.
8. **A cone's apex can be reached and left.** The point arrives along one line of the side and leaves along whichever line the finger is over. While it is at the apex its stored angle is the one it arrived with.
9. **One drag is one command.** Undo and redo restore both stored numbers to the bit. A cancelled drag leaves the document as it was.

**Being a point** (stage A)

10. **The point follows its solid.** Moved, turned, made taller, wider or oblique, the solid carries the point at the same angle and the same share of the way up. A solid that stops existing takes the point with it and gives it back where it was.
11. **Every tool takes it as a point**, and the transforms of space image it.
12. **A point on the part of the side that faces away is drawn faint**, dot and name.
13. **The coincidence probe moves it** when it asks whether two points are always the same.

**Placed by other tools, and the generator** (stage B)

14. **A tool of space that makes a point where it is tapped makes it on the side** when the side is tapped: Segment, Line, Ray, Midpoint, Distance, the planes, the spheres, and the tools intent 032 gathered under `resolveSpacePoint`.
15. **The point is on its solid by construction**, and a new tool, **Generator**, draws the line of the side through it: the segment from the base rim to the apex of a cone, or to the far rim of a cylinder. A tap on bare side with the tool makes the point and the segment in one command.

**Standing**

16. **The invariant is changed in writing**, in CLAUDE.md and DECISIONS, in the commit that makes it true.
17. **Phone first, 2D untouched**: goldens and the saved bytes of existing documents are identical. The format version stays 4, and an older build refuses a file with the new type, as it refuses every unknown type.

## Design

### What is stored (`SideParameter`)

Two real numbers.

| Number | Meaning | Range a gesture writes |
|---|---|---|
| `angle` | Round the axis, from the base sheet's first axis towards its second, about the base circle's centre | `(−π, π]` |
| `along` | The share of the way from the base to the far end | `[0, 1]` |

The point is

`centre + along · rise + (u cos angle + v sin angle) · radius · k`

with `k = 1` on a cylinder and `k = 1 − along` on a cone. `centre`, `u`, `v`, `radius` and `rise` are the solid's `DiscSolidShape`. On an oblique solid this is still a point of the straight line from the rim at `angle` to the apex, or to the far rim at the same angle.

**The angle is the base circle's.** `u` and `v` are the axes of the sheet the base circle is drawn in, so a point glued to the base circle at the same angle is the foot of this point's line of the side. The plan's first step checks that against `PointOnObject` on a circle, and a test holds it.

**A file may hold any finite pair.** An `angle` outside `(−π, π]` names the point its remainder names. An `along` outside `[0, 1]` is read as the nearer end, since the solid is what is drawn. Both are kept as written; only a gesture normalises. A number that is not finite is a format error.

The point is defined whenever the solid's shape is, a flat solid included: the formula needs no division.

*Rejected: the distance from the base instead of the share.* A point would leave a solid that is made shorter. *Rejected: a direction from the axis in world axes, as on a sphere.* The solid has axes of its own, the base sheet's, and a point that shares them shares a line of the side with the base circle's points.

### The kind (`PointOnSide`)

A `GeoPoint` of space with no sheet, on the pattern of `PointOnSphere`: `spacePosition` and `spacePoint`, no `projPoint`, one parent, the `Cone` or the `Cylinder`. The constructor refuses any other solid, a cut part among them. Its recompute is a pure function of the shape and the stored pair.

It is a second kind beside `PointOnSphere` and not a widening of it: the stored value is another type, and the apex and the ends are rules a sphere does not have.

`Construction.setPointOnSide(id, parameter)` is the one mutation, and `SetPointOnSideCommand(from, to)` the one command. `MutableRoots` collects these points as roots and displaces the pair by the probe's scale, `along` kept inside its range.

### Reading the pointer (`DiscSolidShape.sideUnder`)

A kernel function with no Flutter in it. The view is orthographic, so the pointer is a line along the view direction. The function is given that line and which part the gesture began on, facing the viewer or facing away, and answers with a pair.

1. The line is met with the whole quadric the side is part of: the unbounded cylinder, or the cone on both sides of its apex. Only meets on the drawn side of the apex count.
2. **Two meets**: the one on the gesture's part, nearer or farther. **One meet** (the view looks into the cone): that one.
3. **No meet**: the point is put on the outline, on the nearer of the two lines of the side that bound the picture, at the place along it nearest the pointer.
4. `along` is then brought into `[0, 1]`. So a finger past a rim leaves the point on the rim at the same angle, and a finger beyond the apex leaves it at the apex.
5. Where the answer is the apex, the session keeps the angle it had.

The rules agree where they meet: on the outline the two meets become one, and at a rim the clamp starts from the place it holds. So the point does not jump as the finger crosses the outline or an end.

**Placing uses the same function** and adds one test: the tap is on the side when the meet that faces the viewer has `along` inside `[0, 1]` before any clamp. A tap that enters the solid through a flat end fails it, and is not the side's.

### Placing

`PlaneScope` hands the Point tool a cone or a cylinder among its hits, as it hands it a sphere. The ladder's rung for spheres becomes a rung for surfaces: after a curve within reach and before the free point, the first sphere, cone or cylinder under the tap whose surface there is nearer the viewer than the active plane's ground takes the point. `pointOnSphereUnder` becomes `pointOnSurfaceUnder`, and the flag `onSpheres` becomes `onSurfaces`.

What this takes away: with the Point tool, a tap through the side of a cone or a cylinder no longer reaches the plane behind it. A tap through a flat end still does.

### Moving (`SideSlideSession`)

The sibling of `SphereSlideSession`. The canvas calls `sideUnder` with the pointer and hands the session a pair; the session previews by `setPointOnSide` and ends with one command or none. The offset between finger and point at the grab is kept for the whole drag.

A pointer down on a `PointOnSide` reaches this session before the general drag, which would move the solid's own points.

### The far part

A point is on the far part when the outward normal of the side at it points away from the viewer. The normal is the same all along a line of the side, so the test is on the stored angle and the shape, with no depth margin. At the apex it is asked of the stored angle. Such a point is painted at `farSideAlpha`, as on a sphere, and is hit and dragged like any other. `isOnFarSideOfItsSphere` becomes one test for both kinds.

A cone seen from below its base has its whole side facing away, so every point on it is faint.

### The generator (stage B)

`onSide(point, solid)` in `space_incidence.dart`: true of a `PointOnSide` of that solid. Parent ties only, as `onSphere` is.

The Generator tool takes a point that `onSide` knows, or makes one on a tapped side. It adds:

- `SideLineEnd(point, far)`: a point of space at the point's angle, on the base rim, or with `far` on a cylinder's far rim. It reads the angle from the glued point and so moves round with it.
- a `Segment` from the base end to the cone's apex, or to the far end on a cylinder.

A `Segment` is reused so the generator is drawn, dashed, measured, glued to and imaged as every segment of space is. At the apex the generator is the one at the stored angle, which is why the angle is kept there.

The tool is in the Space menu with a two-key shortcut the plan picks from what is free.

### The file

Type `PointOnSide`, one parent, parameters `angle` and `along`. Type `SideLineEnd`, one parent, parameter `far`. Both are named among the kinds that need no sheet. The encoder stamps the version it stamps today.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first | One tap places, one finger drags; the Generator tool is one tap |
| The picture is the truth | `sideUnder`: under the finger on the side, on the outline or a rim off it; faint on the far part |
| One undoable command per drag, to the bit | `SetPointOnSideCommand` holds both ends as stored; the preview is rolled back before it is applied |
| 2D costs nothing | New kinds, and a rung asked only when a cone or a cylinder was tapped; goldens identical |
| Existing files open unchanged; an older build refuses the new kind | New type names, version 4 |
| The sphere's rules hold where they apply | The grabbed part is kept; `farSideAlpha`; the depth rule of `pointOnSphereUnder`, now shared |
| `lib/domain/` free of Flutter | The value type, the kinds, the session and `sideUnder` are pure Dart |

## Decisions taken at approval (2027-01-01)

1. **`along` outside `[0, 1]` in a file is read as the nearer end and kept as written.** Recommended. The other reading, a format error, refuses a file a hand edit made slightly wrong.
2. **A tap through a flat end still reaches the plane behind it; a tap on the side no longer does.** Recommended: it follows from "a point on a flat end is a free point of that plane already".
3. **One rung for spheres, cones and cylinders**, with `pointOnSphereUnder` and `onSpheres` renamed. Recommended. The cost: intents 022 and 032's tests are edited for the names, not for what they assert.
4. **The generator is a tool of its own, and a `Segment` between new end points.** Recommended. It is the only part of outcome 4 a user can see. The cost: a tool, a menu item, a shortcut and one more kind. Without it, stage B is requirement 14 and the predicate alone.
5. **The invariant's new words**, in CLAUDE.md: "a glued point's parameter (`PointOnObject`, a real number on a curve; `PointOnSphere`, a complex number on a sphere; `PointOnSide`, an angle and a share of the height on a cone or a cylinder)". Three stored numbers stay three.

## Areas of concern

- **`sideUnder` on a cone is the hard part.** The view may look into the cone, along a line of its side, or from below the base. Each changes how many meets there are and which part faces the viewer. The plan tests continuity across every such boundary before anything is built on it.
- **Near the apex a pixel is a large turn of the angle.** The point stays under the finger; its angle moves fast, as a point near a sphere's outline moves fast in depth.
- **A flat solid** has no side to tap and a point on it that is still defined. It is drawn where the formula puts it and cannot be dragged until the solid has height again.
- **Switches over the kinds of point** that compile and go wrong in silence: the codec's kinds with no sheet, the probe, the kind labels, the canvas's pointer-down. The plan begins by listing them, from intent 022's list.
- **A cylinder's far rim is a circle of its own sheet.** A tap near it with that sheet active glues to the circle first, by requirement 2. With another plane active the tap is the side's.

## Not in this spec

What the intent leaves out: a point on a flat end, a point on a cut part, geodesics and the unrolled surface, a locus driven by the point. Also: the image of such a point being known to lie on the image of its solid (what intent 033 did for spheres), a tangent plane along a line of the side, typing the angle or the share, and a generator asked for at a point that is on the side by any tie other than being glued to it.

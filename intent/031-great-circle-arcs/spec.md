# Spec: arcs of great circles, and triangles on a sphere

Written 2027-01-02 from [intent](intent.md) · Status: approved 2027-01-02 with the [plan](plan.md), its seven decisions as recommended

The intent was accepted on 2027-01-02 with its five questions answered as proposed: the arc stays on the side it was on until the finger is lifted, and the longer one can be asked for; the spec tries an arc composed of kinds that exist and falls back to a kind of its own; the triangle's inside is a tint over the sphere's picture, front and back told apart; the area is in square units, with the excess in a text; and there are two stages, the arc and then the triangle.

"An arc" below is an arc of a great circle. "The ends" are its two points. "Opposite" means at the two ends of a diameter.

## Requirements

**Drawing the arc** (stage A)

1. **With the Great-circle arc tool, two taps on points of one sphere draw the arc between them**, the shorter one.
2. **A tap on bare sphere makes the point there**, as Segment does since intent 022, so two taps on a sphere are two points and the arc, in one command and one undo.
3. **The ends are points of the sphere by construction** (`onSphere`). A point that is not is refused, with the reason: "An arc needs two points of one sphere".
4. **Nearly opposite ends have a real arc, far round.** Exactly opposite ends, and two ends in one place, have none; it comes back when they part.

**Holding its side** (stage A)

5. **While a finger is down the arc does not change sides.** An end dragged through the place opposite the other leaves the arc where it was, now longer than half the circle.
6. **When the finger is lifted the arc is the shorter one again.** If that is a change of side it happens then, once, and undo puts everything back.
7. **The longer arc can be asked for**, by a switch in the inspector, "The longer way". It is one command. Such an arc is the longer one at rest and holds its side under a finger the same way.

**Being a curve** (stage A)

8. **A point glues to the arc and slides along it**, stopping at the ends.
9. **A line and a plane meet it**, with the whole great circle, as a line meets the whole circle of any arc today.
10. **It is dashed where the sphere hides it**, and where any other solid does.
11. **Its length is read** by the Distance tool and by `len` in a text: the angle at the centre times the radius.
12. **It is a circle of its sphere**: a point glued to it, and a point where something meets it, is on the sphere by construction, so another arc can start there and a tangent plane can be asked for there.
13. **It follows its sphere and its ends.** A sphere that stops existing takes the arc with it and gives it back.
14. **Hide, Delete, Name, style and the tree take it as a curve.** The transforms of space image it when its sphere is imaged with it.

**The triangle** (stage B)

15. **With the Spherical triangle tool, three taps on points of one sphere make a triangle**: the three arcs and the region between them, in one command. An arc that is already there is used and not doubled.
16. **The region is tinted on the sphere's picture**, in the triangle's own colour. The part on the far side of the sphere is fainter than the part that faces the viewer.
17. **A tap inside the tint takes the triangle**, after every point and curve within reach.
18. **Its area is read** by the Area tool and by `area` in a text, in square units. `excess` in a text gives the angle excess, in the document's angle unit.
19. **Its angles are read** by the Angle tool: a tap inside the triangle gives the angle at the nearest corner, and two taps on two arcs that share an end give the angle between them there. The marker is drawn at the corner.
20. **A triangle with a side that goes the longer way has no inside**: no tint, no area. It has it again when the side is the shorter arc. Its arcs and its angles stay.

**Standing**

21. **Phone first.** Taps only: two for an arc, three for a triangle, one for an angle of a triangle, one for its area.
22. **2D untouched, and existing files open unchanged**: goldens and the saved bytes of existing documents are identical. The format version stays 4, and an older build refuses a file with the new types, as it refuses every unknown type.
23. **`lib/domain/` stays free of Flutter**, and every new public name there has a test.

## Design

### Composed of what exists, or kinds of its own

The intent asked for the composed form to be tried first. It was, on paper, against the code as it stands:

| Piece | From what exists |
|---|---|
| The plane | `ThreePointPlane` through the centre and the two ends |
| The circle | `SphereSectionCircle` of the sphere by that plane |
| The ends in that plane | Two `ChartPoint` adapters, since a point glued to a sphere has no sheet |
| A third point to say which arc | Nothing: it would be a new kind |
| The arc | `Arc` through the three |

That is six hidden objects for one arc, and a new kind all the same. It also fails requirement 5. A `ThreePointPlane`'s frame takes its normal from the three points in order. When one end passes opposite the other, the normal turns over, and everything in the plane is mirrored in one frame: the arc changes sides, and so does a point glued to it. Nothing in the composition can remember a side.

No function of the two ends alone can avoid this. Opposite ends are on every great circle through them, so any rule that reads the ends and nothing else must jump somewhere near there. Holding a side takes memory, and memory needs a kind to live in.

**So the arc is two kinds**, on the pattern intent 019 set with `SphereMeetPlane` and `SphereMeetCircle`: a plane that is scaffolding, and a circle on its sheet.

### The plane (`GreatCirclePlane`)

A `GeoPlane` that is scaffolding (`isInternal`, as a `FacePlane` is): never drawn, picked, named, listed or made the active plane. Parents: the sphere and the two ends. One stored flag, `long`.

Write `a` and `b` for the directions of the ends from the centre, as unit vectors. The middle of the shorter arc is along `a + b`, and the middle of the longer one along `−(a + b)`.

- **At rest** the arc is the shorter one, or the longer one when `long` is set.
- **Under a finger** the arc is the one whose middle is nearer the middle it had at the frame before. Through the opposite place `a + b` passes through nothing and comes out reversed; the arc keeps its middle, and so its side. Two ends that pass through each other leave `a + b` as it is, and the arc stays the short one, or the long one, that it was.

The frame has its origin at the centre, its first axis towards the first end, and its normal along `a × b` for the shorter arc and against it for the longer. So in the frame the arc always runs counter-clockwise from angle 0 to an angle `ψ`, with `0 < ψ < π` on the shorter arc and `π < ψ < 2π` on the longer. While the side is held the normal does not turn over at the opposite place, and a point glued to the arc stays where it is.

The plane is undefined exactly when `a × b` is the zero vector (the ends opposite, or in one place), when an end or the sphere is undefined, or when an end is at the centre. The memory is kept across such a frame.

The centre and the two ends lie in the plane by construction (`liesIn`).

### Under a finger (`ArcHold`)

A drag session says when a finger is down. Each of the five sessions (`DragSession`, `SpaceSlideSession`, `SphereSlideSession`, `SideSlideSession`, `LiftSession`) takes a hold on the construction when it starts and gives it up in `end` and `cancel`, **before** it rolls its preview back. While a hold is out, a `GreatCirclePlane` recomputes by the rule "under a finger"; otherwise by the rule "at rest".

So the roll-back, the command, undo, redo, a load, the coincidence probe and a locus sweep are all static solves: a function of the ends and the flag. Nothing about the held side is stored, no command carries it, and the invariant on what a gesture sets is untouched.

A traced drag recomputes at trial steps between two frames. The plane takes each real one as a frame, which only makes the memory finer. A step through complex values gives the ends no place in space, and the memory is kept.

*Rejected: the held side is adopted at release, as an intersection's branch is.* The arc would stay as it was seen, and a drag would then be setting the flag. At rest the object would no longer be "the shorter arc", which is outcome 1, and the flag would stop being the user's choice.

### The arc (`GreatCircleArc`)

A `GeoCircle` with one parent, the plane, on the plane's sheet. Its conic is the sphere's cut by the plane (`Sphere3.sectionIn`, written beside the kernel origin), a circle about the frame's origin with the sphere's radius. Its extent is `(0, ψ)`.

Because it is a circle on a sheet with an `angularExtent`, the following already hold and are tested, not built:

- `PointOnObject` glues to it and clamps into the extent;
- `LengthMeasurement` reads radius times sweep;
- a circle's meets with a plane and with a sphere (intent 019), and a line of space through `ChartLine`, work on the carrier;
- `hiddenAlongCurve` decides its ink at points of the curve, so the half behind its own sphere is dashed and the near half is not.

`isCircleOf(arc, sphere)` is true, which is requirement 12.

### One interface for an arc's extent (`ArcExtent`)

About twenty switch arms name `Arc` to read a circle, a start angle and a sweep: the painter, `curve_ink`, `screen_figure`, the hit tester, the label anchor, the text evaluator, the style traits. `Arc` and `GreatCircleArc` both implement a small interface, `ArcExtent` (`startAngle`, `sweep`, `containsAngle`), and those arms read it. The arms that read an `Arc`'s three points (incidence, the codec, the transforms' images, the kind label) stay on `Arc` and get a sibling for the new kind.

This is a refactor with no change in behaviour, and it is its own commit, with goldens identical.

### The tool (`GreatCircleArcTool`)

A two-point tool of space. Its points are made on a sphere under the tap (`pointsOnSurfaces`), or taken where they exist. At the second point it looks for the spheres both ends are on by `onSphere`: none, and it refuses with requirement 3's words; several, and it takes the sphere under the second tap, else the oldest. A pair that already has an arc on that sphere is refused as already there.

One command adds any new points, the plane and the arc. It is in the Space menu, with a chord the plan picks from what is free.

### The longer way

The inspector shows "The longer way" when the selection is great-circle arcs, as it shows "Lateral only" for surface areas. `Construction.setArcWay(id, long:)` is the mutation and `SetArcWayCommand` the command.

### The triangle's kernel (`SphereTriangle`)

A view struct in `lib/domain/projective/space/`: a centre, a radius and three unit directions `a`, `b`, `c`. Its sides are the shorter arcs.

| Read | How |
|---|---|
| The excess | `2 · atan2(|a · (b × c)|, 1 + a·b + b·c + c·a)`. No angle is computed on the way, so nothing is lost on a thin triangle. Between 0 and 2π |
| The area | The excess times the squared radius |
| The angle at `a` | The angle between the two arcs' tangents there, by `atan2` of a cross and a dot product |
| Whether a direction is inside | It is on the third corner's side of each side's plane |
| The part facing the viewer, and the part facing away | The region cut by the plane through the centre square to the view. Both the sides and the cut are great circles, so each part is a region with at most six corners and great-circle edges, handed over as points along its edge |

It has no inside exactly when `a · (b × c)` is zero: the three corners on one great circle. Near that the region is real, a sliver or nearly a hemisphere.

### The triangle (`SphericalTriangle`)

A `GeoPolygon` with three parents, the arcs, which must close: each end is shared by two of them, by identity. Its flat loops are empty, so a reader that knows flat polygons sees nothing, as it sees nothing of a section in several pieces. Its `triangle` is the `SphereTriangle` of the three ends, and is null while any arc is undefined, while any arc is going the longer way (at rest or held), and at the exact degeneracy above. That is requirement 20.

The tool (`SphericalTriangleTool`) takes three points as the arc tool takes two, finds or makes the three arcs, and adds everything in one command.

### The tint

The painter asks the triangle for its two parts as seen by the camera, projects each edge point, and fills two plain polygons: the near part at the triangle's fill, the far part at the same fill times `farSideAlpha`. Nothing is clipped or combined by the rasterizer, so the picture is the same in every renderer and is tested on the VM. The hit test asks the same two polygons.

The tint is drawn over the sphere's own fill and under every stroke.

### Angles and area

- `ArcAngle`, a `GeoAngle` with two arcs that share an end as parents. Its `spaceAngle` has its vertex at that end and its arms along the two tangents, so the marker and its hidden ink are the ones every angle of space has. The Angle tool makes it from two taps on arcs, or from one tap inside a triangle, at the nearest corner.
- The Area tool's measurement reads `triangle.area`. In a text, `area` takes a spherical triangle where it takes a polygon, and `excess` is new.

### The file

| Type | Parents | Parameters |
|---|---|---|
| `GreatCirclePlane` | sphere, start, end | `long` |
| `GreatCircleArc` | the plane | — |
| `SphericalTriangle` | three arcs | — |
| `ArcAngle` | two arcs | which shared end, when the two arcs share both |

All are content of space, so the version stamped is the one stamped today. A `GreatCirclePlane` whose ends are not on its sphere by construction is a format error.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first, taps only | Two taps, three taps, one tap; the longer way is a switch in the inspector |
| The figure never lies: nearly opposite ends have a real arc | The plane is undefined only when `a × b` is exactly zero; near it the normal is what the cross product gives |
| A drag has no jump | `ArcHold`: under a finger the arc keeps its middle. The one change of side is at release, and it is requirement 6 in words |
| The ends are points of the sphere by construction | The tool asks `onSphere`, and the decoder asks it again |
| 2D costs nothing | New kinds and a refactor held to identical goldens; the hold is a counter that no planar kind reads |
| Existing files open unchanged | New type names, version 4 |

## Decisions taken at approval (2027-01-02)

1. **Two kinds of its own, not a composition.** Recommended, for the reasons above. The cost: two new types in the file, and arms for a new curve kind.
2. **At release the arc is the shorter one again.** Recommended: it is the answer as accepted, read literally, and it keeps "the shorter arc" true at rest. The other reading keeps the arc as seen and lets a drag change the flag.
3. **The longer way is a switch in the inspector, and no third tap.** Recommended. Two taps end the tool, so a third tap is the first of the next arc.
4. **A triangle with a side going the longer way has no inside.** Recommended. The other course is triangles with a side past half a circle, which have an area and a different rule for which region is meant.
5. **`ArcExtent`, and the arms that read it.** Recommended. Without it each of some twenty arms gets a twin.
6. **An angle of a triangle by one tap inside it.** Recommended for a phone. Two taps on two arcs stay, for arcs that are in no triangle.
7. **The transforms image an arc only with its sphere.** Recommended. An arc imaged alone would need a sphere that is not in the figure.

## Areas of concern

- **The hold is five sessions wide.** A session that forgets to give it up leaves every arc holding for ever. The hold is one small object with one way in and one way out, and a test runs each session to its end and to a cancel and asks the construction that nothing is held.
- **Switches over curves that compile and go wrong in silence.** The new arc is a `GeoCircle` that is not a full circle and not an `Arc`. The plan begins by reading every arm that names `Arc`, `Sector`, `SphereSectionCircle` or `angularExtent`.
- **A scaffolding plane that shows up.** The tree, the active-plane chip, plane pickers, the transforms' "every plane" and Hide all read planes. `FacePlane` is the precedent and the list to check.
- **Two frames that straddle the opposite place** cannot tell a pass through it from a pass beside it. The arc keeps the nearer middle, so a fast pass close by can leave it the long way round until release. It is still a great-circle arc between the two ends.
- **The tint near the outline.** A part's edge runs along the sphere's outline there, and the tint must meet the outline's stroke with no gap and no overhang at every tilt.
- **A tap inside a triangle with a tool that makes points** must still make a point of the sphere, and not take the triangle.
- **Gluing in the space view.** The Point tool glues to a circle of another plane only where the tap names the place (intent 032). The arc must be reached the same way.

## Not in this spec

What the intent leaves out: small circles as objects, polygons on a sphere with more than three corners, the prover, geodesics on cones and cylinders. Also: a triangle with a side longer than half a circle; the polar triangle; a length or an angle typed in; an arc cut where something meets it (a meet is with the whole great circle); a locus driven along an arc of a sphere beyond what `PointOnObject` already gives; the image of a triangle under a transform.

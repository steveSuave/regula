# Spec: the measurements a solid geometry problem still asks for

Written 2026-12-30 from [intent](intent.md) · Status: approved 2026-12-30 with the [plan](plan.md), decisions 1 to 5 as drafted

After this a user reads off a figure of space the three things intent 004 left out: the surface area of a solid, total or lateral; the distance from a point to a line, between two parallel planes, and between a line and a plane parallel to it; and all of it, with volume, from a text. One finding from writing this spec comes first, because two requirements rest on it.

## A finding: parallel edges of a cube do not read their distance today

Measured on `main` at `31c5fd76`, with the Cube tool on four pairs of base corners and `LineDistanceMeasurement` on every pair of parallel edges:

| Cube | Parallel edge pairs | Exactly parallel in the machine | Wrong reading |
|---|---|---|---|
| (0.1, 0.2) to (2.37, 0.91) | 18 | 10 | 8 |
| (−1.3, 0.77) to (1.9, 3.14159) | 18 | 10 | 8 |
| (0, 0) to (2, 0) | 18 | 14 | 2 |
| (0.3333, 0.1) to (1.7, −2.2) | 18 | 10 | 6 |

Of the three pairs of opposite faces, one or two are exactly parallel and the rest are not.

The cause: `commonPerpendicular` reads the gap only when the directions' cross product is exactly zero. A cube's edges are parallel on paper and to the last bit or two in the machine, because its corners are rotations and translations of two points. One bit off, the code looks for a common perpendicular some 10¹⁶ away, and the number it brings back is rounding noise: readings of 0, and of more than the gap, both occur.

The rule this follows is DECISIONS §"Distances and their witnesses": "only the exact case reads the gap". The rule is right about two lines a user drew nearly parallel. It is wrong about two lines that are parallel and were computed, and the arithmetic cannot tell which it has. The intent's fixtures (a cube's opposite faces at a, an edge and the face opposite at a) cannot pass on exact comparison either. So requirement 1 is new, and is the first decision put to approval.

## Requirements

**Parallel, to rounding**

1. **Two directions within the arithmetic's rounding of parallel are parallel**, for the three distances that ask: line to line (the kind there is), plane to plane, line to plane. The band is the size of the error in the directions themselves and of nothing a user can draw or drag to. Inside it the gap is read where the objects are; outside it nothing changes.

**Distances**

2. **The distance from a point to a line**, in a plane or in space: the length of the perpendicular, drawn as a witness from the point to its foot, in the plan view as well as in space.
3. **The distance between two planes**: the gap when they are parallel, 0 when they meet.
4. **The distance between a line and a plane**: the gap when the line is parallel to the plane, 0 when it meets it.
5. **One tool asks for all of them.** Distance between lines becomes Distance between lines and planes: two taps, each on a point, a line, or a plane or face. A tap on a line with the Distance tool means what it always has.

**Surface area**

6. **Every solid knows its total and its lateral surface area.** Lateral leaves out the base, and both ends of a prism and a cylinder. For a sphere the two are one.
7. **Oblique cones and cylinders are computed, not refused**, to at least nine significant digits.
8. **A Surface area tool**: one tap on a solid gives the total. A switch in the inspector makes it lateral and back, as one undoable step. Area on a solid still reads one face.

**Texts**

9. **`dist`, `angle`, `len`, `area`, `perimeter` and a segment's bare name read points and loops wherever they are.** On a shared sheet each reads what it reads now, to the bit.
10. **`dist` takes a point, a line or a plane in each place**; `volume(S)`, `surface(S)` and `lateral(S)` read a solid.

**Standing**

11. **Readings follow every drag**, and are undefined exactly where what is measured is.
12. **Phone first**: every measurement is one or two taps.
13. **2D costs nothing**: a document with nothing new in it measures, paints, hit-tests and saves as on `main`.
14. **The save format stays version 4.** Four new `type` values, which an older build refuses.

## Design

### Parallel to rounding (`space_metric.dart`)

One predicate, `parallelToRounding(u, v)`, and its sibling for a direction and a normal. Both are true when the sine of the angle (or, for a line and a plane, the cosine to the normal) is within a band `directionRoundingBand`, a named constant beside `lineMeetEpsilon` and argued the same way: the size of the arithmetic's rounding and of nothing drawn.

- **What the band has to cover.** A direction is a difference of two positions. Its relative error is about 2⁻⁵² times the positions' size over the direction's length, times a small count for the rotations and translations between the roots and the point. Step 1 measures it on tool-built cubes, prisms and boxes across sizes, tilts and places, and sets the band at a stated multiple of the worst seen.
- **What it must not cover.** Anything a user makes on purpose. The smallest angle a drag can leave between two lines is a pixel over the line's length on screen, 10⁻⁴ at best; the band is some eight orders below that. A property test holds both sides: every parallel-on-paper pair of a random tool-built solid is inside, every pair turned by 10⁻⁹ is outside.
- **Why this is not a tolerance on the figure.** Outside the band the reading is what it was. Inside it, the far geometry the old rule reached for cannot be computed in doubles at all, as the table shows. The choice is between the gap and noise, not between the gap and the truth. This is the same statement CLAUDE.md makes about tracing: when the arithmetic cannot vouch for an answer it does not give one.
- **Inside the band the gap needs no intersection**: from the second line's anchor to the first line; from the second plane's anchor to the first plane; from the line's anchor to the plane.
- `commonPerpendicular` takes the band in place of `n2 == 0`. `dihedralArms`, `lineLineAngle` and `linePlaneAngle` do not change: an angle is continuous through parallel and needs no decision.
- **A figure far from the origin** widens the real error (intent 025's subject). The band scales with the positions' size over the directions' length, so it follows. This is the part of step 1 most likely to need a second try.

### Three distances (`objects/`)

All extend `GeoMeasurement` on milestone 4's pattern.

| Kind | Parents | Value | Witness | Anchor |
|---|---|---|---|---|
| `PointLineDistanceMeasurement` | a point, a line | from the point to its foot on the line | the point and the foot | the witness's middle |
| `PlaneDistanceMeasurement` | two planes | parallel: from the second's anchor to the first. Otherwise 0 | parallel: that perpendicular. Otherwise none | the witness's middle; else the foot, on the planes' common line, of the midpoint of their anchors |
| `LinePlaneDistanceMeasurement` | a line, a plane | parallel: from the line's anchor to the plane. Otherwise 0 | parallel: that perpendicular. Otherwise none | the witness's middle; else where the line meets the plane |

- **A line is its carrier**, as for `LineDistanceMeasurement`: a foot can lie off a drawn segment, and the witness shows where.
- **A point on the line, and planes that meet, read 0 and stay defined.** Undefined only while a parent is, or the document is not Euclidean.
- **Planes that meet a hair from parallel read 0**, with the text far away on their common line. That is the truth about them, and requirement 1's band is what keeps a cube out of this case.
- **`PointLineDistanceMeasurement` has a planar arm, taken first.** When the point and the line share a sheet with values there, `anchor` is in the sheet, the value is computed there, and `sheetWitness` (new on `GeoMeasurement`, a pair of `Vec2`, null by default) is what the planar painter draws, one pixel wide in the object's colour. Otherwise it reads space positions, by `DistanceMeasurement`'s gate. No existing kind answers `sheetWitness`, so no existing document paints differently.
- A face reaches the two plane kinds as its `FacePlane`, through `planeTargetOf`, added by the same command when new.

### The tool (`line_distance_tool.dart`)

- **Each tap is read, topmost first, as a point, a line, or a plane.** A point is one that exists: this tool makes none. A plane is a patch or a face under the tap with nothing stroked on top (`planeTargetOf` with `takeActive`, since the tool has no other use for a tap on the active plane).
- **Two taps, any pair:**

| First and second, in either order | Result |
|---|---|
| line, line | `LineDistanceMeasurement`, as today |
| point, line | `PointLineDistanceMeasurement` |
| point, plane | `PointPlaneDistanceMeasurement`, the kind the Distance tool already makes |
| plane, plane | `PlaneDistanceMeasurement` |
| line, plane | `LinePlaneDistanceMeasurement` |
| point, point | `DistanceMeasurement` |

- The same measurement twice is refused as already there. A new `FacePlane` rides in one `MacroCommand` with the measurement.
- **The name** becomes "Distance between lines and planes (two of: point, line, plane)". `AppAction.lineDistanceTool`, its shortcut and its place in the Space group stay.
- **In a planar document** the tool is reachable wherever the Space group is; step 5 checks that and, if the group is hidden there, lists the tool under the measuring tools as well.

### Surface area

- **`GeoSolid` gains `surfaceArea` and `lateralArea`**, null while undefined.
  - *Polyhedron*: the sum of `|vectorArea(face)|` over the faces; lateral leaves out `endFaces`, a per-kind list (a pyramid's face 0; a prism's faces 0 and 1).
  - *Sphere*: 4πr², for both.
  - *Cone*: lateral plus πr². *Cylinder*: lateral plus 2πr².
- **The lateral area of a cone and a cylinder** (`space_metric.dart`), with r the radius, h the height over the base plane and d the far point's offset along the base plane:
  - *Cylinder*: r ∫₀^2π √(h² + d² cos² t) dt = 4r √(h² + d²) · E(k), k² = d² ⁄ (h² + d²). The complete elliptic integral by the arithmetic-geometric mean, exact to rounding, including h = 0 (4rd) and d = 0 (2πrh).
  - *Cone*: (r ⁄ 2) ∫₀^2π √(h² + (r − d cos t)²) dt. Not a single standard integral. The integrand is smooth and periodic, so the trapezoid rule converges geometrically: doubled from 64 points until two results agree to 10⁻¹³ relative, capped at 2¹⁴. At d = 0 it is πr√(r² + h²) at the first step. At h = 0 exactly, the closed form of ∫|r − d cos t|.
  - *The cap is where requirement 7's nine digits come from.* A cone nearly flat with its apex outside the base has an integrand nearly kinked; at the cap the error there is about 10⁻⁹ relative. Everywhere else it is rounding.
- **`SurfaceAreaMeasurement(solid, lateral)`** hangs at `spaceCentre`, as `VolumeMeasurement` does, with a default label offset below the volume's so name, volume and surface are three lines and not one.
- **`lateral` is stored and can be switched.** `SetSurfacePartCommand(measurement, lateral)` sets it, recomputes dependants, and undoes to the other value. The inspector shows the switch for a `SurfaceAreaMeasurement` whose solid is not a sphere.
- **`SurfaceAreaTool`** (Space group, after Volume): one tap on a solid, total. A second total on the same solid is refused as already there; a solid may carry a total and a lateral, by switching one and tapping again.

### Texts (`text_evaluator.dart`, `text_template.dart`)

| Call | Today | After |
|---|---|---|
| `dist(P, Q)` | each point's place in its own sheet | on a shared sheet, the same to the bit; otherwise the distance in space |
| `dist` with a line or a plane | `?` | the value of the matching measurement kind above |
| `angle(A, B, C)` | planar, 0° to 180° | the same on a shared sheet; otherwise `angleBetween` in space, also 0° to 180° |
| `len(s)`, bare `s` | planar endpoints | the same; otherwise the space endpoints |
| `area(p)`, `perimeter(p)` | `polygonVertices` | the same; otherwise `spaceVertices`, by `vectorArea` and summed edges |
| `volume(S)`, `surface(S)`, `lateral(S)` | not functions | `GeoSolid`'s three numbers |

- **"Shared sheet" is `DistanceMeasurement`'s gate**, moved to one function both use.
- `dist` and `angle` across two sheets read each point's place in its own sheet today, which is a number that means nothing. After this they read space. That is the one place an existing text can change, and only a text that was already wrong.
- A file with `volume(S)` in a text, opened by an older build: step 13 checks what that build does. A refusal or a `?` is acceptable; a number is not possible, since the function is unknown to it.

### Presentation

- **Space ink is generic over `spaceAnchor` and `witness`**, so the new kinds are drawn, dashed behind faces, hit-tested and labelled by the code milestone 4 wrote.
- **New in the planar painter**: `sheetWitness`, one thin segment.
- `object_kind_label.dart`, the object tree, the toolbar, the shortcut table (which feeds the cheat sheet), and the inspector's switch.

### Not changed, and why

- **The Distance and Area tools.** A tap on a line with Distance still glues a point; Area on a solid still reads a face.
- **The angles of space.** Continuous through parallel.
- **The base plane as a target.** It is a sheet with no plane object, so `planeTargetOf` does not offer it, here as for `PointPlaneDistanceMeasurement` today. A cube's bottom face is a face and is offered.
- **Cayley–Klein documents.** Every new kind is undefined, and the tools unavailable, under a proper absolute.
- `test/fixtures/`, `test/v1_oracle/`.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first | One or two taps; widget tests at phone size with touch |
| The figure never lies; parallel decided with no tolerance the reader does not see | Requirement 1 replaces noise by the gap inside a band of the arithmetic's own error, measured and stated; outside it nothing is rounded. **This departs from the intent's wording and is decision 1** |
| Oblique solids read as truly as right ones | Requirement 7, tested against a fine polyhedral approximation and the right closed forms |
| 2D costs nothing; texts read what they read now | Planar arms first; no existing kind gains a witness; goldens, save bytes and recording-canvas calls of a planar document |
| Existing files open unchanged; an older build refuses the new kinds | Version 4; four new types; `LineDistanceMeasurement` is written as it was |
| `lib/domain/` free of Flutter; one command per action; no new domain API without a test | Kinds, kernel and tools are pure Dart; one `AddObjectCommand` or `MacroCommand`, one `SetSurfacePartCommand`; each function, kind and tool path tested |

## Acceptance fixtures → where each is tested

| Fixture | Test |
|---|---|
| Pyramid, base 2, equilateral faces: lateral 4√3, total 4 + 4√3 | on `pyramid_angles.rgl`, before and after a session-level drag |
| Right cone r 3, h 4: lateral 15π, total 24π | kind test; and oblique against a 10⁵-sided pyramid |
| Sphere 4πr²; right cylinder 2πrh, 2πr(r + h) | kind tests |
| Cube: corner to a space diagonal a√6⁄3; opposite faces a; an edge to the opposite face a | new `test/space_fixtures/cube_distances.rgl`, all three pairs of faces, before and after drags of each base corner |

## Decisions taken at approval (2026-12-30): each stands as drafted

1. **Parallel to rounding** (requirement 1), in place of exact comparison, for line-line, plane-plane and line-plane distance. It changes a reading in existing documents: a wrong one becomes the gap. It rewrites one bullet of DECISIONS §"Distances and their witnesses". *The alternative* is parallel by construction, as `liesIn` decides incidence: sound, and it needs a calculus of directions through rotations, translations and perpendiculars that covers a tool-built cube and not a box a user builds another way, where the reading would stay noise.
2. **Planes that meet read 0** and stay defined, with the text on their common line, as lines that meet do. *The alternative*: undefined.
3. **The lateral switch is a stored field and a command of its own.** It is not one of the three numbers a gesture sets, and it is not set by a gesture. *The alternative*: two tools.
4. **The widened tool also takes point and plane, and point and point**, so it never ignores a pair it could measure.
5. **`lateral(S)` and `dist` on lines and planes in texts**, beyond the two functions the intent names.

## Open questions carried over

- **The base plane has no object to tap** for a plane distance. A plane of its own for the base sheet is a change to what a sheet is, and is not this intent's.
- **Values that share a place are printed on top of each other** (README, candidates). A default offset per kind keeps three apart; it is not a layout.
- **A reading does not say what it is.** A volume and a surface area on one solid are two numbers. The object tree names them; the canvas does not.

## Areas of concern

- **The band is the whole of requirement 1.** Too narrow and a cube far from the origin still reads noise; too wide and it is a tolerance. Step 1 measures before anything is built on it, and the number and its evidence go into DECISIONS.
- **`commonPerpendicular` is on the path of `SpaceLineAngle`'s vertex.** Its feet for parallel lines change from "at the first line's anchor" for exact parallels only to the same for the band; the marker of an angle between such lines is undefined either way. Checked in step 2.
- **A reading that jumps.** A plane distance goes from the gap to 0 as the planes leave parallel. The geometry does that; the witness vanishing with it is what tells the user.
- **`SetSurfacePartCommand` mutates a derived object's stored field.** `DihedralAngle`'s signs are the precedent for a stored choice; nothing has changed one after creation before. Save, undo and a text reading `surface`-by-name of that measurement all have to follow.
- **The cone's cap** bounds the accuracy at a shape nobody draws on purpose. The test states the bound it holds.
- **Three stages**, each shippable: distances; surface area; texts.

# Spec: stereometry milestone 4 — measurements

Written 2026-11-29 from [intent](../intent.md) · Status: approved 2026-11-29 with the [plan](plan.md)

Milestone 4 of five. After it a user can read off a stereometry figure what the problem asks for: the angle at a vertex of space, between two lines (skew included), between a line and a plane, and between two planes or two faces; the distance between two points of space, from a point to a plane, and between two lines; the area of a polygon or a face wherever it is; the volume of a solid. Every reading follows a drag. Spheres, cones and cylinders are milestone 5.

## Requirements

**Angles**

1. **An angle at a vertex needs no plane.** A `VertexAngle` whose three points do not share a sheet with values in it is read from their space positions. In space it is the angle between the two rays, from 0° to 180°: there is no counter-clockwise without a plane.
2. **The angle between two lines of space**, skew or not, is the angle between their directions, from 0° to 90°.
3. **The angle between a line and a plane** is the angle between the line and its foot in the plane, from 0° to 90°.
4. **The dihedral angle between two planes** is the angle of the wedge the two taps chose, from 0° to 180°. For two faces of a solid that share an edge it is the wedge the solid fills there. A face is a plane for requirements 3, 4 and 6.
5. **Every angle of space is drawn where it is**: a marker in the plane of its two arms, foreshortened with the figure, a square when it is right, and its value beside it.

**Distances**

6. **The distance between two points needs no plane**, and **the distance from a point to a plane** is the length of the perpendicular.
7. **The distance between two lines of space** is the length of their common perpendicular: zero when they meet, the gap when they are parallel.
8. **A distance that is not along something drawn shows what it measures**: a thin witness line from the point to its foot, or between the two feet of the common perpendicular, with the value at its middle.

**Area and volume**

9. **The Area tool reads a polygon wherever its corners are**, and a face of a solid on a tap inside it.
10. **The volume of a solid** is read by one tap on it.

**Tools**

11. **The Angle, Distance and Area tools are the ones the app has.** Each measures in the plane exactly as today when what is tapped is on the active sheet, and in space otherwise, instead of refusing. Two tools are new, in the Space group: **Distance between lines** and **Volume**.

**Standing**

12. **Phone first.** Every measurement is two or three taps; nothing needs a modifier or a hover.
13. **2D costs nothing.** A document with nothing off the base plane measures, paints, hit-tests and saves as on `main`; goldens and saved bytes are identical.
14. **Save format stays version 4.** The new kinds are new `type` values in a document that already holds space content, and a milestone 3 reader refuses the unknown type. The three widened kinds are written as they always were.
15. **The first acceptance fixture of the intent**: pyramid OABCD on a square base with equilateral lateral faces reads ∠OAC = 45°, base to face arctan √2, face to face arccos(−1/3), before and after a drag of a base vertex.

## Design

### The space kernel learns to measure (`space_metric.dart`)

Pure functions over `Vec3`, `Line3` and `Plane3`, beside the four constructions that are there:

| Function | Value | Exact degeneracy |
|---|---|---|
| `angleBetween(u, v)` | `atan2(|u × v|, u · v)`, in [0, π] | a zero vector: null |
| `lineLineAngle(l, m)` | the same on directions, folded to [0, π/2] | a line at infinity: null |
| `linePlaneAngle(l, p)` | π/2 − the angle between the direction and the normal, folded | null likewise |
| `dihedralArms(p, q, s1, s2)` | the two unit vectors perpendicular to `p ∧ q`, one in each plane, on sides `s1`, `s2` | parallel or equal planes: null |
| `commonPerpendicular(l, m)` | the two feet and their distance | parallel lines: the gap, with the feet taken from `l`'s anchor; one line twice: 0 |
| `vectorArea(loop)` | ½ Σ vᵢ × vᵢ₊₁ | — |

`atan2` and not `acos`: the fixture's angles are asked for to 1e-9 and `acos` loses half its digits near 0 and π.

**Nearly parallel lines are far apart for real.** Two lines a hair from parallel have their common perpendicular far away, and a distance there that can be much smaller than the gap between them where they are drawn. That is the truth about them, and it is what the function answers; only exactly parallel lines read the gap. This is the standing rule (near-degenerate input gives real, faraway geometry), stated here because the reading jumps at the exact case and the witness line leaves the screen.

### Angles in space (`GeoAngle.spaceAngle`)

`GeoAngle` gains `spaceAngle`: a `SpaceAngleGeometry` of a vertex and two unit arms in space, whose measure is the angle between the arms. It is the drawable, as `angle` is in a sheet. An angle with a planar value has no `spaceAngle` and is painted by the code it always was; `isDefined` widens to "one or the other", planar arm first, as `GeoPoint`'s did.

| Kind | Parents | Stored | Vertex | Arms |
|---|---|---|---|---|
| `VertexAngle` (widened) | three points | — | the vertex point | towards the two arm points |
| `SpaceLineAngle` | two lines | — | the foot of the common perpendicular on the first line | the first line's direction, and the second's, signed so the angle is acute |
| `LinePlaneAngle` | a line, a plane | — | where the line meets the plane | the line's direction and its projection into the plane, signed alike |
| `DihedralAngle` | two planes | two signs | a point of the planes' common line | perpendicular to that line, one in each plane, on the stored sides |

- **`VertexAngle`** answers from space positions exactly when a parent has no value in the sheet, the gate `Segment` uses. A planar degeneracy stays undefined as it was. Its planar reading is a counter-clockwise sweep in [0°, 360°) and its space reading is in [0°, 180°]: see concerns.
- **`SpaceLineAngle` marks skew lines the way a textbook does**: at the point of one line nearest the other, between that line and the parallel to the other through it. When the lines meet, that point is where they meet, so one rule draws both and nothing asks whether they are coplanar. Exactly parallel lines have no common perpendicular foot and no wedge: undefined, as the planar `LineAngle` is for parallels.
- **`LinePlaneAngle`** is undefined for a line parallel to the plane (it meets it at infinity, and a zero angle has no marker). A line exactly perpendicular has no projection to draw an arm along; the arm is then the plane frame's `u`, and the marker is a right-angle square.
- **`DihedralAngle`'s sides.** With `ℓ = n₁ × n₂` the direction of the common line, the arm in plane *i* is `sᵢ · (nᵢ × ℓ)`, normalized. The two signs are the wedge: stored, written to the file, and stable while the planes are not parallel, because a plane's normal is part of what its kind is. The tool sets them from where each plane was tapped; for two faces of one solid that share an edge, from each face's own centroid, which is the wedge the solid fills. The vertex is the foot on the common line of the midpoint of the two planes' anchors (a face's anchor is its centroid), so the marker of two adjacent faces sits on their edge.
- `LineAngle` is not widened. Its stored wedge is a choice among four in a sheet and has no meaning off it; on a lifted line it is undefined and comes back, like a circle on a lifted point. The Angle tool builds a `SpaceLineAngle` where a `LineAngle` cannot be.

### Measurements in space (`GeoMeasurement.spaceAnchor`, `witness`)

`GeoMeasurement` gains `spaceAnchor` (`Vec3?`), where the text hangs when the measurement has no sheet to hang it in, and `witness` (a pair of `Vec3`, or null), the segment it is the length of when nothing drawn is. `isDefined` widens, planar arm first.

| Kind | Parents | Value | Anchor | Witness |
|---|---|---|---|---|
| `DistanceMeasurement` (widened) | two points | the distance in space | the midpoint | none: the two points say it |
| `PointPlaneDistanceMeasurement` | a point, a plane | `|plane.signedDistance(p)|` | the middle of the witness | the point and its foot |
| `LineDistanceMeasurement` | two lines | `commonPerpendicular` | the middle of the witness | the two feet |
| `AreaMeasurement` (widened) | a polygon | `|vectorArea|` of `spaceVertices` | the vertex average | — |
| `FaceAreaMeasurement` | a solid, a face index | `|vectorArea|` of the face | the face's centroid | — |
| `VolumeMeasurement` | a solid | `GeoSolid.volume` | the vertex average | — |

- **The widened kinds take the planar arm first**, to the bit. `DistanceMeasurement` answers from space positions when a point has no value in a shared sheet; `AreaMeasurement` when its polygon has `spaceVertices` and no `polygonVertices`.
- **The area of a loop in space is the magnitude of its vector area.** For a planar loop that is its area; for a triangle it always is. It needs no test of planarity, so there is no band, and a section or a face reads the same number through it that the shoelace sum gives in the plane's own frame. For a skew loop it is the area of the loop's shadow on the plane it is most nearly in: a defined number that goes continuously to the true area as the loop flattens. See the decisions.
- **`GeoSolid.volume`** is a closed form per kind, which is why no face needs an outward side: a pyramid's is ⅓ |**A** · (apex − b₀)| and a prism's |**A** · (top − b₀)|, with **A** the base's vector area. Both hold for an oblique solid and a non-convex base. Null while the solid is undefined. Milestone 5's cone and cylinder bring their own.
- **A witness is chrome, not an object**: a thin line in the measurement's colour, drawn by the painter with the text, dashed where hidden by a face as any straight ink is. Nothing can be glued to it or built on it. Someone who wants the foot as a point builds the perpendicular and the intersection, which exist.
- Space is Euclidean (milestone 2), so none of the new kinds has a Cayley–Klein arm. Under a proper absolute each is undefined, though a document cannot get there while it holds space content.

### Faces as planes, for a measurement

`LinePlaneAngle`, `DihedralAngle` and `PointPlaneDistanceMeasurement` take a `GeoPlane`. A face reaches them as its `FacePlane`: the one in the construction, else the one pending in the active plane's provider, else a new one, added by the same command as the measurement. One instance per face, because a sheet is an identity. A face's plane with a measurement on it is written to the file, since something other than scaffolding hangs from it.

`FaceAreaMeasurement` names the solid and the face index itself and needs no plane.

### Tools

- **Angle, Distance and Area become `ToolScope.space`**: handed everything under the tap, untouched, with no adapters. What they build decides where it is measured:
  - three points → `VertexAngle`, whose own gate picks the sheet or space;
  - two lines → `LineAngle.near`, as today, when both are on the active sheet with values there; `SpaceLineAngle` otherwise;
  - a line and a plane or face, in either order → `LinePlaneAngle`;
  - two planes or faces → `DihedralAngle`;
  - two points → `DistanceMeasurement`; a point, then a plane or face → `PointPlaneDistanceMeasurement`;
  - a tap on a polygon or circle → `AreaMeasurement`; failing those, on a face of a solid → `FaceAreaMeasurement`.
- **What is ground and what is a target.** The active plane stays ground: a tap on its patch with the Distance tool places a point in it, as today. Any other plane, and any face, under a tap with no point or line on top of it is the plane meant. The point ladder's creating rungs (a new free point, a glued point, a snapped crossing) see only what is on the active sheet with a value there, so no planar object is built across sheets.
- **`ToolInput` gains two readings** the canvas supplies in the space view, beside `spaceParameterOn`: `faceUnder(solid)`, the index of the face under the pointer, and `spacePointOn(plane)`, the point of that plane under the pointer. The dihedral tool reads its sides from the second; all three face-taking tools read the first.
- **Distance between lines** (`LineDistanceTool`, Space group): two taps on two lines. It is its own tool because the Distance tool's tap on a line already means "a point on this line", in every document there is.
- **Volume** (`VolumeTool`, Space group): one tap on a solid.
- The same measurement twice is one object, as with a section.

### Presentation

- **`screenInkOf` learns the two new drawables.** A space angle is its marker: the arc sampled in the arms' plane at the marker radius in world units at the camera's scale, carried through `spaceToScreen`, so it foreshortens with the figure; spokes for the hit test as in the plane; a parallelogram when the angle is right. A space measurement is a text anchor at `spaceToScreen(spaceAnchor)` and, with a witness, one segment of straight ink.
- The painter's space pass, the label layout and the space hit test read that ink, as they do for every other object. The planar painter and `CanvasHitTester` are not asked about an object with no planar value: each site that unwraps `angle!` or `anchor!` is behind the `drawnInSpace` split or gains the guard.
- A marker arc is a curve and is not dashed where hidden (milestone 5). A witness is straight and is.
- Fit and the orbit pivot take a space anchor and a marker's vertex into account. A witness that runs far away (nearly parallel lines) frames nothing.
- Labels, the inspector and the object tree name the new kinds; values print through the formatters there are (`formatAngle`, `formatLength`), and text expressions read them through `GeoAngle.measure` and `GeoMeasurement.value` with no change.

### Not changed, and why

- The planar kernel, tracing, and every planar kind's `recompute` apart from the planar-first gates of `VertexAngle`, `DistanceMeasurement` and `AreaMeasurement`.
- `LineAngle`, `LengthMeasurement`, `SlopeMeasurement`: planar by nature.
- `SectionPolygon`: one loop or nothing, as milestone 3 left it.
- `test/fixtures/` and `test/v1_oracle/`.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone is required | Every measurement is taps on points, lines, patches and faces. Widget tests at phone size with touch pointers; a phone look per stage |
| 2D costs nothing | The planar arm runs first in every widened kind and tool; goldens, save bytes, and the recording-canvas calls of a planar document |
| Mathematically robust | Measures are closed forms over the space kernel's values; no coplanarity or planarity test anywhere; `atan2` for every angle |
| The figure never lies | Nearly parallel lines read their real, small distance and only exact parallels read the gap; a parallel line and plane have no angle marker; an undefined solid has no volume |
| Open to later extension | `GeoSolid.volume` is per kind; `spaceAngle` and `spaceAnchor` are drawables any later kind can answer |
| `lib/domain/` free of Flutter | Kinds, measures and tools are pure Dart; ink and markers are presentation |
| Every action one undoable command | One `AddObjectCommand`, or one `MacroCommand` when a face's plane rides with it |
| Save format versioned; v1 readable | Version 4, unchanged; fixtures untouched |
| No new domain API without a test | Each kernel function, each kind, each tool path |
| Rasterizer-dependent behaviour in a browser | Nothing new rests on the rasterizer: markers and witnesses are stroked paths. The existing browser gate runs |
| No GPU stack; parallel projection | `CustomPainter`; markers are sampled and projected |
| The prover stays planar | Unchanged: it declines space content |

## Open questions carried over

Answered here:

- **The area of a polygon over points of space** (milestone 3): the vector area's magnitude.
- **`GeoSolid` has no outward side** (milestone 3): volume does not need one, and a dihedral angle takes its wedge from the faces' centroids.

Still open, and not this milestone's:

- **A section in more than one loop** stays undefined. A measurement cannot fix it; a polygon kind of several loops could.
- The rubber band in the space view; a size control for a plane's patch; a hint when a Section-tool tap finds nothing; `MutableRoots` and heights.

Not in this milestone, though a textbook asks for them: the distance from a point to a line of space, between parallel planes, and between a line and a plane parallel to it; a solid's total and lateral surface area. Each is one more kind on this milestone's pattern, or a sum in a text expression today.

## Decisions taken at approval (2026-11-29)

The user approved the plan; each stands as drafted.

1. **Angles of space carry no orientation.** A vertex angle reads at most 180°, line–line and line–plane at most 90°, a dihedral the tapped wedge. The alternative, orienting by a sheet's normal while there is one, is continuous at the moment of lifting and jumps in a generic position instead.
2. **Angle, Distance and Area lose the adapter path.** Today, with a plane active, a line of space that lies in it reaches the Angle tool as an adapter and gets a planar `LineAngle` with a chosen wedge, reflex vertex angles included. After this it is measured in space: the same angle, acute between lines and at most 180° at a vertex. The gain is that these tools never refuse.
3. **A skew loop has an area** (the vector area's magnitude), not "undefined unless planar by construction". The alternative is sound and would leave a quadrilateral on four lifted points at one height without an area.
4. **Witness lines are drawn**, always, for point-to-plane and line-to-line distances.
5. **Distance between lines is its own tool**, not a mode of Distance.
6. **Point-to-line distance and surface area wait.**

## Areas of concern

- **A vertex angle changes meaning as a point leaves its plane.** A planar reading of 300° becomes 60° at the first hair of height and returns with the point. Honest, and visible.
- **The dihedral marker's place** is derived from the planes' anchors, not chosen. For two planes whose patches are far from their common line it can sit away from both.
- **The signs of a dihedral survive only while the planes are not parallel.** Dragged through parallel, the wedge that comes back is the one the signs name, which need not be the one that went in.
- **Losing adapters in three tools** (decision 2) is a behaviour change inside milestone 2's active plane, though not in a planar document.
- **Every `angle!` and `anchor!`** in the presentation layer is a crash if an object with no planar value reaches it. Milestone 2 met the same with `position!`.
- **A witness between nearly parallel lines** runs off screen, and its label with it.
- **Label offsets** for a measurement are stored against its anchor. A measurement that moves between a planar anchor and a space one (a lifted end) must keep its text near the same place.
- **The milestone is three stages**, each shippable: angles and the fixture; distances; area and volume.

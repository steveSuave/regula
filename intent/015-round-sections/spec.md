# Spec: a plane cuts a cone and a cylinder

Written 2026-12-25 from [intent](intent.md) · Status: approved 2026-12-25 with the [plan](plan.md)

## Requirements

**The section**

1. **The Section tool cuts a cone and a cylinder**, by a tap on the plane and a tap on the solid in either order. With the solid held, a tap on bare ground while the base plane is active cuts it by the base plane, as for a sphere. The Intersection tool, given a plane and one of these solids, builds the same object. The same cut twice is refused, and so is a cut by the plane the solid's own base circle is drawn in: that circle is there already.
2. **The section is one object on the cutting plane's sheet**, a region: its curved edges and its straight ones, filled at a section polygon's 35%. A tap on any edge selects it; it is styled, hidden and deleted as one.
3. **It is the plane's cut of the solid, whatever the plane does**: whole circle or ellipse; a piece of an ellipse, a parabola or a hyperbola closed by a chord; an ellipse cut straight on two sides; a triangle; a parallelogram. Right and oblique solids alike.
4. **It exists exactly while the plane goes into the solid.** A plane that misses it, or touches it at a point or along a line, has no section, and gets it back on return.
5. **It is named for what it is now**, in the inspector and the object tree: "Section: ellipse", "Section: parabola, cut by the base", "Section: ellipse, cut by both ends", "Section: triangle", "Section (none)".
6. **Area is exact**, in the Area tool and in a text's `area`. Nothing reads its length: `len`, `radius` and the Distance tool do not take it.

**Building on it**

7. **A point can be glued to its curved edge**, slides along it, stops at its ends, and stays on it while the figure is dragged. A triangle or a parallelogram has no curved edge and takes no point.
8. **Its curve meets lines and curves of its plane, and takes tangents and polars**, as other conics do.

**A line**

9. **The Intersection tool gives a line's two meets with a cone or a cylinder**, each a point: the one nearer the tap first, the other on a second use. They are where the line enters and leaves the solid, on the side or on a flat end.

**Standing**

10. **It is dashed where a solid hides it**, its own solid included, by the rule that is there.
11. **Phone first**: taps only, as above.
12. **Nothing else moves.** Documents with no such section or meet paint, hit-test, drag and save as on `main`: goldens and bytes identical. Format version 4 stays; an older reader refuses the new types.

## Design

### One value, swept by the base circle's own angle (`round_section.dart`, space kernel)

Every point of a cone's or a cylinder's side is on one line of the side, and that line is named by the angle θ of its foot on the base circle. A plane meets that line in one point. So θ, the base circle's polar angle, sweeps the section's curve, and everything is read off that:

| | The point at θ | It is on the solid when |
|---|---|---|
| Cylinder | foot(θ) + λ(θ) · rise, with λ = α cos θ + β sin θ + γ | 0 ≤ λ ≤ 1 |
| Cone | apex + (foot(θ) − apex) / g(θ), with g = α cos θ + β sin θ + γ | g ≥ 1 |

- **The ends are closed forms**: one cosine against a number, so no arc, one, two, or the whole turn. An end is computed as a point of the end's rim, so it is on the rim and not near it.
- **One curve, no cases.** Ellipse, parabola and hyperbola are not told apart anywhere in the geometry; only the name asks. The other half of a double cone has g < 0 and never enters.
- **`RoundCut`** is the value: the arcs as stretches of θ, the loop of edges, and what it is called. A curved edge is held as rational quadratic pieces (two ends, a control point, a positive weight), which a cone's or a cylinder's projection of a circular arc is exactly. A piece splits at its farthest point from its chord, so it is drawn to any flatness with exact points.
- **Area** is the polygon of the edges' ends plus, for each piece, its control triangle's area times one function of its weight. That function is smooth through the parabola, where its two closed forms are 0/0 and a series stands in.
- **The two straight cases** are where θ stops naming points: a plane through the apex (every line of the side meets it at the apex but two), and a plane along a cylinder's axis direction (every line of the side is parallel to it but two). There the loop is the corners: three, or four.

The [harness](harness/round_section_check.py.txt) (`python3`, about 3 seconds) checked this before any Dart: both curved acceptance fixtures to 15 digits, 60 random sections of oblique solids against a grid count to within 0.05%, and every curve point on the plane and on the side to 1e-13.

**What counts as exact.** A plane built through the apex passes it only to the last bit, and a plane on three rim points is in the base only to the last bit. Four questions are therefore asked at rounding scale (`sectionMergeEpsilon`, 1e-12 of the coordinates' extent), as `sectionLoops` asks its own: is the plane through the apex, along the axis direction, in an end, or only touching. The name's circle and parabola are asked the same way. It is a statement about arithmetic: a plane a millionth off the apex gives a very sharp hyperbola, and says so.

### The object (`RoundSection`)

`RoundSection(plane?, solid)` is a **`GeoCircle`** on the plane's sheet, the family every conic-valued kind is in.

- **`conic`** is the plane's cut of the whole cone or cylinder, as a conic of the plane's coordinates. It is real and there for every plane while the solid is not flat, a line pair in the straight cases. A line of the plane keeps its two meets with it when the plane leaves the solid, as with a sphere's section.
- **`circle` is always null**, also when the section is a circle. Every reader of `circle` takes the whole turn, and a section can be a circle with a side cut off. It would also change what a glued point's number means at the moment the plane comes level.
- **`isDefined`** is "there is a cut", not the conic's class.
- **Its meets are its conic's**, so a crossing can lie past the straight edge. That is what an arc, a sector and a segment do today.

### A host that brings its own parameter

`PointOnObject` measures a circle by its polar angle and any other conic by `ConicShape`'s pencil angle. The pencil angle runs over the whole conic, both branches, knows nothing of ends, and has frames that switch during a drag. A section has a better number: **θ**. It is one real parameter, as the invariant says, needs no frame, and means the same line of the solid's side before and after a drag.

`GeoCircle` gains one nullable member, `sweep`, null for every kind there is. It answers four questions: the point at θ (also at complex θ, for a drag's detour), the θ nearest a tap, the clamp into the drawn arcs, and the arc a θ is on. Five places ask it before the two they know: `PointOnObject` (near, recompute), the slide and the frame tracker in `drag_session.dart`, the detour in `construction.dart`, and the locus sweep. With two arcs, a point stays on the arc nearest its angle, and a locus driven by it sweeps that arc.

When the plane comes through the apex the curved edge is gone and the point with it; the number is kept, and the point is back when the curve is.

### A line's meets (`LineSolidIntersectionPoint`)

The sibling of `LineSphereIntersectionPoint`, with its branch rule: 0 is the first along the line's own direction, 1 the second. The line's stretch inside comes from a new `DiscSolidShape.meetLine`, measured from the foot of the solid's centre so that a far parameter origin costs no digits. `span`, which the hidden ink reads, is not touched.

- **A line that lies in the surface**, along a line of the side or across an end, meets the solid at the two ends of its stretch there. That is a common line (the apex to a rim point), and rounding alone would otherwise decide it.
- **A line that only touches** has no meet.
- It lies in every plane its line lies in (`liesIn`).

### Presentation

- **One polyline serves everything**: the fill, the stroke, the halo, the tap, the label's obstacles, the marquee. The pieces are split to a tenth of a pixel on screen. No conic call of the rasterizer is used.
- **Hidden ink** takes the curved edges as curves known at every parameter, so they are decided at exact points as an equator is, and the straight edges as strokes.
- **A tap** reaches the edges, not the inside: as for a filled circle and a circle segment. It ranks as a curve.
- **Fit, a plane's patch and the label** read the drawn edges, never the whole conic. The tree puts it under Conics.

### Sites that would go wrong silently

`RoundSection` compiles wherever `GeoCircle` does. These would take it for its whole conic, and each gets an arm and a test:

| Site | Without an arm |
|---|---|
| `text_evaluator` (`area`, `len`, `radius`), `LengthMeasurement`, `AreaMeasurement` | A circle with a side cut off reads as a whole one |
| Painter, screen ink, hit test, marquee, curve ink | Ink outside the solid |
| `fit_viewport`, `plane_patch`, `label_anchor` | Frames an ellipse that is mostly not there, or nothing |
| `resolvePoint` | `PointOnObject.near` throws on a triangle |
| Distance tool | An undefined length, silently |
| `hasFill`, `isCircleByConstruction` (prover) | No fill row; a section taken for a circle |

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first | The tools are the taps that exist. Widget tests with touch at phone size, and a look |
| The figure never lies: no ink outside the solid | Every edge is on the solid by construction; the conic is never drawn |
| No band between shapes | The geometry has no classes. The name's exact cases are at rounding scale |
| Oblique as truly as right | `rise` is any vector throughout; every random solid in the harness leans |
| 2D costs nothing | The new member is null for every other kind; goldens and saved bytes identical |
| Existing files unchanged; an older build refuses | New `type` values, version 4, fixtures untouched |
| `lib/domain/` free of Flutter; one command; tested API | Kernel, kinds and tools are pure Dart; one `AddObjectCommand` each; a browser case for the fill and the dashes |

## Decisions taken at approval (2026-12-25)

1. **`circle` stays null for a circular section.** The cost: a level section cannot be the base of another cone or cylinder. Its centre, tangents and area all work.
2. **Crossings are with the whole conic**, as for an arc, and can fall past a straight edge.
3. **A glued point's number is the base circle's angle.**
4. **Taps reach the edges, not the filled inside.** A section *polygon* does take a tap inside, but it ranks below curves; a curve that did would glue points from the middle of the region to its rim.
5. **A tap on a straight edge with a point tool glues nothing** unless the curved edge is in reach too, and falls through to a free point in the plane, as on a sector's radius.

## Areas of concern

- **The new parameter reaches the drag engine.** A slide, a drag of the plane, a detour and a locus each have their own path. They are tested at session level, through the commands, not only at the object.
- **Two arcs.** When a cylinder's cut goes from two arcs to one and back, a point must end on the arc it began on.
- **Near-straight cases.** A sharp hyperbola has nearly all of its length in a sliver of θ. Drawing splits by flatness and not by θ; hidden ink steps by θ and needs steps even in length.
- **The base plane's tap.** A cone stands on the base plane more often than not, so the refusal in requirement 1 is what an accidental ground tap meets.

## Not in this spec

What the intent leaves out; and a tap that chooses a straight edge as a line of its own (for a triangle, the apex and two rim points already draw it).

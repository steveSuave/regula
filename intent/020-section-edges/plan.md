# Plan: a section is something to build on

Written 2026-12-30 from [spec](spec.md) · Status: approved 2026-12-30, with the spec's five decisions · Branch: `intent-020-section-edges`

Three stages. Each ends green on the full gate, with a look, and merges to `main`.

- **Stage A — corners and sides.** The cut's names, `SectionCorner`, the tap, for flat and round sections.
- **Stage B — perimeter.**
- **Stage C — several pieces.**

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/section.dart` | `sectionCut`: loops of named corners and sides; `sectionLoops` over it | A |
| `lib/domain/projective/space/round_section.dart` | a `RoundCut`'s corners and sides by name; then `CutArc.length` | A, B |
| `lib/domain/construction/objects/section_corner.dart` | new: `SectionCorner` and its name | A |
| `objects/section_polygon.dart`, `objects/round_section.dart` | `cornerAt(name)`, `sideEnds(side)`; then `perimeter`; then loops | A, B, C |
| `lib/domain/construction/space_incidence.dart` | a corner and a side lie in the section's plane and in the face | A |
| `lib/domain/tools/tool.dart`, `plane_scope.dart`, new `section_parts.dart` | `ToolInput.sectionPartUnder`; the step ahead of `adapt`; pending objects | A |
| `lib/presentation/canvas/geometry_canvas.dart`, `screen_figure.dart`, `canvas_hit_tester.dart`, `space_hit_tester.dart` | the part under a tap, in pixels; a round section's rank on a straight edge | A |
| `lib/application/persistence/construction_codec.dart` | `SectionCorner`; scaffolding ends left out when unused | A |
| `object_kind_label.dart`, `object_tree_panel.dart` | "Section corner"; then "Section: 2 pieces" | A, C |
| `objects/length_measurement.dart`, `text_evaluator.dart`, `lib/domain/tools/distance_tool.dart` | a section's perimeter | B |
| `lib/domain/construction/geo_object.dart` | `GeoPolygon.polygonLoops` | C |
| `objects/area_measurement.dart`, `text_evaluator.dart`, `geometry_painter.dart`, `screen_figure.dart`, both hit tests, `fit_viewport.dart`, `plane_patch.dart`, `label_anchor.dart` | loops | C |
| `README.md`, `docs/DECISIONS.md` | the sections bullet; a section "A section's corners are named by the solid", and "One loop or nothing" replaced in stage C | A, B, C |

## Order of work

**Stage A**

1. **The cut's names.** `sectionCut` and the round cut's named corners and sides. Tests: `sectionLoops` equal to the bit to its old self on seeded random prisms, pyramids and planes (the old body kept in the test as the oracle); every corner on its named edge and every side in its named face; a plane through a vertex of the solid from both sides, exact, at 1e-15 and at 1e-6; a rim's order through a turn of the plane, and gone before it flips; a triangle's and a parallelogram's side lines.
2. **`SectionCorner`, saved.** The kind, its three names, the codec, the label, the tree, `liesIn`. Tests: defined exactly while its place is cut; the cube's plane dragged from triangle to hexagon and back with a corner on each edge it meets, each ending at a vertex and none moving to another edge; a side's two ends through the same drag, alive throughout; a non-convex face with two stretches gives no side; the round trip; an older reader's refusal is the unknown type; unused ends are not written.
3. **The tap.** `sectionPartUnder`, the step in `PlaneScope`, the round section's rank. Tests at tool and command level: a corner by Point, Segment, Midpoint and Distance; a side by Perpendicular, Angle and the Point tool's glue; one command each, undone whole; the second tap reuses; an existing point at the corner wins; a reset tool leaves nothing pending; Area, Section and Surface area with a side under the tap still get what they got; a section on another sheet, to a planar tool through an adapter and to a tool of space as it is. This step begins by listing here every tool that reads only the top hit, and what each does with a side on top.
4. **On the canvas.** Widget tests at 1280×800 with a mouse and 400×800 by touch, in plan and with the camera tilted: a corner of the cube's hexagon, a side, a cone's triangle side, a cylinder's chord. No golden moves; one new golden, `section_corners_light`.
5. **Stage A closes.** Fixtures `test/space_fixtures/cube_hexagon.rgl` (six sides, each a√2⁄2) and `cone_axial_section.rgl` (two sides equal to the slant height), README, DECISIONS, the look, the gate, merge.

**Stage B**

6. **Arc length and the measurement.** `CutArc.length`, `LengthMeasurement`, the text function, the Distance tool. Tests: a circular section against 2πr and an arc of it against r·sweep to 1e-13; an ellipse against the complete elliptic integral by the arithmetic–geometric mean, written in the test; a parabola's arc against its closed form; a sharp hyperbola against a polyline refined until it stops moving; the hexagon's 3a√2; undefined with the section, and back; the round trip; Distance's first tap, mouse and touch.
7. **Stage B closes.** The fixtures gain their perimeters, README, DECISIONS, the look, the gate, merge.

**Stage C**

8. **Loops in the domain.** `polygonLoops`, `SectionPolygon`, area, perimeter, the label. This step begins by reading the thirteen files that read `polygonVertices` and writing here which need nothing. Tests: the U prism across both arms, two rectangles and one area; the plane dragged down past the arms, two pieces to one and back, with the area continuous through the join; loops apart on seeded random prisms and pyramids over non-convex bases; every other polygon's `polygonLoops` is its one loop.
9. **Loops in the picture.** Painter, screen ink, hit tests, fit, patch, label. Tests: each piece filled and stroked, dashed behind the solid, picked inside either; the marquee takes it only when it holds both; a browser case for the fill. New golden `section_pieces_light`; no other moves.
10. **Stage C closes.** Fixture `u_prism_section.rgl`, README, DECISIONS, the look, the gate, merge; status and candidates in `intent/README.md`.

Commits are one a step, or two where a step has a domain and a presentation half. Nothing reaches a user before step 3.

## Risks

| Risk | What is done about it |
|---|---|
| The tap step changes what an existing tool does on a section | It only adds hits ahead of the section; step 3's list of top-hit readers, each with a test |
| `sectionLoops` moves by a bit and a golden or an area with it | The old body is the oracle in step 1; existing section tests pass unedited |
| A corner's name survives where it should not, and a point jumps | The vertex-passage tests from both sides, and a session-level drag (memory: engine tests miss the command path) |
| A reader of `polygonVertices` is missed and a section in pieces crashes it (`!`) | Step 8's reading of all thirteen; `polygonVertices` is null for pieces, so every `!` site is found by a test that paints, hits and fits the U prism |
| Pending objects leak between tools | `PlaneScope.reset` clears them already; tested with a tool switched mid-input |
| Arc length is slow in a drag | Measured on the round fixture beside a recompute's 3 µs and written here; cached with the cut |

## Proof

- **The gate**, at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**, release build in headless Chrome, at 1280 with a mouse and 400×800 with touch: the cube cut to a hexagon, a corner taken by Segment and a side by Perpendicular; the plane dragged to a pentagon, with the corner gone and the side still there; a cone's triangle with its three sides measured; a perimeter; the U prism in two pieces, joined by a drag. What was not seen is written down.

## Progress and gotchas

- **Step 1, the cut's names.** `sectionCut` returns `SectionLoop`s (corners with every edge that merged into them, and the face of each side); `sectionLoops` is its projection. The old body is kept word for word in `test/domain/projective/space/section_loops_oracle.dart`, and 2000 random prisms and pyramids over star-shaped bases agree with it to the bit. A `CutChord` carries its `side`, and `RoundCut.rimCorner` and `sideEnds` answer by name.
  - **A rim's order is a sign, not a cross product.** The height of the rim over the plane is a cosine about the cutter's `crest`, so corner 0 is where the rim climbs over the plane going counter-clockwise in the base's axes: the sign of one sine. It is the spec's rule up to a fixed sense, with nothing to normalize. Held through a full turn of the plane on 40 random cones and cylinders.
  - Random convex-ish bases almost never cut in pieces: the bases are stars with every other corner pulled in, or the sweep would not test several loops.
- **Step 2, `SectionCorner`, saved.** The kind and `SectionCornerName` (`edge`, `rim`, `sideEnd`), the interface `SectionParts` that both section kinds implement (`cornerAt`, `corners`, `straightSides`), the codec (`place` and `at`), the label, `liesIn`. 14 tests: the cube's plane slid from triangle to hexagon and back with a corner on each of the twelve edges and a side in each of the six faces; the L prism's base crossed twice; a cone's triangle with both lines of the side at the slant height; the round trip.
  - **A side's two ends are ordered by the face's own loop** (`plane normal × the face's vector area`), which is fixed for the solid's lifetime.
  - **Moved to step 8**: a face crossed twice *in two pieces*. While a section in pieces is undefined it has no parts at all. The same face crossed twice by one loop is tested now (the L prism under a slanted plane: nine sides, seven of them nameable).
  - The tree needed nothing: a corner is a `GeoPoint` and lands under Points, and a side's end is `isInternal` and is skipped.

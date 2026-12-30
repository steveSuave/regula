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
| `lib/domain/tools/plane_scope.dart`, `point_resolution.dart`, new `section_parts.dart` | the offered parts; their adoption ahead of `adapt`; pending objects; an offered corner is a new point | A |
| `lib/presentation/canvas/geometry_canvas.dart`, `canvas_hit_tester.dart`, `space_hit_tester.dart` | the offers tested beside the figure; a round section's rank on a straight edge | A |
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
- **Steps 3 and 4 together, the tap.** `offeredSectionParts` builds the corners and sides that are not objects yet; the canvas hit-tests them beside the figure for a tool that builds; `PlaneScope` adopts the ones in the hits and `commit` adds what was built on. 11 tests at tool and command level (`section_parts_test.dart`) and 8 on the canvas at 1280×800 with a mouse and 400×800 by touch, turned and in plan (`section_parts_flow_test.dart`).
  - **The plan's `ToolInput.sectionPartUnder` was built and taken out again.** The scope asked the canvas for the part under the tap and put a side just ahead of its section, behind every other line. In the default 3D view an edge of the cube lies over one side of the hexagon on screen, and that side could not be taken. Offers that are hit-tested rank by distance and depth like anything else. The spec's section on the tap is rewritten.
  - **A point of the figure in reach keeps the tap even when the corner is nearer.** Seen from above, the corners on a cube's upright edges are under the cube's own corners, and by touch (16 px) a corner 20 px from a vertex is not reachable either. Zooming in is the answer, as for two points that close.
  - **An edge of the solid nearer the viewer than a side takes the tap there**, by the hit test's own depth rule. With the section's plane active a planar tool then refuses it as not in the plane.
  - **The Point tool takes an offered corner whatever plane is active.** Without it the commonest gesture, Point on a corner, was refused from the base plane. A tool of space takes a side from anywhere. (For the Point tool on a side see step 5: this step left it needing the side's plane active.)
  - **Top-hit readers, gone through.** Area, Section, Surface area and Volume read all the hits and get what they got. Distance takes a side as a line to glue to (step 6 gives the first tap on a section its perimeter). Intersection reads what is on top, and with a side there meets the side. Transform takes the side where it took the polygon, as it does on an ordinary polygon's edge. Tangent and Polar took a round section from a tap on its straight edge and now want its curve.
  - **`commit` no longer adds twice** what the command adds itself: an offered corner taken as the tool's own new point is both pending and in the command.
  - **One existing test changed**, `round_section_flow_test`: a Point-tool tap on a parabola's chord made a free point of the plane (intent 015, decision 5) and now makes a point on that chord. The spec's requirement 2 replaces that decision.
  - The gate: 5086 in the VM, 47 in the browser, 45 goldens unmoved. The golden `section_corners_light` goes with the fixture in step 5.
- **Step 5, stage A closed.** Fixtures `cube_hexagon.rgl` (six corners, six sides of 60√2, held through the cube made half again as large) and `cone_axial_section.rgl` (both lines of the side at 80√5, and at 100 with the apex lowered; the chord the diameter), each what its builder in `test/kitchen_sink.dart` builds and both in the codec's sweep. The golden `section_corners_light`, at a rotation of 0.55: at the usual −π⁄6 the camera looks nearly along this plane and the hexagon is a sliver. README and DECISIONS §"A section's corners are named by the solid".
  - **The look found requirement 2 unmet, and it is met now.** From the base plane the Point tool on a side said "That is not in the base plane", and the base plane is what is active in a figure someone has just cut. The scope now lets a section's side through to the Point tool from any plane, and `resolvePoint` glues to a line of another sheet by reading the place along it off the screen (`spaceParameterOn`, as for a line of space) and taking it into the line's own sheet. Only a section's side arrives that way; any other line of another plane is refused as before. Such a line takes no part in the meet rung.
  - **The look**, release wasm build in headless Chrome, at 1280×800 with a mouse and 400×800 with touch events, the cube's hexagon in the 3D view with the base plane active: Segment on two corners made both corners and the segment; Point on a corner made the corner; Point on two sides made each side, its ends and a point on it where the tap was. **Not seen**: the plane dragged to a pentagon, a cone's triangle, and a slide of a glued point along a side; the first two are held by tests at the session and fixture level, the third by the ordinary glued-point drag. This is not a phone; touch feel is for a real device.
  - The plan's fixture test "pulled to a pentagon" is in `section_corner_test.dart` (the plane slid through every shape); the fixture's own behaviour test is the resize.
  - The gate: 5101 in the VM, 47 in the browser, 46 goldens with one new and none moved; wasm build clean.
- **Step 6, the perimeter.** `ConicPiece.length` (eight-point Gauss–Legendre on halves), `CutArc.length`, `RoundCut.perimeter`; `LengthMeasurement` takes a `SectionPolygon` and reads a `RoundSection`; `perimeter(s)` in a text takes a round section (a section polygon already answered as a polygon); the Distance tool's first tap; the label "Perimeter". Tests: seven in the kernel against closed forms and independent integrals, six at the object level, two on the canvas for each of mouse and touch.
  - **My reference was wrong, not the kernel**: the test's arithmetic–geometric mean divided the starting a² by the converged mean after overwriting a. Worth knowing when a 1e-12 check fails by 60%.
  - **The Distance tool reads every hit for a section polygon.** Inside a section the top hit is as often a face of the solid or the plane's patch. A curve on top is taken first, and a point or a line on top keeps the tap a point.
  - **Two existing tests changed**, both asserting intent 015's "a section reads no length": `round_section_test.dart` ("nothing reads a length") now expects half a circle and its diameter, and `round_solid_tool_test.dart` expects the first Distance tap on the curved edge to commit the perimeter and a tap after a point to glue as before.
  - No dedupe was added: a second first-tap makes a second reading, as it does on a circle.
  - Timing, VM: a section's recompute 0.7 to 1.2 µs, with its perimeter 2.5 to 3.0 µs.
- **Step 7, stage B closed.** Both fixtures carry `around`, their perimeter (360√2; the diameter and twice the slant height), the files rewritten from their builders and the golden `section_corners_light` regenerated with the new label; README and DECISIONS §"A section has a perimeter, and a conic's arc is integrated".
  - **The look**, release wasm build in headless Chrome: at 1280×800 with a mouse the Distance tool tapped inside the hexagon read 509.12, hanging from a corner, and then two corners read 146.97, the short diagonal; at 400×800 by touch the tap inside made the one measurement. **Not seen**: a round section's perimeter on screen (held at tool level and by the kernel's checks), and a text's `perimeter(s)`.
  - The gate: 5118 in the VM, 47 in the browser, 46 goldens with only this intent's own regenerated; wasm build clean. Stage A's push ran CI, Benchmarks and Deploy green.
- **Step 8, loops in the domain.** `GeoPolygon.polygonLoops`; `SectionPolygon` holds every loop, is defined while there is one, and answers `polygonVertices` only for one; `pieceCount`; area, perimeter and the two text functions sum; the label. Six tests in `section_pieces_test.dart`, with the test step 2 deferred (a face crossed by two pieces names no side).
  - **The readers of `polygonVertices`, gone through.** Changed to loops: `area_measurement`, `length_measurement`, `text_evaluator`, `plane_scope` and `angle_tool` (both ask "is this a loop of space", which is now "has it no loop in its sheet"), `plane_patch`, `fit_viewport`, `label_anchor`, `screen_figure` (`drawnInSpace` and the flat ink), `geometry_painter`, `canvas_hit_tester`. Need nothing: `polygon.dart` (its own one loop), `geo_object.dart` (the default), and every reader of `spaceVertices`, which is null for a section in pieces and was never how a section is drawn.
  - **`drawnInSpace` was the one that would have gone wrong silently**: it asked `polygonVertices == null`, and a section in pieces would have been sent to the space painter, which has nothing for it.
  - No existing test asserted that a section in pieces is undefined, so none changed.
  - The spec's "Section: 2 pieces" is "Section (2 pieces)", beside the "Section (6 sides)" the app already says.
  - **Continuity needs a slanted plane.** A plane parallel to the notch's floor gains the whole bar at once; the fixture's plane is aslant so that the join starts with no width, and the test checks the area on both sides of it.
- **Step 9, loops in the picture.** One path with a contour to each piece; the screen ink's `moreFills` beside `fill`; the space hit tester's tap and box. Eight tests in `section_pieces_test.dart` (presentation) and two pixel tests run by the VM and by the browser gate (`section_pieces_pixels.dart`). Golden `section_pieces_light`.
  - **The planar hit tester never meets a section** (no plane's sheet is the base sheet). It reads loops all the same and is tested with a two-square region made in the test.
  - A `Prism` built by hand has no edges; the fixture builds its prism as the Prism tool does, or the golden shows two patches in a tint.
- **Step 10, stage C closed.** Fixture `u_prism_section.rgl` (two pieces, one area, one perimeter; lowered, one piece of eight sides), in the codec's sweep; README; DECISIONS §"A section in several pieces is one object", and the old "one loop or nothing" sentence now points there.
  - **The look**, release wasm build in headless Chrome at 1280×800 with a mouse: the U prism with both pieces filled and outlined, dashed behind the prism, and the Distance tool tapped inside one piece read 642.49, the perimeter of both. **Not seen**: at 400×800 by touch the tap inside a piece started a point instead, because at that size a finger's reach (16 px) finds a hidden edge of the prism first, and a line on top keeps the tap a point. That is the rule and not a fault of pieces, but it means the perimeter of a small section is hard to ask for by touch without zooming in. Also not seen: the pieces joined by a drag on screen (held by the fixture test), and a selection's halo on both pieces.
  - The gate: 5140 in the VM, 49 in the browser, 47 goldens with one new and none moved; wasm build clean; `git diff main --stat -- test/fixtures test/v1_oracle` empty.

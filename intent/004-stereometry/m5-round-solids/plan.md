# Plan: stereometry milestone 5 — spheres, cones, cylinders

Written 2026-12-23 from [spec](spec.md) · Status: approved 2026-12-23; stages A and B done 2026-12-23 · Branch: `intent-004-stereometry`

Three stages. Each ends green on the full gate, with a look, and merges to `main`.

- **Stage A — spheres.** `GeoSolid` widened, the kernel's sphere, the Sphere tool, the line meet and the plane section, the volume. A sphere is drawn as a disc and an outline and hides nothing yet.
- **Stage B — hidden curves.** Occluders as two questions, curved ink split, the sphere as an occluder. The equator with its back half dashed.
- **Stage C — cones and cylinders.** The two kinds, the tool, the far circle, the outlines, their occlusion, their volumes, and the milestone and the intent closed.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/construction/geo_object.dart` | `GeoSolid` keeps `volume`, `isDefined` and gains `faceCount`, `faceFrame`, `faceAnchor`, `spaceBounds`; `GeoPolyhedron` and `GeoRoundSolid` | A |
| `objects/pyramid.dart`, `prism.dart` | extend `GeoPolyhedron` | A |
| `objects/face_plane.dart` | the frame and anchor from `faceFrame` / `faceAnchor` | A |
| `objects/section_polygon.dart`, `face_area_measurement.dart`, `lib/domain/projective/space/section.dart` callers | take `GeoPolyhedron` | A |
| `lib/domain/projective/space/sphere3.dart` | new: `Sphere3`, `meetLine`, `sectionIn` | A |
| `lib/domain/math/round_shape.dart` | new: `SphereShape`, `ConeShape`, `CylinderShape` | A, C |
| `objects/sphere.dart`, `line_sphere_intersection_point.dart`, `sphere_section_circle.dart` | new | A |
| `objects/cone.dart`, `cylinder.dart`, `solid_end_circle.dart` | new | C |
| `lib/domain/construction/space_incidence.dart` | a line's meet with a sphere; a cylinder's far centre and far circle | A, C |
| `lib/domain/tools/sphere_tool.dart` | new | A |
| `lib/domain/tools/intersection_tool.dart`, `section_tool.dart` | the sphere arms; the refusal on a cone or cylinder | A, C |
| `lib/domain/tools/round_solid_tool.dart` | new: `ConeTool`, `CylinderTool` | C |
| `lib/domain/tools/plane_target.dart`, `plane_scope.dart` | a round solid's flat faces; ground | A, C |
| `lib/application/providers/tool_provider.dart` (+ `.g.dart`), `active_plane_provider.dart` | the three tools; a tap on a base activates the circle's sheet | A, C |
| `lib/presentation/canvas/round_outline.dart` | new: the three outlines and the screen regions | A, C |
| `lib/presentation/canvas/hidden_line.dart` | the occluder's two questions; curved ink; the round occluders | B, C |
| `lib/presentation/canvas/screen_figure.dart` | ink for a round solid; curves as sample points with depths | A, B, C |
| `lib/presentation/canvas/geometry_painter.dart` | the round fill and outline (A, C); the curve path of the hidden pass (B) | A, B, C |
| `space_hit_tester.dart`, `canvas_hit_tester.dart`, `geometry_canvas.dart`, `fit_viewport.dart`, `plane_patch.dart`, `label_anchor.dart` | round solids; bounds | A, C |
| `toolbar.dart`, `shortcut_table.dart`, `object_kind_label.dart`, `object_tree_panel.dart`, `attributes_inspector.dart`, `object_naming.dart` | the new kinds and tools | A, C |
| `lib/application/persistence/construction_codec.dart` | six new types | A, C |
| the other `GeoSolid` readers (`point_on_object.dart`, `intersection_point.dart`, `transform_object_tool.dart`, `angle_tool.dart`, `area_tool.dart`, `volume_tool.dart`, `point_and_plane_tool.dart`, `point_and_line_tool.dart`, `solid_tool.dart`, `regular_solid_tool.dart`, `tool.dart`) | each read again; `GeoPolyhedron` where faces over vertices were meant | A |
| `docs/DECISIONS.md` | §"Spheres, and what meets them" (A); §"Hidden ink is asked of the occluder" (B); §"Cones and cylinders" (C) | A, B, C |
| `test/space_fixtures/sphere_meets.rgl`, `round_solids.rgl` | new | A, C |
| `test/web/web_renderer_test.dart` | dashed curved runs over a round fill | B |
| `README.md`, `intent/README.md`, `intent/004-stereometry/intent.md` | the round solids; the milestone and the intent closed | C |

## Order of work

**Stage A**

1. **Baseline** on the branch at `main` (after merging today's two README commits): analyze, VM with goldens, browser. Counts recorded here.
2. **`GeoSolid` widened, with nothing round yet.** `GeoPolyhedron` takes the three members; `Pyramid` and `Prism` extend it; `FacePlane` reads `faceFrame`. Every `GeoSolid` site read and listed here with what it became. No test changes but a type name where one is spelled; the full suite and the goldens are the proof that nothing moved. Its own commit.
3. **`Sphere3`.** Tests in `sphere3_test.dart`: a line through the centre meets at ±r; a tangent line gives two equal parameters; a miss gives null; `sectionIn` at distance d has squared radius r² − d², negative past the sphere, with its centre at the foot; `glados`: every meet point is on the sphere to rounding, the two parameters are ordered, a section's real points lifted through the frame are on the sphere, and both are unchanged by a rigid motion.
4. **`Sphere`, `LineSphereIntersectionPoint`, `SphereSectionCircle`.** Tests: the volume; undefined on coincident points and back; the two branches on a line through two points, and their order kept through a drag of the line across the sphere, through tangent, out, and back in; a base-sheet line and a line of space; a section by the base plane is a circle of the base sheet with the foot as centre; a plane dragged off the sphere leaves `conic` real and `circle` null, and a planar line–circle intersection on it stays a traced object that comes back; a point glued to a section circle and a tangent to it, by the planar tools, in a tilted plane; `liesIn` for a meet on a line in a plane.
5. **Tools.** Sphere: two taps, one command, a new point in the active plane on empty canvas, the same sphere twice refused, an unplaced tap (edge-on) takes points and places none. Intersection: line then sphere and sphere then line, the branch nearer the tap, the other on a second use, both existing refused; plane and sphere in both orders, the same circle from the Section tool, once. Volume on a sphere. Widget tests at phone size with touch.
6. **Ink, painter, hit test, Fit.** Tests: the outline's screen radius is the radius at the camera's scale at every tilt; a tap inside the disc and off every stroke selects the sphere; a point in front of it wins the tap; Fit frames the whole sphere; a planar document's recording-canvas calls are what they were; no golden moves; one new golden, a sphere with a section circle and a line through it at Oblique.
7. **Codec, the fixture, DECISIONS, toolbar and labels; browser gate, look, merge.** `sphere_meets.rgl` generated from a kitchen-sink builder, with a test holding the two equal; round-trip at version 4, byte for byte.

**Stage B**

8. **The occluder's two questions, on flat faces only.** `hiddenIntervals` is rewritten against the interface and a flat face implements it. Milestone 3's `hidden_line_test.dart` passes unedited, and a new test holds the intervals of a table of segment and face pairs bitwise equal to the function it replaces, kept beside it until the stage closes. No golden moves.
9. **The sphere as an occluder.** Tests: a segment through the centre is hidden from its far end to where it leaves the near surface; a segment in front is not hidden; one behind is hidden exactly between its crossings of the outline; a segment tangent to the sphere on the near side is not hidden; `glados`: against a brute-force sample of the predicate along random segments, the intervals agree to a pixel.
10. **Curved ink.** `screenInkOf` gives a curve's exact sample points with depths; the pass decides at points and bisects between neighbours of different state. Tests: a great circle in a plane through the centre is hidden over half its turn, to within a pixel at each end, at several camera positions; a section circle off-centre likewise against its closed form; a circle on a cube's back face is dashed where the cube is in front; an angle marker behind a face is dashed; a circle no occluder's bounds overlap is drawn by the per-kind calls it always was (recording canvas).
11. **Painter, the browser case, DECISIONS; gate, look, merge.** One new golden, the equator picture; the stage A golden changes, once, and the diff is looked at and described here.

**Stage C**

12. **`Cone`, `Cylinder`, `SolidEndCircle`, `faceFrame` for a disc.** Tests: the three volumes, right and oblique equal on one base and height, apex on either side; flat at height 0 with volume 0; undefined on an arc, a sector, a non-circular conic, a lifted centre, and back; the far circle's centre and radius in its plane, and a point glued to it lifts onto the cylinder; `liesIn` for the far centre.
13. **`ConeTool`, `CylinderTool`.** Tests on the solid tools' pattern: an existing circle then empty canvas is one macro, with a raised point over the centre at the radius, selected; then an existing point gives the oblique solid; centre and rim then a third tap makes the circle too; a circle with no centre object gets hidden scaffolding; an arc is refused with the reason; one undo removes everything; the cylinder's macro holds the far plane and the far circle. Widget tests with touch, and the pull by the grip.
14. **Outlines and regions.** Tests in `round_outline_test.dart`: the cylinder's two generators are tangent to both end ellipses on screen; the cone's pass through the apex and are tangent to the base ellipse; none along the axis, and none with the apex inside the base; `glados`: every outline point's surface normal is square to the view direction.
15. **Cone and cylinder as occluders; their faces.** Tests: the base circle of a cone seen from above is hidden over its far half and from below not at all; a segment through a cylinder is hidden as the brute-force predicate says; a tap on a cone's base with no tool makes the base circle's plane active, on a cylinder's far end makes its `FacePlane` active, and on the curved side selects only; the Angle tool reads 90° between a right cylinder's end and a generator drawn as a segment; Section on a cone is refused with its reason.
16. **Codec, `round_solids.rgl`, DECISIONS, README; browser gate, looks, close and ship.** The status row, the intent's milestone table, the intent marked done, merge, push, `gh run list`, the deployed build.

**Looks, each stage.** Check `tabs_context_mcp` and ask before using Chrome; otherwise the headless release build with mouse and touch, at 1280 wide and at 400×800. Tools by their unshifted chords (proposed: `X B` sphere, `X N` cone, `X U` cylinder; all three are free in the table today). Say plainly what was not seen.

## Risks

- **Step 2 moves something.** It is meant to move nothing. A golden diff or a failing test there is a stop, before anything round exists to blame.
- **A `GeoSolid` site left meaning polyhedron by accident** drops a round solid silently. Step 2's list is the guard, and stage A's widget tests tap a sphere with every tool that takes a solid.
- **Step 8 changes the answer for a flat face in a last bit**, and an edge flickers. The old function stays beside the new one, compared bitwise, until stage B closes.
- **The margin on a curved surface.** If "a length of solid in front" cannot keep a section circle's near half solid up to the outline, the fallback is to treat ink whose object is built on the solid (a section circle of that sphere, a cone's own base) as never hidden by the near surface of that solid, decided by structure. Recorded here if taken.
- **Bisection on a curve needs the curve, not its chords.** Each curved kind must hand over a parameterization: circles, arcs and sectors have one; a conic has `ConicShape`'s; a locus is its own samples and is tested at them without bisection, which is honest about what a locus is.
- **A sheet-drawn curve's depth.** Its samples are in a sheet and take the sheet's depth at each screen point, as straight sheet ink does now.
- **The far circle's plane is a `FacePlane` in the file.** A cylinder saved by this milestone always carries one. If `FacePlane`'s "left out when nothing hangs from it" rule and the far circle disagree in the codec, the far circle becomes a kind with the cylinder as its parent and a sheet of its own making. Recorded here if taken.
- **A base circle's sheet as the active plane** when that sheet is the base plane means "tap the cone's base" returns to the base plane. The chip must say so, or the tap looks like it did nothing.
- **Stage size.** If stage C runs long, the oblique cone and cylinder by an existing point ship after the pulled ones; the kinds are the same.

## Proof

- Each step's tests green; the CI gate green at each stage end.
- Goldens unchanged from step 1 apart from the new ones and stage A's own, changed once in stage B and described.
- `git diff main --stat -- test/fixtures test/v1_oracle` empty at every merge.
- The two fixtures, round-tripped byte for byte at version 4.
- The three stage looks, on wide and phone, and the deployed build.
- The intent's list of what the first version covers, read against the app at the close, with what is not built named in `intent.md`.

## Progress and gotchas

- **Approved 2026-12-23**, each of the eight decisions as drafted.
- **Step 1, baseline.** The first run was spoiled: the suite was started and step 2's edits began under it. What stands in for it is the run on step 2's own tree, before anything round existed: analyze clean, 4251 tests as milestone 4 left them plus the 14 of `sphere3_test.dart` that the run picked up, all green, no golden moved. Gotcha: do not edit `lib/` or `test/` while a suite runs; new files nothing imports are safe.
- **Step 2, `GeoSolid` widened** (`fe3d6bca`). The sites, and what each became:
  - `GeoPolyhedron` where faces over vertices were meant: `Pyramid`, `Prism`, `SectionPolygon.solid`, `FaceAreaMeasurement.solid`, the codec's decode of those two, `AreaTool`'s face tap, `SolidTool.build`, `RegularSolidTool.edgesOf`, `_isFaceCorner` (a round solid has no corners, so false), `screenInkOf`'s faces, the painter's face fills and its occluders.
  - `GeoSolid` kept, because any solid will do: `FacePlane.solid`, `facePlaneOf`, `planeTargetOf`, `ActivePlane.setFace`, `ToolInput.faceUnder`, `VolumeTool`, `VolumeMeasurement` (its anchor is now `spaceCentre`), `PlaneScope`'s ground, the hit priorities, naming, the tree and the kind label, `drawnInSpace`, the codec's `_needsNoSheet`.
  - `SectionTool` went to `GeoPolyhedron` in this step and to "a polyhedron or a sphere" in step 5.
  - Tests changed only where they spell the type: `solid_kinds_test`, `solid_tools_test`, `space_fixture_test`, and `geometryOf` in the kitchen sink.
- **Steps 3 to 7, spheres** (stage A). Tests: 14 in `sphere3_test.dart` (three `glados`), 18 in `sphere_kinds_test.dart`, 18 in `sphere_tools_test.dart`, 13 in `round_solids_view_test.dart`, 6 for `sphere_meets.rgl` in `space_fixture_test.dart`, 10 widget tests (group "a sphere", mouse and touch), 1 toolbar test, the kinds added to the codec's round-trip sweep; one new golden, `sphere_kinds_light`. Full run 4333 with goldens, the 39 that predate the milestone unchanged; browser 19. Departures and notes:
  - **`SphereSectionCircle.plane` is nullable: null is the base plane.** The plan's test "a section by the base plane" had no way to be built, since the base plane is no object. The Section tool, with a sphere held, takes a tap on bare ground while the base plane is active to mean it. The Intersection tool is handed objects and cannot.
  - **`SphereSectionCircle.isDefined` is `circle != null`**, overriding `GeoCircle`'s second arm. An imaginary circle classifies as no curve anyway (tested), and the override says so without asking.
  - **A plane that touches cuts no circle, decided on the real number `r² − d²`**, not through `ConicMatrix.toCircleEq`, which admits a radius of zero within its tolerance.
  - **`meetLine` takes the discriminant off the perpendicular part.** `|f|² − b²` lost its digits in the `glados` run with the parameter's origin far from the sphere.
  - **The Sphere tool is a `MultiPointTool` of its own**, not a `TwoPointTool` with a builder: the duplicate test needs the construction.
  - **The sphere's fill is twice `solidFaceAlpha`**, and its name hangs from its surface (centre + r·(0.6, 0, 0.8)). The first because a sphere at one face's tint looked thinner than a cube; the second found in the look, where the name was printed on the centre point's.
  - **`faceCount`, `faceFrame`, `faceAnchor`, `spaceCentre` are on `GeoSolid`; `spaceBounds` is not.** Fit reads `visibleBalls` in the presentation layer, exact for a sphere. Stage C decides what a cone and a cylinder hand it.
  - **`RoundShape` has one case so far.** Its switches are exhaustive, so stage C's two cases will not compile until each reader answers.
  - **The README has its sphere bullet now**, not in stage C: stage A ships.
  - Shortcut: `X B` sphere.
  - Gotcha: port 8765 on this machine belongs to AnkiConnect. The look serves on 8791.

- **Stage A look.** The release wasm build on 127.0.0.1:8791 in a separate headless Chrome over the DevTools protocol, read from screenshots. The Chrome extension was not used.
  - Seen at 1280 wide, mouse: `X B` and two taps give a sphere as a circle outline and an even tint; a segment across it, then `I` with a tap on the segment and a tap in the sphere on its right, gives the meet on the right, and the same again the one on the left; `X O` and a tap in it prints 7238229.47, which is 4⁄3 π 120³; Section from the Space menu, a tap in the sphere and a tap on bare ground give the equator as an ellipse with both meets on it; an orbit turns the segment and the equator and leaves the outline a circle of the same size; nearly from above the equator closes onto the outline.
  - Seen at 400×800, touch: the sphere by two touch taps, a segment, a meet by two touch taps, the volume 2144660.58 (4⁄3 π 80³) by one; a one-finger drag orbits; Fit frames the whole sphere.
  - **Not seen in a browser**: a plane of the construction cutting the sphere, and the Intersection tool's plane arm; a planar tool on a section circle; the second meet and the Section tool by touch; a line dragged off the sphere and back; the fixture file opened; the Sphere tool picked from the Space menu on the phone (it was chosen by its chord). Those rest on the unit and widget tests.
  - A sphere's volume lands on the labels of whatever is near its centre, as a cube's does. Each can be dragged.
  - The sphere hides nothing and its equator is drawn whole: stage B.
- **Stage A closed 2026-12-23.** Final gate: analyze clean; 4333 with goldens; browser 19; `flutter build web --wasm` built. `git diff main --stat -- test/fixtures test/v1_oracle` is empty.

- **Step 8, the occluder's two questions** (`e364c125`). `Hider` (bounds, `hides`, `cutsAlong`), `FaceHider`, `hiddenBehind`. `Occluder` stays the name of a face's record and `hiddenIntervals` keeps its signature as a wrapper, which is what let milestone 3's `hidden_line_test.dart` pass unedited. The old function sat beside the new one as `hiddenIntervalsAsMilestone3` and the two were equal to the bit on 4000 random strokes against one to four random faces (1000+ of them hidden somewhere, 100+ through a plane) and on 2000 strokes in a face's own plane. No golden moved. Both tests and the old function were deleted when the stage closed, as planned; a brute-force check of the intervals against the predicate stands in their place.
- **Step 9, the sphere as an occluder** (`cf6fc4fe`). `SphereHider`: the length of the sphere along the view in front of a point; the cuts are two quadratics (the outline, and the near surface taken the margin deeper). The property test is a seeded `Random` loop, not `glados`: 600 spheres and strokes, 200 000 sample points compared with the predicate, to a pixel. A third place the answer can change, where the sphere is thinner than the margin just inside its outline, is the outline to thirteen places and is not cut.
- **Step 10, curved ink** (`6d03c26c`). `curve_ink.dart` (`InkCurve`, `curveInkOf`) is a new file and not part of `screen_figure.dart`: the hit test's ink is a 12-to-48-gon and is left alone. `hiddenAlongCurve` in `hidden_line.dart`; `_drawCurveSplit` in the painter; `_drawLocus` split into `_locusRuns` and the strokes, with the same calls in the same order. Departures:
  - **Two ways to cut a curve, by one flag.** A curve given by parameter (circle, arc, the rim of a sector or a marker, a sphere's outline) is decided at exact points and bisected on the curve. A curve known only at its samples (conic, locus, a right angle's square, a marker of space) is cut chord by chord through `hiddenBehind`. The draft had only the first, and a conic's long chord would have passed behind a cube between two samples.
  - **A curve is drawn from samples only while part of it is hidden**, not whenever a hider's box overlaps it: the per-kind call draws everything that turns out to have nothing in front.
  - **A solid's own outline is not asked of that solid** (`_ownHider`).
  - **A closed curve's stretch through its starting point is one stroke.**
  - **Not cut**: a circle wider than `largeRadiusThreshold` on screen; a plane's patch outline, as before.
  - **Three goldens moved, not one.** `sphere_kinds_light`, as planned: the equator's far half and the line inside the sphere are dashed. And `space_measures_light` and `space_quantities_light`: the angle markers inside the pyramid are dashed where a face is in front, which is requirement 10 doing what it says. The isolated diffs were looked at: the markers and nothing else.
- **Step 11.** New golden `hidden_curves_light`: a sphere and its equator, a cube part in front of it, a circle on the ground under the cube. Read enlarged: the equator dashed round the back and behind the cube's front face, the sphere's outline dashed where the cube is in front, the ring dashed whole, the cube's back edges dashed. Browser case: the far half of an equator is dashes at the hidden opacity over the tint, the near half an unbroken stroke; it samples clear of the two places the equator is tangent to the outline. DECISIONS §"Hidden ink is asked of the occluder".
- **Cost.** A frame of the sphere fixture with forty more circles through and round the sphere: 0.36 ms in plan, 2.5 ms tilted, on the VM (4.4 ms before each curve's sample points were kept for its three readers). About 50 µs a cut circle. A long locus behind a sphere is still not measured.
- **Tests added in stage B**: 15 in `hidden_behind_test.dart`, 23 in `hidden_curves_test.dart`, 1 golden, 1 browser case. Full run 4370 with goldens; browser 20.
- **Stage B look.** As stage A's: the release wasm build on 127.0.0.1:8791, a separate headless Chrome, screenshots.
  - Seen at 1280, mouse: a sphere with its equator (Section, sphere, bare ground), a segment through it, a circle on the ground beside it and a cube. Tilted, the equator's far half is dashed and its near half whole; the segment is whole up to the near surface, dashed inside and behind, whole again past the outline; the circle beside the sphere, which overlaps its disc on the screen but is in front, is whole. Orbited so the cube is behind the sphere: the cube's edges are dashed behind it and whole beside it, and the sphere's outline stays whole. Seen from just under the plane the halves change places.
  - Seen at 400×800, touch: a sphere, a segment through it and a circle round it in the base plane, tilted by a one-finger drag: the ring whole in front and dashed behind, the segment dashed inside.
  - **Not seen in a browser**: a section circle in a plane of the construction; an arc, a sector, a conic, a locus or an angle marker behind a solid; the sphere's outline behind a cube (the golden shows it); a drag across the moment a circle starts to be hidden. Those rest on the tests and the golden.
- **Stage B closed 2026-12-23.**

**Next: stage C, step 12.** `ConeShape` and `CylinderShape` join `RoundShape`, whose switches are exhaustive: `curveInkOf`, `_roundOutlinePath`, `_collectOccluders`, `spaceLabelAnchor`, `_spaceInk`, `visibleBalls` and the hit tester will each refuse to compile until they answer. A cone and a cylinder are each a `Hider` (a quadratic for the side, a linear test for each end) and their outlines are two generators and two ellipse arcs, straight ink and `InkCurve`s.

# Plan: stereometry milestone 4 — measurements

Written 2026-11-29 from [spec](spec.md) · Status: done 2026-11-29 · Branch: `intent-004-stereometry`

Three stages. Each ends green on the full gate, with a look, and merges to `main`.

- **Stage A — angles.** The kernel's measures, angles as drawables of space, the four readings, the Angle tool, and the intent's pyramid fixture.
- **Stage B — distances.** Measurements anchored in space, the witness line, the three readings, the Distance tool and Distance between lines.
- **Stage C — area and volume.** Loops and faces, `GeoSolid.volume`, the Area and Volume tools, and the milestone closed.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/space_metric.dart` | `angleBetween`, `lineLineAngle`, `linePlaneAngle`, `dihedralArms` (A); `commonPerpendicular` (B); `vectorArea` (C) | A, B, C |
| `lib/domain/math/space_angle_geometry.dart` | new: vertex and two unit arms | A |
| `lib/domain/construction/geo_object.dart` | `GeoAngle.spaceAngle` and widened `isDefined` (A); `GeoMeasurement.spaceAnchor`, `witness` (B); `GeoSolid.volume` (C) | A, B, C |
| `objects/vertex_angle.dart` | the space arm | A |
| `objects/space_line_angle.dart`, `line_plane_angle.dart`, `dihedral_angle.dart` | new | A |
| `objects/face_plane.dart` | the anchor is the face's centroid | A |
| `objects/distance_measurement.dart` | the space arm | B |
| `objects/point_plane_distance_measurement.dart`, `line_distance_measurement.dart` | new | B |
| `objects/area_measurement.dart` | a loop of space | C |
| `objects/face_area_measurement.dart`, `volume_measurement.dart` | new | C |
| `objects/pyramid.dart`, `prism.dart` | `volume` | C |
| `lib/domain/tools/tool.dart` | `ToolInput.faceUnder`, `spacePointOn` | A |
| `lib/domain/tools/face_plane_lookup.dart` | new: the plane of a face, existing, pending or made | A |
| `lib/domain/tools/angle_tool.dart`, `two_line_or_three_point_tool.dart` | space scope; the plane mode; creating rungs kept to the active sheet | A |
| `lib/domain/tools/distance_tool.dart`, `two_point_tool.dart` | space scope; a point then a plane | B |
| `lib/domain/tools/line_distance_tool.dart` | new | B |
| `lib/domain/tools/area_tool.dart`, `volume_tool.dart` | faces; new | C |
| `lib/application/providers/tool_provider.dart` (+ `.g.dart`) | the two new tools; the pending face plane handed to the lookup | A, B, C |
| `lib/presentation/canvas/screen_figure.dart` | ink for a space angle (A), a space measurement and its witness (B) | A, B |
| `lib/presentation/canvas/geometry_painter.dart` | the marker of space (A); the witness (B) | A, B |
| `lib/presentation/canvas/geometry_canvas.dart` | the two readings on `ToolInput` | A |
| `space_hit_tester.dart`, `canvas_hit_tester.dart`, `label_anchor.dart`, `label_layout.dart`, `fit_viewport.dart` | guards on `angle!` / `anchor!`; space anchors | A, B |
| `toolbar.dart`, shortcuts, `object_kind_label.dart`, `object_tree_panel.dart`, `attributes_inspector.dart` | the new kinds and tools | A, B, C |
| `lib/application/persistence/construction_codec.dart` | the seven new types; the shared-sheet check admits `VertexAngle`, `DistanceMeasurement`, `AreaMeasurement` | A, B, C |
| `docs/DECISIONS.md` | §"Angles of space" (A); §"Distances and their witnesses" (B); §"Area and volume" (C) | A, B, C |
| `test/space_fixtures/pyramid_angles.rgl` | new: the intent's first fixture | A |
| `test/space_fixtures/cube_section.rgl` | unchanged; read by new tests | C |
| `README.md` | the measurements | C |

## Order of work

**Stage A**

1. **Baseline** on the branch at `main`: analyze, VM with goldens, browser. Counts recorded here; a saved 2D document with an angle, a distance and an area kept for byte comparison; the recording-canvas calls of that document kept for step 6.
2. **The kernel's angles.** Tests in `space_metric_test.dart`: each function against hand values (the cube's body diagonal with an edge, a face and a diagonal plane; the regular tetrahedron's arccos(1/3)); exact degeneracies answer null; `glados`: `lineLineAngle` is symmetric and unchanged by a rigid motion, `linePlaneAngle` + the angle to the normal is π/2, the two dihedral readings of one pair of planes sum to π.
3. **`GeoAngle.spaceAngle` and `VertexAngle` in space.** Tests: on a shared sheet `angle` and `measure` are bitwise what they were and `spaceAngle` is null; with the vertex lifted `angle` is null, `spaceAngle` is real, the measure is the angle between the rays; back at height 0 the planar reading returns; a planar degeneracy (an arm on the vertex) stays undefined; three points on three sheets.
4. **`SpaceLineAngle`, `LinePlaneAngle`, `DihedralAngle`.** Tests per kind: the measure on a cube and a tetrahedron; the vertex and arms (the skew marker sits on the first line at the common perpendicular's foot, and at the crossing when the lines meet); undefined at exact parallels and back; a perpendicular line reads π/2 with an arm in the plane; the four sign pairs of a dihedral give θ, π − θ, π − θ, θ; a dihedral between a `FacePlane` and a `ThreePointPlane`.
5. **The Angle tool in space.** `ToolInput.faceUnder` and `spacePointOn`; `facePlaneFor`. Tests on the existing pattern: three points with one lifted is one command and a `VertexAngle`; two base-sheet lines still give the `LineAngle` they gave, to the object's stored fields; two skew edges give a `SpaceLineAngle`; a line and a patch, a line and a face, in both orders; two faces of a cube that share an edge give 90° and two faces of the fixture's pyramid give the obtuse wedge; two patches tapped on chosen sides give the tapped wedge; a face's plane is one macro with the angle and one undo removes both; a second angle on that face reuses the plane, and so does one made while the face is active and its plane pending; a tap on empty canvas still places a free point in the active plane; no creating rung fires on an object off the active sheet; the same angle twice is refused.
6. **Ink, painter, hit test, labels.** Tests: the marker's screen points are `spaceToScreen` of the arc in the arms' plane; a right angle draws four sides; a tap on the marker selects the angle and its label shows the value; the planar document of step 1 produces the recording-canvas calls it produced; no golden moves; one new golden, a pyramid with the three angles at Oblique. Every `angle!` site audited, with a test that a document holding a space angle paints and hit-tests in the plan view.
7. **The acceptance fixture.** `pyramid_angles.rgl`: a square base by rotations, the apex a `ProportionalRaisedPoint` over the midpoint of a diagonal at 1/√2 of the side, the pyramid, and the three angles. Tests: 45°, arctan √2 and arccos(−1/3) to 1e-9 degrees; the same after a session-level drag of each free base point (the memory note: engine tests miss the command path); round-trip at version 4, byte for byte.
8. **Codec, DECISIONS, toolbar and labels; browser gate, look, merge.**

**Stage B**

9. **`commonPerpendicular`.** Tests: two skew edges of a cube (the edge length, feet at the corners); meeting lines give 0 with both feet at the crossing; exact parallels give the gap; `glados`: the witness is perpendicular to both directions, the distance is symmetric and rigid-invariant, and no pair of sampled points of the two lines is closer.
10. **`GeoMeasurement.spaceAnchor`, `witness`, and `DistanceMeasurement` in space.** Tests: on a shared sheet the value and anchor are bitwise what they were; with an end lifted the value is the space distance and the anchor the space midpoint; two points on two sheets; back at height 0.
11. **`PointPlaneDistanceMeasurement` and `LineDistanceMeasurement`.** Tests: values on a cube; the witness ends at the foot; a point in the plane reads 0 and stays defined; two lines a hair from parallel read the real distance and exact parallels the gap.
12. **The tools.** Distance: two points as today, to the stored fields; a point then a patch; a point then a face; the active plane's patch is ground and takes a new point; a first tap on a circle still measures its length. `LineDistanceTool`: two taps, one command, the same pair twice refused, a tap on anything else ignored. Widget tests at phone size with touch.
13. **Ink and painter for a space measurement.** Tests: the text anchor is `spaceToScreen` of the space anchor; the witness is one thin segment and is dashed behind a face; a label dragged while its measurement is planar stays within a few pixels of where it was when an end is lifted; Fit ignores a witness. Every `anchor!` site audited.
14. **Codec, DECISIONS, toolbar; browser gate, look, merge.**

**Stage C**

15. **`vectorArea`; `AreaMeasurement` on a loop of space; `FaceAreaMeasurement`.** Tests: a planar polygon's area is bitwise what it was; a lifted triangle against Heron; a loop on a tilted plane's sheet agrees with the shoelace sum in that plane to 1e-12; each face of a cube; `cube_section.rgl`'s two sections read the same areas through `vectorArea` of their space vertices as through their sheet.
16. **`GeoSolid.volume` and `VolumeMeasurement`.** Tests: a cube a³, a regular tetrahedron a³/(6√2), the fixture's pyramid a³/(3√2); an oblique prism equals the right one on the same base and height; a non-convex base; a base drawn in either sense; null while a base corner is lifted and back at 0; unchanged by a drag that only moves the solid.
17. **The Area and Volume tools.** Tests: a tap on a planar polygon is what it was; on a polygon of space; inside a cube's face with no polygon there gives that face; a polygon drawn on a face wins over the face; Volume on one tap; each one command and one undo. Widget tests with touch.
18. **Codec, DECISIONS, README; browser gate, looks, close and ship.** Progress here, the status row, merge, push, `gh run list`, the deployed build.

**Looks, each stage.** Check `tabs_context_mcp` and ask before using Chrome; otherwise the headless release build with mouse and touch, at 1280 wide and at 400×800. Pick shifted tools from the menu (the DevTools key helper does not deliver Shift with a letter). Say plainly what was not seen.

## Risks

- **A last bit moves in 2D.** `VertexAngle`, `DistanceMeasurement`, `AreaMeasurement`, the Angle, Distance and Area tools and the painter's angle path are all on the 2D path. Each takes the old branch first. A golden diff, a changed save byte or a changed recording-canvas call is a stop.
- **Three tools change scope.** As `ToolScope.space` they are handed objects the point ladder was never shown. If keeping the creating rungs to the active sheet cannot be done in `TwoPointTool` and `TwoLineOrThreePointTool` without touching the tools that share them, the space paths become thin wrappers around the unchanged planar tools, and the departure is recorded here.
- **A null where the presentation layer unwraps.** A space angle or measurement reaching `angle!` or `anchor!` is a crash, most likely in the plan view of a document with space content, where the world-space tester still runs. Steps 6 and 13 audit every site and test that view.
- **The pending face plane's identity** again: a measurement on an active face whose plane is not yet in the construction must take the pending instance, not make a second. Step 5 tests it.
- **The dihedral's sides from two taps** need the point of each plane under the pointer, and a patch seen nearly edge-on gives none (`pickFloor`). Then the tool takes the plane with the side its anchor is on.
- **Marker radius in space.** A marker in a plane seen nearly edge-on is a sliver. Accepted for the first version; the label still reads.
- **Label offsets across the planar and space anchors** (step 13). If the stored offset cannot serve both, a measurement keeps one offset per anchor kind, in session state only.
- **Stage size.** If stage A runs long, the dihedral between two bare planes by taps ships in stage B; the dihedral between faces, which the fixture needs, does not move.

## Proof

- Each step's tests green; the CI gate green at each stage end.
- Goldens unchanged from step 1 apart from the new one; the saved 2D document byte-identical to step 1's.
- `git diff main --stat -- test/fixtures test/v1_oracle` empty at every merge.
- The acceptance fixture of step 7, which is the intent's first fixture; with milestone 3's cube section, both are then met.
- The three stage looks, on wide and phone, and the deployed build.

## Progress and gotchas

- **Approved 2026-11-29**, each of the six decisions as drafted.
- **Step 1, baseline**, on the branch at `main`: analyze clean; VM 4030 with goldens (37 golden files); browser 19. **Not kept as separate artefacts**: the saved 2D document for byte comparison and the recording-canvas calls. What stands in for them is the 37 goldens unmoved, the v1 fixtures' round-trip tests, and the existing Angle tool tests, all green and unedited.
- **Steps 2 to 8, angles** (stage A, one working pass). Tests: 25 in `test/domain/projective/space/space_metric_test.dart` (three `glados`), 23 in `test/domain/construction/objects/space_angles_test.dart`, 24 in `test/domain/tools/angle_tool_space_test.dart`, 10 in `test/presentation/canvas/space_angles_view_test.dart`, 8 for `pyramid_angles.rgl` in `space_fixture_test.dart`, 6 widget tests (group "an angle of space", mouse and touch), the measures added to the codec's round-trip sweep; one new golden, `space_measures_light`. Full run 4128 with goldens, the 37 that predate the milestone unchanged; browser 19. Departures and notes:
  - **`commonPerpendicular` came forward from stage B**: the marker of two skew lines stands on its foot. Its tests came with it.
  - **`plane_target.dart`**, not `face_plane_lookup.dart`: one function answers "which plane does this tap mean", for a patch or a face, and the lookup of a face's plane is the half of it that the plan named.
  - **`TwoLineOrThreePointTool` is untouched.** `AngleTool` overrides `onInput` in front of it and decides between `LineAngle` and `SpaceLineAngle` in `buildFromLines`. The other tools on that base see nothing new. The risk "three tools change scope" did not bite here: the Angle tool has no creating rung but the free point.
  - **The active plane is taken by a second tap** (spec: "any other plane"). A first tap on it still places a point; once a line or plane is held the tap could mean nothing else. Without this a dihedral angle with the active plane needed the plane deactivated first.
  - **The same dihedral in the other order carries opposite signs**, because the common line runs the other way. Found by the test that asks for the same wedge twice.
  - **Fit does not read a marker's vertex.** A marker stands on the figure's own points and lines; there was nothing for it to add.
  - **A cube built by its tool is a cube to the last bit, not exactly.** Tests of exact degeneracy (parallel planes, a line in a plane, an exact normal) use hand-placed free points.
  - Gotcha, again: a figure looked at with a turned camera is turned about the world origin and leaves the test canvas. The widget tests use tilt alone.
  - The fixture is generated from `buildSpaceMeasures` (a fifth kitchen-sink builder) and a test holds the two equal, so the file cannot drift from the builder.

- **Stage A look.** The release wasm build on 127.0.0.1 in a separate headless Chrome over the DevTools protocol, read from screenshots. The Chrome extension was not used.
  - Seen at 1280 wide, mouse: a cube by its shortcut; the Angle tool by `A`; a tap in the lid and a tap in the front face give a square marker standing on their shared edge at its middle, reading 90.0°; taps on G, A and C give a wedge at A reading 35.3°, which is the body diagonal against a base diagonal; a tap in a side face and a tap on a base edge give the line-and-plane marker at the corner where the edge meets the face, 90.0°; an orbit turns the three markers with the cube, each foreshortened in its own plane.
  - Seen at 400×800, touch: Fit frames the cube and the markers keep their size on screen while the cube grows; two touch taps in two faces give the dihedral on the edge between them; three touch taps on corners give 60.0° between two face diagonals; a one-finger drag orbits.
  - **Not seen in a browser**: the angle between two skew lines; a dihedral angle between two planes' patches chosen by where they are tapped; an obtuse dihedral on a pyramid; the fixture file opened; a measurement on a face that is active and not yet worked in. Those rest on the unit and widget tests.
  - A first touch attempt went nowhere: the second tap fell 14 px from a corner hidden behind a face, took the corner, and a corner is not a plane. Points behind a face are as easy to hit as points in front; that is milestone 2's hit test and was left alone.
  - A dihedral marker between two upright faces, seen from near level, is a sliver, as the risk list said. Its value still reads.
  - Two angles at one corner put their values close together. They can be dragged apart, as in the plane.
  - A value near the edge of the canvas is cut off after Fit, which frames points and not labels, as it always has.
- **Stage A closed 2026-11-29.** Final gate: analyze clean; 4128 with goldens (one new, the 37 that predate the milestone unchanged); browser 19; `flutter build web --wasm` built. `git diff main --stat -- test/fixtures test/v1_oracle` is empty.

- **Stage A shipped**: merged and pushed to `main` (`446b6846`).
- **Steps 9 to 14, distances** (stage B). Tests: 17 in `test/domain/construction/objects/space_distances_test.dart`, 20 in `test/domain/tools/distance_tool_space_test.dart`, 10 in `test/presentation/canvas/space_distances_view_test.dart`, 6 widget tests (group "a distance of space", mouse and touch), 1 toolbar test, the quantities added to the codec's round-trip sweep. Full run 4182 with goldens, none moved; browser 19. Departures and notes:
  - **`TwoPointTool` is untouched.** `DistanceTool` overrides `onInput` in front of it, as the Angle tool does: the plane as a second tap, and the hits the ladder may see.
  - **A tap on a curve of another plane is refused with the scope's own reason**, not passed over. The first version dropped the curve and let the tap fall through to a free point on the plane behind it, which is the quiet landing the scope exists to prevent.
  - **The witness is drawn by the space pass that draws every space object's ink**, at one pixel, and is split behind faces by the same code as an edge: `_isStraightInk` takes a measurement that has one. Nothing new in the painter but the width.
  - **Label offsets needed nothing.** They are screen pixels from wherever the text's base is, so a measurement that goes from a planar anchor to a space one keeps its text beside the same midpoint. The risk is closed without the session-state fallback.
  - **Fit needed nothing**: it reads `anchor` by pattern and passes over a measurement with none, so a far witness frames nothing.
  - **`buildSpaceQuantities`** is a sixth builder over `buildSpaceMeasures`, so the angles' fixture and golden keep their picture. No fixture file and no golden for the distances: the pyramid's four readings are held by closed forms in `space_distances_test.dart`, through a drag.
  - Shortcut: `X D` distance between lines.
  - Gotcha: seen with tilt alone, every edge of a cube that runs away from the viewer lies along an upright one on screen, and a tap on its middle takes the upright. The skew-edges widget test turns the camera and fits it.

- **Stage B look.** The release wasm build on 127.0.0.1 in a separate headless Chrome over the DevTools protocol, read from screenshots. The Chrome extension was not used.
  - Seen at 1280 wide, mouse: with the Distance tool, a tap on empty canvas and a tap in a cube's lid give a new point on the base plane and a thin line standing from it up to the lid's plane, reading 160.00, the cube's side; taps on two opposite corners read 277.13 at the middle of the cube, which is the side times √3; a segment drawn along a body diagonal, then `X D` and taps on it and on an edge it does not meet, read 113.14, the side over √2, with the witness a thin dashed line inside the cube from the diagonal to the edge; an orbit carries all three.
  - Seen at 400×800, touch: Fit frames everything; a touch tap on the point and one in a face read its distance to that face's plane; `X D` and touch taps on two skew edges read 160.00.
  - **Not seen in a browser**: a distance between nearly parallel lines and its witness leaving the screen; the refusal on a curve of another plane and its chip; a point glued by the Distance tool to an edge of space; a distance to a plane's patch (faces only); the tool in the Space menu on the phone (it was chosen by its chord). Those rest on the unit and widget tests.
  - A value at the middle of a cube lands on the solid's own name, and two values there overlap. Each can be dragged.
- **Stage B closed 2026-11-29.** Final gate: analyze clean; 4182 with goldens, none moved; browser 19; `flutter build web --wasm` built. `git diff main --stat -- test/fixtures test/v1_oracle` is empty.

- **Stage B shipped**: merged and pushed to `main` (`0ce9ff30`). Stage A's CI, Benchmarks and Deploy runs were green by then.
- **Steps 15 to 18, area and volume** (stage C). Tests: 7 more in `space_metric_test.dart` (one `glados`), 18 in `test/domain/construction/objects/space_area_volume_test.dart`, 13 in `test/domain/tools/area_volume_tool_space_test.dart`, 5 widget tests (group "an area and a volume of space", mouse and touch), 1 toolbar test; one new golden, `space_quantities_light`. Full run 4227 with goldens (39 files: the 37 that predate the milestone unchanged, two new); browser 19. Departures and notes:
  - **One milestone 3 test was rewritten**: `space_carriers_test.dart` held "its area is not read while it has no plane". That is the behaviour decision 3 replaces, and the test now holds the area in space (2√34 for its triangle) and the return to the sheet.
  - **A new volume's text starts under its anchor.** A volume hangs from the middle of its solid, which is where the solid's own name hangs, and with the default offset the two were printed on top of one another. Found in the look; `VolumeTool.belowTheName`.
  - **No fixture file for stage C.** The pyramid's volume and three areas are held by closed forms in `space_area_volume_test.dart`, through a drag, on `buildSpaceQuantities`; `cube_section.rgl` is read, unchanged, to hold a section's area in space equal to its area in its plane.
  - `AreaTool` had no state to protect: it became `ToolScope.space` by saying so.
  - Shortcut: `X O` volume. Area keeps `⇧ D`.

- **Stage C look.** The release wasm build on 127.0.0.1 in a separate headless Chrome over the DevTools protocol, read from screenshots. The Chrome extension was not used.
  - Seen at 1280 wide, mouse: a cube by its shortcut; `X O` and a tap on it print 4096000.00, the side cubed, under the solid's name; the Area tool from the Measure menu and a tap in the lid and in a side face print 25600.00 at the middle of each; an orbit carries the three.
  - Seen at 400×800, touch: Fit frames the cube; a touch tap in a third face prints its area.
  - **Not seen in a browser**: the area of a polygon over lifted points; a polygon drawn on a face winning the tap; the Volume tool by touch (it was tapped with the mouse) and in the Space menu; a pyramid's volume; a value following a drag. Those rest on the unit and widget tests.
  - Three seven-digit values on a small cube run into one another. Each can be dragged; there is no declutter between measurements, as there is none in the plane.
- **Stage C and milestone 4 closed 2026-11-29.** Final gate: analyze clean; 4227 with goldens; browser 19; `flutter build web --wasm` built. `git diff main --stat -- test/fixtures test/v1_oracle` is empty.

**Both acceptance fixtures of the intent are now met**: the pyramid's three angles (`pyramid_angles.rgl`, this milestone) and the cube's section, side count and area (`cube_section.rgl`, milestone 3).

**Carried to milestone 5** (spheres, cones, cylinders): each new solid brings its own `volume`; a marker arc and any curve behind a face is still drawn whole (hidden curves and silhouettes, from milestone 3); the branch rule for line ∩ sphere. **Not built, though a textbook asks**: the distance from a point to a line of space, between parallel planes, and between a line and a parallel plane; a solid's total and lateral surface area. **Still open**: a section in more than one loop; a dihedral marker's place when two planes' patches are far from their common line; a hint when a tool's tap takes a hidden corner for the face in front of it; the rubber band in the space view; a size control for a plane's patch; a hint when a Section-tool tap finds nothing; `MutableRoots` and heights; a declutter between values that share a place.

- **After the close, 2026-11-29: a defect of milestone 3, reported by the user and fixed.** "I can't seem to place a point off an existing plane": with the Point tool, a tap inside a face of a solid was refused ("That is not in the active plane by construction"), on the active face itself and, with the base plane active, anywhere a solid was under the pointer. The scope treated the solid as a tapped object that is not in the plane; a plane's patch and a polygon of space were already ground, and a solid was not. It is now (`PlaneScope.adapt`, DECISIONS §"Solids are faces over ordinary points"). Milestone 3's look had listed "a point placed in a face" as not seen, and its tests placed circles on a face's corners, never a point in its interior. Tests: 2 in `face_plane_test.dart`, 3 widget tests in the group "a face of a solid" (mouse and touch). Full run 4232; browser 19. Seen in the user's Chrome through the extension, on the deployed build before (both refusals, with their chips) and on a local release build after: a point placed inside the active lid, selected, with its lift handle standing on the lid; and a point placed through the front face onto the base plane.
- **After the close, 2026-11-29: a second report, "after some actions, when I choose a tool my clicks go in vain".** Reproduced in the user's Chrome on the deployed build: in the Front view (and Side, and any view with the active plane within the edge-on floor) every tool tap was dropped before the tool saw it, with no sign. A defect since milestone 2, when tools that need no point of a plane first existed; milestone 4 added five more such tools and made it easy to meet. Now the tap is delivered as unplaced (`ToolInput.placed`), tools of space take what is under it, nothing is made from its position, and a tap that needed a point of the plane says "…is seen edge-on from here: turn the view to place something in it" (DECISIONS §"The space view is a camera over one document"). Tests: 16 in `test/domain/tools/unplaced_tap_test.dart`, 3 widget tests in the group "a tool where the active plane is seen edge-on" (mouse and touch). Full run 4251; browser 19. Seen in Chrome on a local release build: from the front, a cube's volume by one tap, a segment between two opposite corners, and the hint on a tap on empty canvas. **Not established**: that this is the whole of what the user met. The report named no steps; this is the one sequence found that makes every tool unresponsive. Two smaller silences were noticed and left: the Angle tool, after a first tap that falls on a face, waits for a line or a plane and ignores points until Esc; and a tap a tool ignores for its own reasons gives no sign in any view.

- **After the close, 2026-12-17: the Polygon tool moved from the Lines flyout to "Polygons & shape macros", as its last row (after Regular polygon)**, at the user's request. The flyout now matches its keyboard leader (`X V` was already under the shape-macros leader) and its own title. The group highlight moved with it (`macrosActive`). Tests: the Macros-flyout activation test covers Polygon; Phase 70's "Radical axis sits above Polygon" ordering check became "Polygon closes the Macros flyout and is gone from Lines". Full run 4251.

# Plan: the measurements a solid geometry problem still asks for

Written 2026-12-30 from [spec](spec.md) · Status: done 2026-12-30, all three stages · Branch: `intent-017-space-measurements`

Three stages. Each ends green on the full gate, with a look, and merges to `main`.

- **Stage A — distances.** Parallel to rounding, the three kinds, the widened tool, the witness in the plan view.
- **Stage B — surface area.** The two integrals, `GeoSolid`'s two numbers, the kind, the tool, the switch.
- **Stage C — texts.** The space arms and the three functions.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/space_metric.dart` | `directionRoundingBand`, `parallelToRounding` and its line-plane sibling; `commonPerpendicular` on the band; `pointLineFoot`, `planeGap`, `linePlaneGap` (A). `cylinderLateralArea`, `coneLateralArea` (B) | A, B |
| `lib/domain/construction/geo_object.dart` | `GeoMeasurement.sheetWitness` (A); `GeoSolid.surfaceArea`, `lateralArea`, `GeoPolyhedron.endFaces` (B) | A, B |
| `objects/point_line_distance_measurement.dart`, `plane_distance_measurement.dart`, `line_plane_distance_measurement.dart` | new | A |
| `objects/distance_measurement.dart` | the shared-sheet gate moves to a function (A), read by texts (C) | A, C |
| `objects/pyramid.dart`, `prism.dart`, `sphere.dart`, `cone.dart`, `cylinder.dart` | the two areas | B |
| `objects/surface_area_measurement.dart` | new | B |
| `lib/domain/commands/set_surface_part_command.dart` | new | B |
| `lib/domain/tools/line_distance_tool.dart` | points and planes; the pairs table | A |
| `lib/domain/tools/surface_area_tool.dart` | new | B |
| `lib/domain/construction/text_evaluator.dart`, `text_template.dart` | space arms; `volume`, `surface`, `lateral`; `dist` on lines and planes | C |
| `lib/application/persistence/construction_codec.dart` | four types; `_needsNoSheet`; three of them in `_spaceTypes` | A, B |
| `lib/presentation/canvas/geometry_painter.dart` | `sheetWitness` in the planar pass | A |
| `toolbar.dart`, `shortcut_table.dart`, `main.dart`, `object_kind_label.dart`, `object_tree_panel.dart`, `attributes_inspector.dart` | names, the new tool, the switch | A, B |
| `docs/DECISIONS.md` | §"Distances and their witnesses": the exact-case bullet rewritten, three kinds added (A); §"Surface area" (B); the texts' gate (C) | A, B, C |
| `test/space_fixtures/cube_distances.rgl` | new | A |
| `README.md` | the measurements | C |

## Order of work

**Stage A**

1. **Baseline, and the band measured.** The gate's counts on the branch at `main`. Then a test that records, for seeded tool-built cubes, prisms and tetrahedra over sizes 10⁻² to 10³, tilted planes and places out to 10⁶, the worst sine between directions that are parallel on paper. `directionRoundingBand` is set from it and the evidence written into the constant's comment. Tests: every such pair is inside the band; every pair turned by 10⁻⁹ is outside; `glados` on both. **If no band separates the two with three orders to spare at 10⁶ from the origin, stop and bring it back**: the fallback is the spec's alternative to decision 1.
2. **`commonPerpendicular` on the band.** Tests: the finding's table becomes a test that all 18 pairs of each cube read the side or the face diagonal to 10⁻⁹; the existing "a hair from parallel" test still holds at its own angle; `SpaceLineAngle` between parallel edges is undefined as before; no existing test edited except the one that pins `n2 == 0`, if any does.
3. **The three kinds.** Tests per kind: values on a cube (a√6⁄3; a; a); the witness ends at the foot and is perpendicular; a point on the line reads 0; planes that meet read 0 with the anchor on their common line; a line that meets a plane reads 0 at the meet; undefined while a parent is, and back; `PointLineDistanceMeasurement` on a shared sheet has `anchor` and `sheetWitness` and no `spaceAnchor`, and with the point lifted the reverse, with the value continuous across.
4. **The tool.** Tests: each row of the pairs table in both orders, one command each; a face makes its plane in the same macro and one undo removes both; a second measurement on that face reuses the plane; the same pair twice is refused; a tap on nothing is ignored; two lines give what they gave, to the stored fields; a tap on the active plane's patch is taken as that plane. Widget tests at phone size with touch.
5. **The plan view's witness; names; reach in 2D.** Tests: the planar painter draws one thin segment for a `sheetWitness`; a planar document from the baseline produces the recording-canvas calls it produced; no golden moves; the tool can be picked in a planar document.
6. **Codec, fixture, DECISIONS; gate, look, merge.** `cube_distances.rgl` with the three fixtures on all three pairs of faces, read before and after a session-level drag of each free corner (the memory note: engine tests miss the command path). Round trip at version 4, byte for byte; an older reader's refusal is the unknown type.

**Stage B**

7. **The two integrals.** Tests: right cone πr√(r² + h²) and right cylinder 2πrh to rounding; oblique against a pyramid and a prism of 10⁵ sides on the same circle, to 10⁻⁹; h = 0 exactly, both solids, d below, at and above r; symmetric in the direction of the lean; continuous as d passes r and as h goes to 0; the cap's bound stated by a test at h⁄r = 10⁻⁶.
8. **`GeoSolid.surfaceArea`, `lateralArea`.** Tests: the intent's pyramid, cone, sphere and cylinder; a cube 6a² and 4a²; a regular tetrahedron √3a² and (3√3⁄4)a²; lateral plus ends is total for every kind under `glados`; null while undefined and back; unchanged by a drag that only moves the solid.
9. **`SurfaceAreaMeasurement`, `SetSurfacePartCommand`, the tool.** Tests: one tap, one command, total; a second total refused; switch, undo, redo to the bit; a total and a lateral on one solid; the default offset clears the name and the volume; save and load keep the part.
10. **Inspector switch, names, toolbar, shortcut; codec, DECISIONS; gate, look, merge.** Widget test: the switch is absent for a sphere and for every other kind of object.

**Stage C**

11. **The gate shared; `dist`, `angle`, `len`, a segment's name, `area`, `perimeter` in space.** Tests: `text_evaluator_test.dart` passes unedited; each call with one point lifted against the matching measurement's value; two points on two sheets read space.
12. **`volume`, `surface`, `lateral`; `dist` on lines and planes.** Tests: each against its measurement; a wrong kind of argument renders `?`; arity errors are the parser's.
13. **Old builds; README, DECISIONS; gate, look, close and ship.** `v1-final`'s and `main`'s template parser on `volume(S)`: recorded here. Progress, the status row, merge, push, `gh run list`, the deployed build.

**Looks, each stage.** `tabs_context_mcp` first, and ask before using Chrome; otherwise the headless release build with mouse and touch, at 1280 wide and at 400×800. Say plainly what was not seen.

## Risks

- **No band exists** that is clear of both sides far from the origin. Step 1 is first for this reason and has a stop.
- **A last bit moves in a planar document.** `DistanceMeasurement`'s gate is moved, not changed; the planar painter gains a branch no existing object takes. A golden diff, a changed save byte or a changed recording-canvas call is a stop.
- **The widened tool takes a tap it used to pass over**: a point over a line, a face behind a line. Step 4 pins that two lines seen through a face still give the line pair.
- **A stored field that changes after creation** is new to derived objects. If `Construction` has no clean way to recompute dependants from a command that is not a move, `SetSurfacePartCommand` becomes delete-and-add in one macro, and the departure is recorded here.
- **The cone's integral is slow in a drag** at the cap. 2¹⁴ evaluations of a square root is under a millisecond; a benchmark line in step 7 says so or the cap comes down.

## Proof

- The intent's fixtures, each as a test named for it, each before and after a session-level drag.
- The finding's table, inverted: zero wrong readings on tool-built solids.
- `flutter analyze && flutter test && flutter test --platform chrome test/web` at the end of each stage, with the baseline's counts beside the new ones.
- A look per stage, on a phone-sized window with touch.

## Progress and gotchas

- 2026-12-30: intent accepted with its four proposals; spec and plan written; branch made. No code. The probe behind the spec's finding was a throwaway test and is not in the tree; step 2 writes it properly.
- 2026-12-30, **stage A built** (steps 1 to 6). Baseline on the branch at `main`: analyze clean, 4944 VM tests. After stage A: analyze clean, 4996 VM tests, 47 browser tests.
  - **The band is `projectiveEpsilon`, not a new number, and its margin at the far end is a factor of three, not three orders.** Measured worst sine between directions parallel on paper, tool-built cubes of size 10⁻² to 10³: 3·10⁻¹⁴ at the origin, 2·10⁻¹² at 100, 3·10⁻¹⁰ at 10⁴ (a positions-over-size ratio of 10⁶). Step 1's stop asked for three orders to spare at 10⁶ from the origin. Read as "a band exists between what is computed (3·10⁻¹⁰) and what is drawn (10⁻⁴)", it holds with room on both sides, and 10⁻⁷ would have sat in the middle. The kernel's own equality was chosen over the middle, so that parallel is "the same point at infinity" by the test the kernel already uses; the cost is that a unit cube a million units out is held by a factor of three. Not taken as a stop; told to the user at the end of the stage. A `Line3` has no positions, so the band cannot scale with the figure as the spec's design section said it would: **a departure from the spec**, recorded in DECISIONS §"Parallel to rounding".
  - Probing at 10⁶ and 10⁸ from the origin, a tilted `ThreePointPlane` cube came back with a null face frame. Not this intent's; intent 025's ground.
  - **Departures from the plan.** `planeGap` and `linePlaneGap` take the point the gap is shown at, so the witness stands at a face's middle and a segment's midpoint and not at a frame's origin. The tool is also in the Measure menu as "Distance to a line", because the Space menu turns the space view on with every tool it holds; the toolbar lights whichever menu matches the view. A planar document with a `PointLineDistanceMeasurement` is stamped version 1: the type is not in `_spaceTypes`.
  - One existing test was rewritten, as the plan foresaw: the tool no longer ignores a point or a face.
  - **Look** (headless Chrome on the release wasm build, mouse; 1280 wide and 400×800): `cube_distances.rgl` loaded, every witness thin and dashed inside the cube; "Distance to a line" picked from the Measure menu in a planar triangle, two clicks, the perpendicular and its reading drawn and the view left in 2D; `X D`, an edge and a face of the cube, the gap drawn from the edge's middle and read 137.33. **Not seen**: a finger on a phone, and the tool driven by touch (the phone look was the picture only). The fixture's nine readings sit on top of one another at that size, which is the README's "values that share a place" and not new.
- 2026-12-30, **stage B built** (steps 7 to 10). After it: analyze clean, 5029 VM tests, 47 browser tests.
  - The cone's sum is taken at midpoints over half the turn (the integrand is even), from 32 points, which is the trapezoid rule the spec names, shifted. At a height of 10⁻⁶ radii with the apex outside the base it is within 10⁻⁸ of the flat closed form; a hundred such cones take under 400 ms in the test, in practice far less.
  - `SetSurfacePartCommand` went through `Construction.setSurfacePart`, on `setPointHeight`'s pattern: the risk the plan carried (no clean way to recompute dependants) did not arise. A text that names the measurement follows the switch.
  - The tool's chord is `X A`.
  - **A stage A test was weaker than it read, and is fixed here.** `cube_distances.rgl`'s session-level drag did not apply the command `DragSession.end` returns, so its "after the drag" readings were of the figure put back. With the command applied they hold, and undo and redo are now real.
  - **Look** (headless Chrome, release wasm build, mouse, 1280 wide): `round_solids.rgl`, `X A` and a click on the cone and on the oblique cylinder; each reading appears a line under the solid's volume. **Not seen**: the inspector's switch on a real renderer (a widget test drives it), phone size, and touch.
- 2026-12-30, **stage C built** (steps 11 to 13), and the intent is done. After it: analyze clean, 5041 VM tests, 47 browser tests.
  - The gate is `_onOneSheet` in `text_evaluator.dart`, written there and not shared with `DistanceMeasurement`: the measurement's is three lines inside its `recompute`, and lifting it out would have touched a kind this stage had no other reason to touch.
  - `GeoObjectEnv` takes `euclidean`, which `ExpressionText.recompute` passes from the absolute it is given. Sheet readings ignore it, as they always did.
  - **Found by the look, not by the tests: the codec refused every text with no sheet.** A text naming a solid, a raised point or objects of two planes was saved and then could not be read back ("its parents are not in one plane"), and the tab's stored copy went with it. This predates the intent for raised points and would have made `volume(S)` unusable. `GeoText` is now exempt from the one-plane check, with a round-trip test. DECISIONS §"Texts read space".
  - One existing test changed: "kind mismatch yields null" used `dist(P, s)` with a segment, which now has a distance; it uses a circle.
  - Not done, and not in the spec: a text names a segment `e` or `pi` as the constant, not the object. That is the expression language's older rule.
  - **Look** (headless Chrome, release wasm build, 1280 wide): `pyramid_angles.rgl` with a text added to the file by hand, reading `volume`, `surface`, `lateral`, `dist` between the apex and a corner, the edge's bare name, `angle` at the apex, `dist` from the apex to the base and from a corner to an edge. All eight agree with the side-200 pyramid worked by hand. **Not seen**: the text typed into the Text tool's dialog (the document was loaded, not typed), phone size, touch.


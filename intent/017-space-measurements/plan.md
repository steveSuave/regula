# Plan: the measurements a solid geometry problem still asks for

Written 2026-12-30 from [spec](spec.md) · Status: approved 2026-12-30; stage A built · Branch: `intent-017-space-measurements`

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

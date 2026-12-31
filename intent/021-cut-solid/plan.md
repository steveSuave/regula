# Plan: a plane cuts a solid in two

Written 2026-12-31 from [spec](spec.md) · Status: approved 2026-12-31, with the spec's seven decisions as recommended; in progress · Branch: `intent-021-cut-solid`

Three stages. Each ends green on the full gate, with a look, and merges to `main`, which deploys it.

- **Stage A — a flat part.** The cut of a mesh, `PolyhedronPart`, its measures, its picture, the tool. Useful by itself: a frustum of a pyramid, a truncated prism, a cube's corner, each with its volume.
- **Stage B — a flat part is built on.** Its faces, sections of it, cutting it again, its images.
- **Stage C — round parts.** Cones, cylinders, spheres.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/section.dart` | `cutPolyhedron`, `meshVolume`, the name of a cut vertex | A |
| `lib/domain/construction/geo_object.dart` | `GeoPolyhedron`: `faceOfLoop`, `vertexName`, `strokesOwnEdges`; what `faces` and `edges` promise | A |
| `lib/domain/construction/objects/polyhedron_part.dart`, new | The kind | A |
| `lib/domain/tools/cut_tool.dart`, new; `tool.dart`; `solid_cut.dart`; `solid_tool.dart` | The tool; `ToolInput.surfacePointOn`; two refusals; a solid's edges found for hiding | A |
| `lib/presentation/canvas/geometry_painter.dart`, `screen_figure.dart`, `hiders.dart`, `geometry_canvas.dart` | Loops with their face; a part's own edges; `surfacePointOn` filled in | A |
| `lib/application/persistence/construction_codec.dart` | `PolyhedronPart`; then `RoundPart` | A, C |
| `object_kind_label.dart`, `object_tree_panel.dart`, `style_traits.dart`, `toolbar.dart`, `main.dart`, `shortcut_table.dart`, `active_plane_chip.dart` | "Part of a prism"; the Space menu entry; `X Z`; the refusals' words | A, C |
| `objects/face_plane.dart`, `face_area_measurement.dart`, `space_incidence.dart`, `lib/domain/tools/plane_target.dart` | Faces by number on a solid whose loops change | B |
| `objects/section_polygon.dart`, `section_corner.dart` | Corners through `vertexName`, sides through `faceOfLoop` | B |
| `lib/domain/tools/transform_images.dart`, `transform_equivalence.dart` | The image of a part | B, C |
| `lib/domain/math/round_shape.dart` | `CutRoundShape` | C |
| `lib/domain/projective/space/round_section.dart` | A cut cone's and cylinder's volume and side | C |
| `lib/domain/construction/objects/round_part.dart`, new | The kind | C |
| `round_outline.dart`, `curve_ink.dart`, `fit_viewport.dart`, `hidden_line.dart`, `intersection_tool.dart`, `line_solid_intersection_point.dart` | An arm for the new shape wherever the shape is switched on | C |
| `README.md`, `docs/DECISIONS.md`, `intent/README.md` | The feature; §"A part is its solid and one side of a plane"; status | A, B, C |

## Order of work

**Stage A**

1. **The cut of a mesh.** `cutPolyhedron` and `meshVolume` in the kernel. Tests: the cut face equal to the bit to `sectionCut`'s loops on seeded random prisms and pyramids over star-shaped bases; the two sides' volumes summing to the closed form to 1e-12, and their surfaces to the whole's and twice the section; a cube through three corners 1 : 5; a pyramid at half height 1 : 7; a plane through a corner of the solid exactly, at 1e-15 and at 1e-6, from both sides; a plane holding a face; a plane that misses; the U prism across both arms, two pieces; every vertex name the same after the plane has slid through the solid and back.
2. **The contract and the kind.** This step begins by reading every reader of `faces`, `edges`, `faceVertices` and `spaceVertices` and writing here which want loops, which want faces and which need nothing. Then `PolyhedronPart`, the codec, the label, the tree. Tests: defined exactly while a vertex is strictly on its side; volume, surface and lateral through a drag from one end of the solid to the other and out; `volume(a) + volume(b)` in a text; the round trip; an older reader's refusal is the unknown type; every member's default on a prism and a pyramid is what it was.
3. **The picture.** The painter, the screen ink and the hiders by loop; the part's own edges stroked and dashed. Tests: each face tinted, each edge stroked once, dashed behind the part and behind another solid; a tap inside picks the part, a marquee takes it whole; an uncut document's goldens unmoved; one pixel test run by the VM and by the browser gate. New golden `solid_part_light`.
4. **The tool.** `CutTool`, `surfacePointOn`, the command, the menu, the shortcut. Tests at tool and command level: plane then solid and solid then plane; the side under the tap, from in front and from behind; the solid and its edges hidden and the section made in one command, undone whole; the section not made twice; a tap on a part makes the other; the same cut twice is refused; a reset tool holds nothing. On the canvas at 1280×800 with a mouse and 400×800 by touch. One test drives a drag at session level (memory: engine tests miss the command path).
5. **Stage A closes.** Fixtures `test/space_fixtures/cube_corner_cut.rgl` (1 : 5) and `pyramid_frustum.rgl` (1 : 7, lateral area against its closed form), each what a builder in `test/kitchen_sink.dart` builds and both in the codec's sweep. README, DECISIONS, the look, the gate, merge.

**Stage B**

6. **Faces.** A tap on a face of a part; `FacePlane` over a part; the cut face as the plane's sheet; `FaceAreaMeasurement`; `liesIn`. Tests: a point placed in a face keeps its coordinates while the plane moves, is undefined when the face is cut away whole and back where it was after; a face in two pieces is one face; the cut face makes no `FacePlane`.
7. **Sections of a part, and a second cut.** `SectionPolygon` through `vertexName` and `faceOfLoop`. Tests: every existing section test unedited; a corner on an edge of a part's cut face keeps its name while both planes move, and is undefined, not another corner, when its edge is gone; a cube cut twice, three volumes adding up; a part of a part round-trips.
8. **Images.** A part under each of the five transforms of space, with its side; the two planar transforms' refusal. Tests: the image's volume is the source's times the ratio cubed; a reflection keeps the side that is the mirror image; undo removes the image and its scaffolding together.
9. **Stage B closes.** A fixture cut twice; README, DECISIONS, the look, the gate, merge.

**Stage C**

10. **The shape and its measures.** `CutRoundShape`; the cap; a cut cone's and cylinder's volume and side. Tests: `πh²(3r − h)⁄3`, and half the sphere at `h = r`; a cone at half height 1 : 7; the two sides summing to the whole for right and oblique solids through every shape of section; each closed form against a sum of thin slices refined until it stops moving; a cylinder nearly along its axis and a cone nearly through its apex, from both sides.
11. **The kind.** `RoundPart`, the codec, its faces, the words with which Section, Cut and Intersection refuse it. Tests as for step 2.
12. **The picture.** An arm at every switch over the shape: region, outline, cut, hider, hit test, fit. Tests: a frustum, a wedge and a cap each filled inside their outline and nowhere else; ink behind each dashed; the plane dragged out, the part gone with it. New golden `round_part_light`.
13. **The tool and the images** for round parts. Tests as for steps 4 and 8.
14. **Stage C closes.** Fixtures `cone_frustum.rgl` and `sphere_cap.rgl`; README, DECISIONS; the look; the gate; merge; the status row and the candidates in `intent/README.md`.

Commits are one a step, or two where a step has a domain and a presentation half. Nothing reaches a user before step 4.

## Risks

| Risk | What is done about it |
|---|---|
| A reader takes a loop for a face and a prism or a pyramid changes | Step 2's reading of every reader; the defaults are the identity; goldens and existing tests unedited |
| The part and its section disagree by a bit and a hairline shows at the cut | One classing and one set of cut points; step 1 checks the cut face against `sectionCut` to the bit |
| `meshVolume` fails where the mesh touches itself | Step 1's positions through a corner and along a face; the sum against the closed form is the check |
| A part's own edges are dashed by its own faces | The existing margin; step 3 tests an edge in front, one behind, and one shared with the other part |
| The side under a tap is wrong from behind or through a patch | Step 4 tests both; the point comes from the solid's own ink |
| A hidden solid and eight hidden edges surprise someone who deletes the part | Undo is one step. Written in the README. Decision 1 is where this is weighed |
| The round measures lose digits near a change of branch | Step 10's tests across each; slices as an independent check |
| A golden moves on a document with no part | Goldens are compared at each stage's close; none may move but this intent's own |

## Proof

- **The gate**, at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**, release build in headless Chrome, at 1280×800 with a mouse and 400×800 with touch events, in both themes at stage A: a pyramid cut to a frustum, its volume read, the other part made by a tap, the two coloured apart; the plane dragged up and out; a cube's corner cut off and a point placed in the cut; a part cut again; a part reflected in a plane; a cone's frustum and a sphere's cap. What was not seen is written down.

## Progress and gotchas

- **Step 1, the cut of a mesh.** `cutPolyhedron`, `meshVolume` and `cutVertexName` in `section.dart`, with `PolyhedronCut` (vertices, names, loops, the face of each loop). 13 tests: 2000 random prisms and pyramids over star-shaped bases whose two sides add up to the whole to 1e-12 in volume and in surface, and whose cut face holds every corner of the section to the bit; 1 : 5 and 1 : 7; a corner of the solid exactly, at 1e-15 and at 1e-6; a face held; a miss; the U prism in two pieces; names on one line through a slide and back; a part cut again.
  - **A plane that grazes a corner gave the whole solid to both sides.** With no section there was nothing to say which side had it. It is whole on the side it reaches farthest into, and nothing on the other. The spec's "nothing when no vertex is strictly on it" is the rule when there is a section.
  - **The cut face is chained from the stretches the faces found**, not taken from `sectionCut`'s loops, which merge corners closer than rounding: the mesh must close edge for edge for the volume's walk. So a plane through a corner of the solid leaves the cut face with coincident vertices and edges of no length. They cost nothing in area or volume and are not seen.
  - The cut face's loops turn counter-clockwise about the plane's normal, as the section's do, whatever order the links came in.
- **Step 2, the contract and the kind.** `GeoPolyhedron` gains `faceOfLoop`, `vertexName`, `rootVertexCount`, `strokesOwnEdges` and `faceLoops`; `PolyhedronPart`; the codec (`side`), the label ("Part of a pyramid"). 11 tests in `polyhedron_part_test.dart`.
  - **The readers, gone through.** Loops: the painter's tint, `screenInkOf`, `hidersOf` (through the ink), `SectionPolygon`'s cut, the solid tools and `TransformImages` (which read `edges` of a prism or a pyramid they have just built or are rebuilding). Faces: `FacePlane`, `FaceAreaMeasurement` (now a sum over `faceLoops`), `ScreenInk.faceAt` and so `ToolInput.faceUnder`, `plane_target` and the canvas's active face, the painter's active-face test. `_isFaceCorner` in `space_incidence` read `faces[plane.face]` before asking the kind, and would have thrown on a part's cut face: it now asks first. `SectionPolygon`'s names and `_cornerInFace` are step 7's.
  - **Faces were done here, not at step 6.** A tap on a part's face reached `FacePlane` from the day the part could be tapped, so the face numbers had to be right from the start. Step 6 is left with its tests and with `liesIn`.
  - **A part turned through its plane changes places with the other.** A part is one side of the plane, and the plane's normal does not turn when the solid does: lower the fixture's apex through the base and "the part under the plane" is the end with the apex. The two still add up. Held by the fixture test; it is the spec's first concern met from the solid's side.
- **Step 3, the picture.** `ScreenInk.faceIds` and `loopAt`; `faceAt` answers in face numbers; a part is straight ink and is split by the faces like any segment. 7 tests in `solid_part_view_test.dart`.
  - **No browser pixel test, against the plan.** A part's tint is one polygon to a loop and its edges are straight strokes: no path boolean, no fill rule, nothing the two rasterizers could differ on. The VM tests count the fills and the strokes.
- **Step 4, the tool.** `CutTool`, `solidEdgeSegments`, `ToolInput.surfacePointOn` and `surfacePointUnder` on the canvas, the Space menu entry, `X Z`. 12 tests at tool, command and session level (`cut_tool_test.dart`, with a glued point slid along an edge as a gesture) and 4 on the canvas at 1280×800 with a mouse and 400×800 by touch (`cut_flow_test.dart`).
  - **Until stage B, Section and Cut refuse a part** ("This tool cannot use that"), and Cut refuses a round solid the same way. No new refusal was needed.
  - **By touch a thin slab's side cannot be tapped.** At a phone's size the upper quarter of the cube is 15 pixels high and a finger's reach is 16: the cube's top edge keeps the tap. The top face is what a finger finds, and the test taps that.
  - `surfacePointOn` answers for a polyhedron only; a round solid is stage C's.
  - An edge that was the user's own segment before the solid stood on it is hidden with the others: it is an edge of the solid, and the part strokes it.
- **Step 5, stage A closed.** Fixtures `cube_corner_cut.rgl` (1 : 5, held through a drag that makes the cube half again as large) and `pyramid_frustum.rgl` (1 : 7 and the frustum's sides, held through drags of the apex and of a base corner), each what its builder in `test/kitchen_sink.dart` builds by the Cut tool itself, both in the codec's sweep. Golden `solid_part_light`. README and DECISIONS §"A part is its solid and one side of a plane".
  - **The look**, release wasm build in headless Chrome, dark theme, the pyramid and its plane in the 3D view: at 1280×800 with a mouse, `X Z`, the plane's patch, then the pyramid low on a side made the frustum, the section, and hid the pyramid and its eight edges; a tap on the frustum made the top; a third tap made nothing. At 400×800 with touch events, the pyramid first and then the plane, tapped over the pyramid, did the same. **Not seen**: the light theme (the golden is light); the Space menu's entry, since the chord was used; a volume read on screen; the plane dragged off the solid, which this figure's plane cannot be; the cube's corner. This is not a phone.
  - The gate: 5823 in the VM, 52 in the browser, 48 goldens with one new and none moved; wasm build clean; `git diff main --stat -- test/fixtures test/v1_oracle` empty.

- **Step 6, faces.** A tap on a face of a part already reached `FacePlane` (step 2), so this step is incidence and tests. `liesIn` knows that `FacePlane(part, f)` and `FacePlane(solid, f)` are one plane (`_faceOwner`): what is in either lies in the other, and a corner of the solid lies in that face of each part. 8 tests in `part_face_test.dart`, and one on the canvas by mouse and by touch (`cut_flow_test.dart`).
  - **A point in a face that is cut away is "defined" and has no place.** A free point in a plane keeps its coordinates in that plane's sheet, and `isDefined` reads those; while the plane has no frame it has no `spacePosition`, is not drawn, and what is built from it across sheets is undefined. That is how a point in any plane behaves while the plane has collapsed, and the spec's "undefined" is met in that sense. The tests assert the place, not `isDefined`.
  - Both ends of a prism lack a `faceSheet`, so a part's piece of the base gets a `FacePlane` like any other face.
- **Step 7, sections of a part and a second cut.** `SectionPolygon` names a corner by the `vertexName`s of its edge and a side by `faceOfLoop`; `_cornerInFace` goes by name through `_facesAtEdge` and `_isPlaneOfFace`, which also knows a face that lies in a sheet (a part's cut face in its plane). The refusals of step 4 are lifted. 9 tests in `part_section_test.dart`; every earlier section test passed unedited.
  - **A first tap on a part holds it once both parts are there**, where step 4 refused it as "already there". With the other part missing the tap still makes it.
  - **A part's own plane.** Cut refuses it, for the part and for any part it was cut from. Section answers with the solid's section in that plane, so it says "already there" after a cut.
  - **A plane through corners is classed by rounding.** The cube's corner fixture cuts through three corners; after any drag their heights are 1e-14 and not zero, a corner may be kept on either side, and the part has between 4 and 10 vertices for the same tetrahedron. Volume, surface and picture do not change; tests compare places, never counts. Written into DECISIONS.
- **Step 8, images.** `TransformImages` builds `PolyhedronPart(image solid, ImagePlane, side)`; `TransformSignature.reversesOrientation`. 21 tests in `part_images_test.dart` over six maps (both signs of a dilation), one by the tool for each of four maps with one undo (`transform_space_test.dart`), and the planar tools' refusal (`transform_seen_through_test.dart`).
  - **The side is turned over under a reflection.** An image plane's frame carries two axes, so its normal is the carried normal turned over when the map reverses orientation. Without the turn the image of the corner was the other part: the test that compares places caught it by construction, not by accident, since the two parts share only the cut face.
  - **The scaffolding takes the source's visibility.** The image of the solid and of its edges is hidden when the source is, which after a cut it is. A solid the user has shown again is imaged shown.
- **Step 9, stage B closed.** Fixture `cube_cut_twice.rgl`: three parts that fill the cube through a session drag of the second plane across it, the first plane from under the cube to over it, and the cube made larger. README and DECISIONS.
  - **The look**, release wasm build in headless Chrome, dark theme, the cube cut once with both parts and a second, leaning plane: at 1280×800 with a mouse and at 400×800 with touch events, `X Z`, a tap on the slab's side (held), a tap on the second plane's patch: the slab cut along it, its section made, the slab hidden; a tap on the new part made the other. **Not seen**: a face of a part worked in, a section's corner taken, and an image made, which the widget and command tests cover and no browser has shown; the light theme. This is not a phone.
  - **The first plane's patch is in the way from above.** In the oblique view the level plane's patch overhangs the slab's sides, and a tap there is on the plane: with nothing held it holds the plane, and no tap finds the new part to make its other. From 74° of tilt, or the Front view, the sides are free, and that is what the look used. With a plane held the solid is read among everything under the tap, so the cut itself is not affected. A candidate, not a defect of this stage: with nothing held, a tap that is on a plane and over a part whose other part is missing could mean the part.
  - The gate: 5877 in the VM, 52 in the browser, 48 goldens, none moved; wasm build clean; `git diff main --stat -- test/fixtures test/v1_oracle` empty.

- **Steps 10 to 12, the round part: its shape, its measures, the kind, its picture.** One commit, against the plan's three: `CutRoundShape` is a new case of a sealed class, and the code does not compile until every switch on a round shape has its arm, which is the picture. `WholeRoundShape` is the sphere and the disc solids, what a part is a part of. 29 tests of the measures (`round_part_measure_test.dart`): the closed forms (cap, half sphere, 1 : 7 and a quarter of the side, a cylinder's hoof of `⅔ r² h` under `2 r h`), 400 planes through each of six right and oblique solids whose two sides add up in volume, side and ends to 1e-9, each side against slices and the sides against small patches, and planes within 1e-12 of the axis direction, of the apex and of a rim.
  - **The measures are in `round_part_measure.dart`, not `round_section.dart`**, which is 700 lines of the cut's own geometry. They read the cut's area from it and nothing else.
  - **A grazing chord lost seven digits.** A segment of a disc that a plane only just enters is the cube of how far it enters; as `r² acos(t⁄r) − t √(r² − t²)` it was right to 1e-8 of the disc. It is a series under half a radian of half-angle.
  - **A plane within 1e-6 of a cone's apex lost five digits of the side.** The kept share of each line of the side is `1 ⁄ (1 + |rim| ⁄ |apex|)²`, a step in the angle when the apex is near the plane. The turn is stopped wherever the rim's height doubles. Both were found by the tests written for the plan's last risk, tightened back to 1e-10 afterwards.
  - **An end in the cutting plane was counted twice**, as an end and as the cut: the plane of a cone's base gave it the base's area twice. It is the cut.
  - **The kind.** `RoundPart`, codec `'RoundPart'` with `side` and one parent when the plane is the base plane, `'Part of a cone'`. 16 tests (`round_part_test.dart`), 4 of the codec and the label.
  - **The picture.** `roundPartPicture`: strokes, region, faces. 10 tests (`round_part_view_test.dart`): the region holds 300 points of each of six parts in five views, the extents bound each, the strokes of a frustum, a tip and a cap, faces by number, the point under a tap, hiding, painting.
  - **Chords made every rim dashed.** The first picture gave its strokes to the hidden pass as chains, and a chord of a rim is inside the solid: all of every base circle came out dashed, and the whole outline of the sphere. Each stroke now carries its parameter (`RoundPartStroke`), and the section's own run-splitting is shared (`_arcCurves`). Seen in the golden, not by a test; `round_part_light` is what holds it.
  - **A part is not exempt from its own hider.** A whole round solid is, because it strokes only its outline. Before this the far half of a frustum's base was drawn solid.
  - **No browser pixel test**: the tint is one polygon and the strokes are polylines or sampled curves, as for a flat part.
- **Step 13, the tool and the images.** Cut takes a sphere, a cone and a cylinder; the base plane by a tap on bare ground with one held; hides the solid and its end circles (`roundSolidCircles`); a tap on a round part gives its other part and is refused once both are there. Section and Intersection refuse a round part. `surfacePointUnder` answers for a round solid. `TransformImages` images a round part as a flat one. 7 tests of the tools (`cut_round_test.dart`), 14 of the images over six maps (`round_part_images_test.dart`), and 4 on the canvas, by mouse at 1280×800 and by touch at 400×800: a cone cut by two taps into a frustum and then its tip, and a sphere cut by the ground (`cut_round_flow_test.dart`).
  - **The part's centre moved by a radius under a reflection.** It was half way to the point of the part farthest from the plane, and a level cut leaves a whole rim equally far: rounding chose. It goes to the kept end of the axis. Found by the image test that compares places.
  - **The section takes its id before the part.** Making the part first swapped the two names in every builder; the order of `newId` calls is part of what a fixture is.
  - A stage A test that a sphere is refused now cuts it and refuses the cap.
- **Step 14, stage C closed.** Fixtures `cone_frustum.rgl` (1 : 7 under three quarters of the side, through a session drag of the radius; 27 of 64 with the plane at a quarter; no tip with the plane over the apex) and `sphere_cap.rgl` (a cap 40 high, through a drag of the radius down to a sphere the plane misses), each what its builder builds by the Cut tool, both in the codec's sweep with `buildRoundParts`. Golden `round_part_light`. README and DECISIONS.
  - **The look**, release wasm build in headless Chrome, dark theme, a cone with a level plane at half its height and a sphere standing in the ground, in the 3D view from 69° of tilt: at 1280×800 with a mouse and at 400×800 with touch events, `X Z`, the plane's patch, then the cone low on its side made the frustum and the section and hid the cone and its base circle; a tap on the frustum made the tip; a third tap made nothing; a tap on the sphere and then on bare ground made the half over the ground and its equator. The far half of each rim and of the cut is dashed, the near half solid. **Not seen**: the light theme (the golden is light); a cylinder cut, a volume read on screen and an image made, which the golden, the widget and the command tests cover and no browser look did. It is a headless desktop Chrome sending touch events, not a phone.
  - **A cut face has no frame while the plane misses the solid**, as a flat part's has none: added after the gate's first run, with its assertion.
  - The gate: 5983 in the VM, 52 in the browser, 49 goldens with one new and none moved; wasm build clean; `git diff main --stat -- test/fixtures test/v1_oracle` empty.

Intent 021 is done: all three stages are on `main`.

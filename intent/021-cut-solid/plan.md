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

Nothing yet. The next session starts at step 1 once the plan is approved.

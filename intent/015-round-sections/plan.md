# Plan: a plane cuts a cone and a cylinder

Written 2026-12-25 from [spec](spec.md) · Status: built and merged 2026-12-25, both stages · Branch: `intent-015-round-sections`

Two stages. Each ends green on the full gate, with a look, and merges to `main`.

- **Stage A — sections.** The cut, the object, the drawing, the area, the glued point, the tool.
- **Stage B — a line's meets.**

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/round_section.dart` | new: `RoundCut`, its edges and pieces, `cutDiscSolid(shape, frame)`, the conic, the area, the name | A |
| `lib/domain/construction/objects/round_section.dart` | new: `RoundSection` | A |
| `lib/domain/construction/geo_object.dart` | `GeoCircle.ownParameter`, null by default, and the interface it returns | A |
| `objects/point_on_object.dart`, `objects/locus.dart`, `construction.dart`, `lib/domain/tools/drag_session.dart` | ask `ownParameter` first | A |
| `objects/area_measurement.dart`, `length_measurement.dart`, `text_evaluator.dart`, `style_traits.dart`, `lib/domain/prover/hypotheses.dart` | an arm each | A |
| `lib/domain/tools/section_tool.dart`, `intersection_tool.dart`, `point_resolution.dart`, `distance_tool.dart` | the cut; the base plane; no glue without a curved edge; no length | A |
| `lib/domain/tools/tool.dart`, `active_plane_chip.dart` | `ScopeRefusal.noRoundSection` and its sentence go | A |
| `lib/application/persistence/construction_codec.dart` | `RoundSection`; then `LineSolidIntersectionPoint` | A, B |
| `geometry_painter.dart`, `screen_figure.dart`, `canvas_hit_tester.dart`, `curve_ink.dart`, `fit_viewport.dart`, `plane_patch.dart`, `label_anchor.dart` | an arm each, over one shared polyline | A |
| `object_kind_label.dart`, `object_tree_panel.dart` | the names; the Conics header | A, B |
| `lib/domain/math/round_shape.dart` | `DiscSolidShape.meetLine`; `span` untouched | B |
| `objects/line_solid_intersection_point.dart`, `space_incidence.dart` | new kind; its `liesIn` rule | B |
| `README.md`, `docs/DECISIONS.md` | the cones-and-cylinders bullet; a section of its own, and "Section refuses a cone and a cylinder" replaced | A, B |

## Order of work

**Stage A**

1. **The kernel's cut.** `cutDiscSolid` with arcs, loop, conic, area and name. Tests: the three acceptance fixtures; each row of the intent's table, right and oblique; seeded random solids and planes, holding every edge point to the plane and the surface, the loop to `DiscSolidShape.contains`, the area to a count, and the arcs' points to the conic; the four rounding-scale questions, each from both sides (1e-15 is the exact case, 1e-6 is not); a touch and a miss give null.
2. **The object, saved.** `RoundSection`, the codec, the measurement and text arms, `hasFill`, the prover arm, the label and tree. Tests: a drag of the plane through every shape and back; undefined and returned; the round trip; `len` and `radius` refuse; an older reader's refusal is the unknown type.
3. **The parameter.** `GeoCircle.ownParameter` and its five readers. Tests at `DragSession` and command level: glue by a tap; slide to each end and back; drag a point of the plane with a glued point on it, commit, undo and redo to the bit; one arc to two and back; through the apex and back; a locus driven along a whole ellipse and along one arc; an intersection on the section traced through a drag. The existing suites for circle and conic hosts pass unedited.
4. **The picture.** The shared polyline and the presentation arms. Tests: each site in the spec's table; edges dashed behind their own solid and behind another; no drawn point outside the solid's outline, at small and deep zoom. New golden `round_sections_light`; no other golden moves. A browser case for the fill and the dashes.
5. **The tools.** Section, Intersection's plane arm, `resolvePoint`, Distance, and the refusal removed. Tests: both orders; the base plane; the repeated cut; the solid's own base plane; a tap on a triangle's side with the Point tool. Widget tests with mouse and at phone size with touch.
6. **Stage A closes.** Fixture `test/space_fixtures/round_sections.rgl`, README, DECISIONS, the look, the gate, merge.

**Stage B**

7. **`meetLine` and the kind.** Tests: against `span` on seeded random lines; through the side twice, side and end, both ends; along a line of the side, across an end; a touch; a parameter origin 1e6 away; the codec; `liesIn`.
8. **The Intersection tool's arm**, sharing the sphere's choice of branch. Tests as the sphere's: nearer meet first, then the other, then nothing; mouse and touch.
9. **Stage B closes.** README, DECISIONS, the look, the gate, merge; candidates and status in `intent/README.md`.

Commits are one a step, or two where a step has a domain and a presentation half. Nothing reaches a user before step 5, so a half-taught kind is never on `main`.

## Risks

| Risk | What is done about it |
|---|---|
| A reader of `GeoCircle` is missed and takes the whole conic | The spec's table; `GeoCircle` is read in 66 files, and step 2 begins by reading each and writing here which need nothing |
| The change to the drag engine moves an existing drag | `ownParameter` is null for every existing kind and is asked in one place per file; the old suites pass unedited |
| A glued point jumps between two arcs | The clamp goes to the nearest arc by angle; tested both ways through the change |
| A sharp hyperbola draws or dashes coarsely | Flatness splitting; hidden-ink steps measured in pixels along the curve; a golden and a test at 1e-3 and 1e-6 from the apex |
| Frame time with several sections | Measured on the fixture with hidden ink on, beside the sphere's 50 µs a circle, and recorded here |

## Proof

- **The gate**, at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage. The parts are independent and run side by side.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**: the release build in a separate headless Chrome, at 1280 with a mouse and 400×800 with touch: a cylinder cut at a slant, its plane dragged until an end cuts it, and back; a cone cut to each of its five shapes; a point slid along an edge to its end; the area; an orbit; in stage B, a line through each solid. What was not seen is written down.

## Progress and gotchas

- **Step 1, the kernel's cut.** `RoundCut`, `cutDiscSolid`, `discSolidConic` in `round_section.dart`; 28 tests. The oracle for the area is `DiscSolidShape.span` along 4000 parallel lines of the plane, which shares nothing with the cut: 600 random solids and planes, bases in any plane, and where there is no cut, no line of the plane goes in.
  - **The harness had a wrong coefficient**, −4/35 for −6/35, in the cap ratio's series at the parabola. It was too small to move any figure the spec quotes. The Dart sums the series from its recurrence, 16 terms within 0.1 of the parabola, and is held to the circle's closed form to 1e-14.
  - The rounding scale is `sectionLoops`' own: 1e-12 of the coordinates' extent, not of the solid's size alone, since that is where the last bit of a height comes from.
  - The section's point at a complex θ, the nearest θ and the clamp are left to step 3, with their first reader.
  - Gotcha: the harness runs from a file, not from stdin, which its worker processes cannot read again. It hangs otherwise.
  - The gate in three parts side by side (`test/domain`; the rest of the VM suite; `test/web`) takes 75 seconds.
- **Steps 2 and 3 together**, since the object's parameter is in the object: `RoundSection` with its codec, area, labels and tree header; `CurveParameter`, `GeoCircle.ownParameter` and its readers. Tests: 11 in the object's file, 14 at gesture and command level (`round_section_drag_test.dart`), one tree test, and `buildRoundSections` in the codec's round-trip sweep. No existing test was edited.
  - **The member is `ownParameter`**, not `sweep`, which is an arc's angle already. A section always answers it, empty while there is no curved edge: a null would have sent a triangle on to the pencil angle of its line pair. `GeoCircle.isClosedCurve` came with it, for the two places that asked `angularExtent == null` to know whether a locus closes.
  - **The readers of `GeoCircle`, gone through.** Needing an arm in the domain: area, length, the text functions, `isCircleByConstruction`, the five of the parameter, and `resolvePoint`, which came forward from step 5 because `PointOnObject.near` throws on a triangle. Right as they are, because they read the conic: tangent, polar, circle centre, intersection. Refusing by themselves, because they read `circle`: a base for another solid, the macro tools. Not reached: transforms, which take listed kinds. Left for step 4: the painter, screen ink, both hit tests, curve ink, fit, patch, label. For step 5: Distance.
  - **`hasFill` needed nothing**; the spec's table had listed it and was corrected.
  - **A slide stays on its own arc of two**: the nearest point and the stop at an end are both asked of the arc the point began on.
  - A step to an end is taken from the angle itself and stays on its turn. An end's own number can be a whole turn away, and a traced slide to it would go round through the part that is not there.
  - A text about a section hangs from its centre of mass, which goes smoothly through a change of shape; a mean of the corners would jump.
- **Step 4, the picture.** `roundSectionOutline` (a tenth of a pixel) is the one polyline of the stroke, the halo, the fill and the screen ink; `RoundCut.farthest` gives exact extents to fit, the patch and the marquee; the label hangs from the centre of mass, with the area's text. 18 domain and view tests by shape and zoom, four pixel cases and a dash case run in the VM and in Chrome, and the golden `round_sections_light`; the other 44 goldens did not move.
  - **Hidden ink does not step by θ** as the spec had it, but by pieces split until each is a step long. The samples are then even along the edge by construction, and the tip of a sharp hyperbola is one of them. Pieces out of view are dropped before they are split, so the work is bounded at any zoom.
  - **The stroke is clipped to the view**, as a locus is; its clipper moved out of the painter to `clip_runs.dart` and is shared.
  - The oracle for the dashes is the outward normal: on a convex solid a point of the side is seen exactly where it faces the viewer. Held at 1e-3 and 1e-6 from the apex too.
  - The hit test in the plan view asks the cut for its nearest point and not a polyline, since it has no scale to flatten at.
  - **Frame time**, three sections on 1280×800, unoptimised in the test VM: 0.95 ms with them and 0.48 without; 0.93 and 0.14 at 200 times the zoom. A recompute is 3 µs.
- **Step 5, the tools.** `newSolidCut` (`solid_cut.dart`) is the one answer of Section and Intersection to a plane and a solid, for polygons and spheres too; the refusal and its sentence are gone. Tests: both tools in both orders, the repeated cut, the base plane, the solid's own planes; and on the canvas, at 1280×800 with a mouse and 400×800 by touch: the cut, a point put on the curve and slid past its end, a free point on the straight edge, the area.
  - **A cylinder's far end is refused too**, while its circle is drawn there: the kernel gives a circle for a plane in an end, and it would lie on the one that is there. The spec named only the base.
  - **Intersection reads only what is on top**, as it always has, so with a cone held the plane is tapped where its patch shows past the cone. Section takes it from under the cone.
  - The DECISIONS section went in here, with the code that makes it true, and not in step 6.
- **Step 6, stage A closed.** The fixture `round_sections.rgl` with three tests, two glued points in the builder and the golden, the README bullet. The gate: 3145 and 1636 in the VM, the browser suite, 45 goldens, the wasm build.
  - **The look**, in the release build in headless Chrome. Seen at 1280 with a mouse: a cylinder cut at a slant from the menu, its plane raised by the handle until the far end cuts it, and brought back; the figure turned; a point put on a parabola and slid past its end, where it stops; a free point on the straight edge; the area. A cone's circle, ellipse, parabola, hyperbola and triangle, and a hyperbola 0.01 from the apex, were loaded one by one and not dragged from one to the next. Seen at 400×800 with emulated touch: the cut from the menu, and a slide to the edge's end.
  - **Not seen**: the area and the orbit by touch, a real finger, Firefox, Safari. The area by touch has a widget test.
  - The name of a section and its area sit on each other, as a polygon's and a circle's do: both hang from one point, and Declutter labels moves them.
  - Gotcha for the next look: a touch drag that begins with steps shorter than the touch slop did not slide the point, and one with longer steps did. The likely cause is the long press, whose time runs out while the script waits between steps; it was not traced.
- **Steps 7 and 8 together**, the kind and its tool. `DiscSolidShape.meetLine` (12 tests, among them 20,000 random lines held to `span`, 4000 lines of the side and 4000 across an end of random oblique solids), `LineSolidIntersectionPoint` (10 tests), the codec, `liesIn`, the names in the tree, and one `_lineSolidMeet` in the Intersection tool for a sphere, a cone and a cylinder; the sphere's tool tests pass unedited. On the canvas at 1280×800 with a mouse and 400×800 by touch: the meet by the tap, then the other, then nothing.
  - **A cone's line is measured from the foot of its apex**, not of the solid's centre as the spec had it; a cylinder's from its middle. From the apex the side's equation is homogeneous, so how near the line passes to it is read from a small vector. A line a millionth beside the apex is right to 1e-13.
  - **The rounding scale takes in the line's own origin**: from 1e6 away the point itself is only good to 1e-10.
  - A first guess at a failing test was wrong and the test was at fault: a line tilted up far enough goes over the near rim and misses, which the test had not allowed for.
- **Step 9, stage B closed.** The fixture `solid_meets.rgl`, its meets checked against numbers worked out by hand and through a drag off both solids and back; README; the look.
  - **The look**, release build, headless Chrome. At 1280 with a mouse: a line and a cone, then the cylinder, each meet by its tap; a third use makes nothing; an end of the line raised by its handle and brought back; the figure turned, with the line dashed inside both. At 400×800 with emulated touch: the same taps on each solid. **Not seen**: the line dragged clean off a solid (tested, not looked at), a real finger, Firefox, Safari.
  - By touch, a tap on a solid within 16 px of its base circle takes the circle, and Intersection with a line held then does nothing. Curves have always ranked above solids; the same tap on a sphere has no circle in the way.

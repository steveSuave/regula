# Plan: arcs of great circles, and triangles on a sphere

Written 2027-01-02 from [spec](spec.md) · Status: approved 2027-01-02, with the spec's seven decisions as recommended; done: stage A and stage B merged to `main` 2027-01-02 · Branch: `intent-031-great-circle-arcs`

Two stages. Each ends green on the full gate, with a look, and merges to `main`, which deploys it.

- **Stage A — the arc**: drawn by two taps, holding its side under a finger, glued to, met, dashed, measured, saved.
- **Stage B — the triangle**: three taps, the tint, its area and its angles.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/construction/geo_object.dart` | `ArcExtent`: a start angle, a sweep, `containsAngle` | A |
| `lib/domain/construction/objects/arc.dart` | Implements `ArcExtent`; nothing else | A |
| `lib/domain/construction/objects/great_circle_plane.dart`, new | The scaffolding plane, its flag and its memory | A |
| `lib/domain/construction/objects/great_circle_arc.dart`, new | The arc on its sheet | A |
| `lib/domain/construction/arc_hold.dart`, new; `construction.dart` | The hold, and `setArcWay` | A |
| `lib/domain/commands/set_arc_way_command.dart`, new | The longer way, one command | A |
| `lib/domain/tools/drag_session.dart`, `space_slide_session.dart`, `sphere_slide_session.dart`, `side_slide_session.dart`, `lift_session.dart` | Take the hold at the start; give it up in `end` and `cancel` before the roll-back | A |
| `lib/domain/construction/space_incidence.dart`, `incidence.dart` | `liesIn` the plane; `isCircleOf`; the points an arc is drawn through | A |
| `lib/domain/tools/great_circle_arc_tool.dart`, new; `tool.dart` | The tool | A |
| `lib/domain/tools/transform_images.dart`, `transform_equivalence.dart` | The image of an arc with its sphere; a refusal without | A |
| `lib/domain/construction/text_evaluator.dart`, `style_traits.dart` | `Arc` arms read `ArcExtent` | A |
| `lib/application/persistence/construction_codec.dart` | Four types; the kinds with no sheet; the check on the ends | A, B |
| `lib/application/providers/tool_provider.dart` | The tools; `setArcWay` from the inspector | A, B |
| `lib/presentation/canvas/geometry_painter.dart`, `curve_ink.dart`, `screen_figure.dart`, `canvas_hit_tester.dart`, `space_hit_tester.dart`, `label_anchor.dart` | `Arc` arms read `ArcExtent`; the tint and its hit test | A, B |
| `lib/presentation/panels/attributes_inspector.dart`, `object_kind_label.dart`, `object_tree_panel.dart`, `toolbar.dart`, `geometry_menu.dart` | "The longer way"; the names; the menu items | A, B |
| `lib/presentation/shortcuts/shortcut_table.dart`, `cheat_sheet.dart` | Two chords | A, B |
| `lib/domain/projective/space/sphere_triangle.dart`, new | Excess, area, angles, inside, the two parts as seen | B |
| `lib/domain/construction/objects/spherical_triangle.dart`, `arc_angle.dart`, new | The triangle and the angle between two arcs | B |
| `lib/domain/tools/spherical_triangle_tool.dart`, new; `angle_tool.dart`, `area_tool.dart` | Three taps; an angle by a tap inside or by two arcs; the area | B |
| `lib/domain/construction/objects/area_measurement.dart` or `face_area_measurement.dart` | Reads a spherical triangle; step 10 says which | B |
| `docs/DECISIONS.md`, `README.md`, `intent/README.md` | A section per stage; the features; status | A, B |

`CLAUDE.md` does not change: no stored number is added to what a gesture sets.

## Order of work

**Stage A**

1. **The readers.** No code. Read and list here, with what each needs:
   - every arm that names `Arc`, `Sector`, `CircleSegment`, `SphereSectionCircle`, `SphereMeetCircle` or `angularExtent`;
   - every place that lists or picks planes, against `FacePlane` and `isInternal`;
   - where each of the five sessions starts, ends and cancels, and whether anything else previews by mutating directly (the attribute session, a tool's preview);
   - how `resolveSpacePoint` glues to a circle of another sheet, and what a tap on a sphere hands a two-point tool;
   - which `X` chords are free.
   Record the baseline: analyze, and the number of VM and browser tests.
2. **`ArcExtent`.** `Arc` implements it and the arms that only read an extent take it. No behaviour changes. Proof: the whole suite unedited, all goldens identical.
3. **The plane and the arc.** `GreatCirclePlane`, `GreatCircleArc`, `liesIn`, `isCircleOf`. Tests:
   - the arc's ends are the two points, to rounding, on spheres of radius 1e-3 and 1e6, and a million units from the origin;
   - at rest the sweep is below π, or above it with `long`; the two are the same circle and add up to it;
   - ends 1e-9 short of opposite: a defined arc through both, a half circle long; exactly opposite and exactly together: undefined, and defined again a step later;
   - property, with `glados`: for any two directions the arc's middle is along `a + b` at rest, and every point of it is at the radius from the centre;
   - the sphere undefined and back; an end undefined and back;
   - `PointOnObject` on the arc stays in the extent and on the sphere, and `onSphere` knows it; `LengthMeasurement` reads radius times sweep.
4. **The hold.** `ArcHold`, the construction's counter, the five sessions. Tests, at session level for each kind of end the figure can have (glued to the sphere, glued to a section circle through the other end, an intersection, a through point of the sphere):
   - an end carried through the opposite place: the arc's middle moves less between two frames than the end does, and the sweep passes π;
   - a point glued to the arc is carried continuously through the same drag;
   - at `end` the arc is the shorter one, the command is the move alone, and undo and redo give the bytes of before and after;
   - `cancel` leaves the document's bytes as they were;
   - two ends passed through each other: the arc stays short;
   - after `end` and after `cancel` of every session, nothing is held; an undo under the gesture is survived;
   - a planar document dragged with and without the change is bitwise the same (the existing drag suites, unedited).
5. **The file and the longer way.** Tests: the round trip, bytes equal; the new kinds in the round-trip sweep; a plane whose end is not on its sphere is a format error; the version stamped is the one stamped without them; `SetArcWayCommand` applied, undone, redone; `setArcWay` on another kind throws.
6. **The tool.** Tests: two taps on bare sphere, one command, one undo; two existing points of the sphere; a point of another sphere and a free point, each refused with the reason; the same pair twice, refused; a point on the meet of two spheres takes the sphere under the tap; a planar document's tools unchanged.
7. **Drawn, picked, named, imaged.** The painter and hidden ink through `ArcExtent`, the hit test, the label, the tree, the kind label "Great-circle arc", the inspector's switch, the menu item and the chord, the image with its sphere under each of the five maps and the refusal without. Widget tests at 1280×800 with a mouse and 400×800 by touch: the arc drawn by two taps; an end dragged round the sphere with the arc under it; the far half dashed. New golden `great_circle_arc_light`; no other golden moves.
8. **Stage A closes.** Fixture `test/space_fixtures/great_circle_arc.rgl`, dragged at session level; DECISIONS §"A great-circle arc holds its side under a finger"; README; the look; the gate; merge; `gh run list`.

**Stage B**

9. **The kernel.** `SphereTriangle`. Tests:
   - the octant triangle: excess π/2, three right angles;
   - property: the excess equals the three angles less π, and is unchanged by any rotation and any order of the corners;
   - a thin triangle, 1e-8 across: the area agrees with the flat triangle's to its digits;
   - three corners near one great circle: a sliver on one side, nearly a hemisphere on the other, and no inside exactly on it;
   - inside: the centroid direction is in, its opposite is out;
   - the two parts as seen: together they have the triangle's area, for views along each axis and random ones; a triangle wholly in front has no far part; each part's edge points are on the sphere.
10. **The kinds and the tools.** `SphericalTriangle`, `ArcAngle`, the triangle tool, the Angle and Area tools, `area` and `excess` in texts, the codec. Tests: three taps, one command, existing arcs reused; arcs that do not close refused; a side asked the longer way, and a side held the longer way under a finger, leave no inside and give it back; the angle at each corner against the kernel's; an angle by one tap inside, at the nearest corner; the file round trip.
11. **The tint.** The painter, the hit test, the tree and the names. Widget tests with a mouse and by touch: a tap inside takes the triangle, a tap on a point or an arc takes that, a tap inside with the Point tool makes a point of the sphere. New golden `spherical_triangle_light`, with a triangle that reaches round the outline; no other golden moves. A browser test in `test/web/` that the two parts meet the outline, since a fill is the rasterizer's.
12. **Stage B closes.** Fixture `test/space_fixtures/spherical_triangle.rgl`; DECISIONS §"A triangle on a sphere is three arcs and an excess"; README; the look; the gate; merge; the status row and the candidates in `intent/README.md`.

One commit a step, or two where a step has a domain and a presentation half.

## Risks

| Risk | What is done about it |
|---|---|
| A session keeps the hold, and every arc stays held | One object with one way in and out; step 4's test of every session's `end` and `cancel` |
| The hold changes how a planar figure drags | No planar kind reads it; the existing drag suites run unedited, bitwise |
| `ArcExtent` moves a pixel of an existing arc | Its own commit, all goldens identical |
| The scaffolding plane appears in a list or is made active | Step 1's list against `FacePlane`; a test that no panel and no picker names it |
| A traced drag's trial steps spoil the memory | Step 4 drags ends that are traced (an intersection, a point glued to a section circle) through the opposite place, and asks continuity frame by frame |
| The arc jumps at release and it looks like a fault | It is requirement 6; DECISIONS and the README say so, and the look checks how it reads |
| The tint leaves a gap at the outline, or differs between renderers | Two plain polygons, no clipping; the golden; the browser test |
| A tap inside a triangle steals taps meant for the sphere | Step 11's tests of the Point tool and of Segment inside a triangle |
| Stage B grows: angles, area, texts, a tint | It is a stage of its own; if the tint proves hard it closes with an outline and the numbers, and says so here |

## Proof

- **The gate** at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**, release build, headless Chrome, 1280 with a mouse and 400×800 with touch, in both themes:
  - stage A: an arc by two taps on a sphere; an end dragged round, and through the opposite place on a circle through the other end, then let go; a point glued to the arc and slid; the view turned so the arc passes behind; its length; the longer way switched on and off; undo of each;
  - stage B: a triangle by three taps; a corner dragged; the view turned so the tint goes round the outline; the area; an angle by a tap; a side sent the longer way.
  What was not seen is written down.

## Progress and gotchas

- **Before the plan** (2027-01-02), found while reading:
  - An `Arc` takes three points with values in one sheet, and a point glued to a sphere has none. So the composed form needs two adapters and a third point of a new kind, and its plane's frame turns over at the opposite place. That is why the arc is kinds of its own.
  - A drag session ends by rolling its preview back and then executing a command, two jumps. So the held side cannot be "whatever the last recompute was": the hold is explicit, and given up before the roll-back.
  - `LengthMeasurement`, `PointOnObject` and `hiddenAlongCurve` read any `GeoCircle` with an extent. The painter, the hit test and the label read `Arc` by name.
  - The `X` chords are nearly all taken. Step 1 finds what is left; a shifted second stroke is there if nothing is.
- **Baseline** (2027-01-02, before any code): analyze clean, 6,504 VM tests.
- **Step 1, done.** The readers:
  - `Arc` is named in some twenty arms. The ones that read only an extent: the painter's stroke and fill, `curve_ink`, `screen_figure`, the hit tester's box test and distance, the label anchor, the texts' length, the style traits. The ones that read its three points or its name: `incidence.dart`, the codec, the transforms' images and their equivalence, the kind label. `CircleSegment` extends `Arc` and comes first wherever it differs.
  - `LengthMeasurement`, `PointOnObject`, `Locus` and a cone's base read `angularExtent` and need nothing.
  - The area readers (`AreaMeasurement`, the texts' `area`) would have taken the new arc for a whole disc. Each got an arm that answers nothing.
  - Scaffolding planes are skipped by `isInternal` in the tree, the selection, the painter's patches, both hit testers, the label obstacles, the transforms and Delete. The codec leaves out a scaffolding object nothing visible is built on, so a plane whose arc was deleted is not saved.
  - Sessions: `DragSession` has three (translate, slide, text anchor; the last moves no geometry), and there are `LiftSession`, `SpaceSlideSession`, `SphereSlideSession` and `SideSlideSession`. All are started, ended and cancelled in `tool_provider.dart`. `AttributeSession` previews styles only.
  - `X` chords: every letter but `Q` is taken. Step 7 checks `Q`.
- **Step 2, done.** The spec's `ArcExtent` is an abstract class, `GeoArc`, and not an interface: `angularExtent` and `containsAngle` are the same code for both kinds, and a switch arm names a class. `Arc extends GeoArc`. All goldens identical.
- **Steps 3 to 5, done, in one commit**: the two kinds, the hold, the file and `setArcWay` lean on each other's tests.
  - **The middle is built from the frame and the half angle**, not from the sum of the two directions, which has no direction left near the opposite place. The held side is the sign of the last middle against the shorter arc's.
  - **The hold count is on `KernelFrame`.** A plane has to read it in `recompute`, and the frame is the one thing every object of a construction already shares.
  - **A session that ends where it began rolls nothing back** (a lift back to its height, exactly), so an arc it had carried the long way round would have stayed. The last hold given up recomputes such planes. Tested with a hold taken by hand.
  - **The provider could have leaked a hold**: `endDrag` ended the first live session and dropped the others unended, and a start overwrote a live session. A start now drops what is live through its cancel, and an end cancels the rest.
  - **A command's undo and redo are compared by the bytes of the document** in `great_circle_arc_codec_test.dart`, since the codec came in the same commit.
  - **Not done from step 4's list**: ends that are an intersection, and a through point of the sphere dragged as a free point. The traced slide is run with an end glued to a section circle through the other end (the through point), which is the case that passes exactly through the opposite place.
  - The figure `buildGreatCircleArc` is in the round-trip sweep. Its fixture file comes at step 8.
  - 6,545 VM tests.
- **Steps 6 to 8, done, in one commit.**
  - **The tool** is `GreatCircleArcTool`, chord `X Q`, in the Space menu before Cone. A point on no sphere, or two points that share none, is refused with a line in the chip ("An arc needs two points of one sphere") and the first point is kept. An arc that is there already is not made twice.
  - **The image of an arc** is built by `_rebuildGreatCircleArc` in `transform_images.dart`: a new plane from the image sphere and the images of the ends, the same way round, made beside the arc. `hasImage` asks for the sphere in the figure. `_restsOnImages` also asks that the images of the ends are on the image sphere by construction (`onSphere`), since that is what a file asks of an arc when it is read; where the incidence is not known, the arc is left behind and counted. `needsSheet` leaves the arc out: its plane is of its own making.
  - **The golden's figure was moved** so that the short arc faces the goldens' camera; the first figure had it round the back.
  - **The texts' length of an arc and its lack of an area** are tested through `LengthMeasurement` and the fixture, not at the evaluator.
  - Fixture `test/space_fixtures/great_circle_arc.rgl` is what `buildGreatCircleArc` builds, checked byte for byte, and dragged at session level.
  - 6,581 VM tests.
- **Stage A closed** (2027-01-02). Analyze clean, 6,581 VM tests, 64 browser tests, the wasm build, nothing changed under `test/fixtures` or `test/v1_oracle`.
  - **Looked at in headless Chrome**, the release build, with a mouse at 1280×800 in both themes and with touch events at 400×800: the fixture's figure; an end dragged to the outline and the other dragged past the place opposite it, where the arc stays on its side and grows past half the circle (369 on a sphere of radius 100), and is the shorter arc again when the finger is lifted (259); the tool by `X Q` and two clicks; the inspector's switch, with the far part dashed. Not looked at under a finger on a phone.
  - **Seen and left**: the length's value is written on the arc's middle, so the arc passes through the number. Every length of a curve is placed so.
  - **One wasm build hung** in `wasm-opt` for 25 minutes, run straight after the browser suite in one shell line. Stopped and run again alone it took 43 seconds. Not explained.
- **Step 9, done.** `SphereTriangle` in `lib/domain/projective/space/`. The part facing a viewer has at most four corners, not six: a triangle whose sides are shorter arcs is within a half sphere, and one great circle cuts it once. The spec's table said six.
- **Steps 10 and 11, done, in one commit**: the kinds, the tools, the tint and their tests lean on one figure.
  - **`ArcAngle` always stores which end of its first arc it is at** (`atEnd`), and not only when the two arcs share both, as the spec's table had it. One rule for a reader.
  - **The chord is `X ⇧ Q`**, beside the arc's `X Q`.
  - **The Angle tool knows where a tap inside a triangle is from `surfacePointOn`**, the place on the near side of the sphere. For a triangle round the back it is carried to the far side along `viewDirection`, which `ToolInput` already had. The corner is the nearest on the sphere, not on the screen.
  - **A tap on an arc with the Angle tool now waits for a second arc**, where it used to start an angle over three points at a point glued there. A tap on a point still starts one.
  - **The tint is painted with the patches** (`_paintPatches`' list), just in front of its sphere's own tint, so it is under every stroke whatever the order of the objects. The triangle's own stroke is skipped in `_paintObjects`; its halo runs along its sides from `screenInkOf`.
  - **Near the outline the two parts are over each other on the screen.** The surface folds there, so the part behind is seen through the part in front and the tint is both. The pixel test first expected a band of the far tint alone and was wrong.
  - **A tap below the base plane lands on the ground, not on the sphere**, for every tool that makes points: the part of a sphere under the active plane is behind it. The widget test's triangle is on the part above. Not new, and not looked into.
  - **`excess` is in degrees**, as every angle in a text is. The spec said "the document's angle unit"; there is one unit.
  - **The fixture's triangle does not show its name**: it would be written where its area is. The tool hides the name of what it makes, as for every region.
  - **Not done from the plan**: the image of a triangle under a transform (left out by the spec); "the candidates in `intent/README.md`" got one line.
- **Found in the look, fixed in a commit of its own: ink on a sheet seen edge-on.** A side of the triangle whose ends lined up with the centre on the screen was dashed whole though it was in front. `curveInkOf` read each point's depth back off the screen through its sheet, and a plane within `pickFloor` of edge-on answers with its origin's depth, the centre of the sphere. It is now read through space (`CanvasViewport.depthOnSheet`). The golden `round_solids_below_light` moved: the base of a cone in a plane seen nearly edge-on had been dashed from below, where the test's own comment says the bases are whole. The hit test still compares sheets by `sheetDepthAt`; a segment in a plane seen edge-on was not looked at.
- **Stage B closed** (2027-01-02). Analyze clean, 6,636 VM tests, 74 browser tests (ten of them the tint's pixels), the wasm build, nothing changed under `test/fixtures` or `test/v1_oracle`.
  - **Looked at in headless Chrome**, the release build, with a mouse at 1280×800 in both themes and with touch events at 400×800: the fixture's figure with its tint, its angle, its area and its text; a tap inside taking the triangle, its halo along the three sides; the tool from the Space menu and three clicks; a side carried the longer way round, where the tint goes and the text reads "area ?, excess ?", and the triangle back when the finger is lifted; a corner dragged by touch. Not looked at under a finger on a phone, and the shifted chord was not pressed in the browser, where the driver cannot send it; a widget test in `toolbar_test.dart` presses both chords.

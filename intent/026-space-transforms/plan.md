# Plan: objects of space can be moved, mirrored and turned

Written 2026-12-31 from [spec](spec.md) · Status: done 2026-12-31, all five stages; approved the same day, with shortcuts for the two new tools · Branch: `intent-026-space-transforms`

Five stages, in the order accepted with the intent. Each is merged to `main` when complete, which deploys it, and each is useful by itself.

## Files that change

| File | Change |
|---|---|
| `lib/domain/projective/space/space_transform.dart`, new | A similarity of space: the five maps, applied to a position and a frame |
| `lib/domain/construction/objects/central_reflection_point.dart`, `homothetic_point.dart` | A value in space, by `TranslatedPoint`'s gate |
| `lib/domain/construction/objects/plane_reflected_point.dart`, `axis_rotated_point.dart`, `image_plane.dart`, new | The three kinds |
| `lib/domain/construction/space_incidence.dart` | Requirements 8 and 9 |
| `lib/domain/tools/transform_images.dart` | The two transforms; points, lines, planes, spheres, solids; later circles and round solids; `hasImage` asks whether the gesture leaves the sheet |
| `lib/domain/tools/transform_object_tool.dart` | Scope; the ground rule; the plane and the axis as parameters; `seenThrough`; the turn's sense |
| `lib/domain/tools/transform_equivalence.dart` | The new kinds |
| `lib/domain/tools/solid_tool.dart` | The prism's far corners and a solid's edges as functions `TransformImages` shares |
| `lib/domain/tools/tool.dart`, `plane_scope.dart`, `plane_target.dart` | `seenThrough`, `viewDirection`, the ground rule, two refusals |
| `lib/application/providers/tool_provider.dart` | The whole selection for a tool of space scope |
| `lib/application/persistence/construction_codec.dart` | Three types |
| `lib/presentation/canvas/` (input building, `active_plane_chip.dart`) | `seenThrough` and `viewDirection` filled in; the refusals' words |
| `lib/presentation/panels/toolbar.dart`, `lib/main.dart`, `lib/presentation/shortcuts/shortcut_table.dart` | Two Space menu entries, the angle dialog, `X F` and `X W` |
| Kind lists: labels, object tree, style traits, hit test, painter | The new kinds wherever a kind is switched on |
| `docs/DECISIONS.md`, `README.md`, `intent/README.md` | The rule in space; the feature; status |

## Order of work

**Stage 1: a tap on a solid never starts a point behind it** (requirement 1)

1. **Baseline**: analyze, VM suite, browser suite. Counts recorded here.
2. **`ToolInput.seenThrough`**, set by `PlaneScope` with the ground rule, and read by the transform tool at its first slot: `ToolRefused`. Tests in the domain: a solid, a sphere, another plane's patch; the active plane's patch and the face being worked in still take a new point. One test through the notifier for the message.
3. **Gate, a look in headless Chrome, merge, check the runs.**

**Stage 2: translate, reflect in a point and dilate, in space** (requirements 2, 6 to 12)

4. **`SpaceTransform`**, with tests: each map on points and frames, inverses, the determinant's sign.
5. **`CentralReflectionPoint` and `HomotheticPoint` in space.** Tests: the value with a lifted source, a lifted centre, both; the planar value bit for bit when nothing is lifted; a planar degeneracy still undefined.
6. **`ImagePlane` and the `liesIn` rules**, with the codec's type and its round trip. Tests: the frame under each map; requirement 8 for an image and for a held point; the "same transform" test against near misses; requirement 9.
7. **The tool takes space**: scope, the ground rule, parameter taps on any point, no point from an unplaced tap. The 40 tool tests pass untouched; new ones in a 3D document.
8. **`TransformImages` in space**: lines, polygons and angles over lifted points; planes; spheres; pyramids and prisms with their edges. Tests per kind and transform, each checked against `SpaceTransform` applied to the source, at rest and after a drag. Fixture 4.
9. **The figure**: the notifier offers the whole selection; what has no image is counted. Tests through the command stack.
10. **Kind lists, DECISIONS, gate, a look, merge.**

**Stage 3: reflect in a plane** (requirement 3)

11. **`PlaneReflectedPoint`**, codec, equivalence, held in place when in the mirror.
12. **The tool, the menu entry and `X F`**: the plane or a face as the second tap. Fixtures 1, 2 and half of 5.
13. **Gate, a look, merge.**

**Stage 4: rotate about a line** (requirements 4, 5)

14. **`AxisRotatedPoint`**, codec, equivalence, held in place when on the axis.
15. **`ToolInput.viewDirection` and the sense**; the tool, the dialog, the menu entry and `X W`. Fixture 3 and the rest of 5.
16. **Gate, a look, merge.**

**Stage 5: circles in a plane of space, cones and cylinders**

17. **A circle's image in the `ImagePlane` of its sheet**, over adapters. Tests per circle kind and transform against the source's centre and radius carried by `SpaceTransform`.
18. **`Cone` and `Cylinder`.** Tests: volume kept, or times |k|³; a section of the image.
19. **Gate, a look, merge, close the intent.**

## Risks

| Risk | Answer |
|---|---|
| The space scope changes what a planar gesture builds in a tilted plane | Step 7 runs the existing transform tests in tilted planes untouched. An object that reached the tool through an adapter now reaches it as itself; requirement 9 is what lets the next planar tool take the image. If a test shows a figure that is worse off, the plan says so before going on |
| The ground rule in two places drifts | One function, used by `planeTargetOf`, `PlaneScope` and the tool |
| `liesIn` says yes wrongly | Step 6's near-miss tests and the property test in the spec's concerns |
| A `VertexAngle` read in space is unsigned, so a mirror cannot get it wrong; one read in a sheet is not | Step 8 checks which it is for each transform before choosing whether arms swap |
| A source's far prism corner was deleted, so an edge has no source segment | The image has the edges the source has, found by the solid's own corner points; a test |
| A kind list is missed and a new kind paints or lists as nothing | Step 10 greps every `switch` on `GeoPlane` and on the transform points; the analyzer catches the exhaustive ones |
| Stage 5's adapters in a plane that is committed hidden confuse the active plane's chip or the tree | Looked at in step 19; the fallback is scaffolding, as the spec's open question says |

## Proof

The five fixtures as tests through the notifier; the per-kind checks against `SpaceTransform`; the CI gate (`flutter analyze`, `flutter test`, `flutter test --platform chrome test/web`); a look in headless Chrome at the end of each stage, with a mouse and at phone size with touch events, and what was and was not looked at recorded here.

## Progress and gotchas

**Stage 1 is built** (2026-12-31), steps 1 to 3.

- **Baseline** (step 1): analyzer clean, VM suite 5512 passed, browser suite 52 passed.
- **Step 2**: `ToolInput.seenThrough`, set by `PlaneScope` from the ground rule `isGroundUnder` (in `plane_target.dart`); the transform tool answers `ToolRefused(ScopeRefusal.transformInPlane)` when the tap found nothing it is handed and was on a solid, a sphere, another plane's patch or a region over points of space. Tests in `test/domain/tools/transform_seen_through_test.dart`, 31 of them, the last two through the notifier.
- **Step 3, the gate**: analyzer clean, VM suite 5543 passed, browser suite 52 passed.
- **Step 3, the look**, in headless Chrome on the wasm build, a square pyramid and a sphere on the base plane with the camera tilted. Desktop with a mouse: Translate (`G V`), a tap inside the pyramid's front face and one inside the sphere are each refused with the message and add nothing; a tap on empty canvas starts a point as before. Phone size with touch events: the same on the sphere and on empty canvas.

**Not looked at**: under a finger on a phone; a plane's patch and a face being worked in (tested in the domain); the other four transforms in the browser (one code path, tested for all five); the dark theme.

**Departures from the plan**

- The refusal is made at the top of the tool's `onInput`, so it covers the parameter taps and a figure's mirror tap as well as the first slot: no tap makes a point behind a solid.
- The refusal is said in 2D as well as in 3D (`ToolRefused`, not `ToolIgnored`): in the plan view a solid's footprint is tapped the same way.
- `planeTargetOf` keeps its own copy of the ground rule for now. It differs in one case (a face lying in the base plane is ground there whatever plane is active), and stage 2's step 7 is where the two are made one or the difference is written down.

**Stage 2 is built** (2026-12-31), steps 4 to 10.

- **Step 4**: `SpaceTransform` in `lib/domain/projective/space/space_transform.dart`, all five maps, on points and frames.
- **Step 5**: `CentralReflectionPoint` and `HomotheticPoint` in space, and `SpaceImage` (`lib/domain/construction/space_image.dart`): what the transform points have in common, with `TransformSignature`, the map named by structure.
- **Step 6**: `ImagePlane`, the `liesIn` theorem and requirement 9, the codec's type. All five kinds of map are in the plane and the signature now, so stages 3 and 4 add a point kind each and no plane code.
- **Steps 7 to 9**: the tool is `ToolScope.space` for the three maps of space; `TransformImages` builds planes, spheres, pyramids and prisms; the notifier offers a tool of space the whole selection. Tests in `test/application/providers/transform_space_test.dart`, through the notifier, for each of translate, reflect in a point and dilate by 2 and by −½: every kind against `SpaceTransform` applied to the source, at rest and after a drag, with one undo. Fixture 4 is there.
- **Step 10, the gate**: analyzer clean, VM suite 5620 passed, browser suite 52 passed.
- **Step 10, the look**, in headless Chrome on the wasm build, the pyramid and sphere of stage 1. Desktop with a mouse: Reflect in a point (`G P`), a tap inside the pyramid, a tap on a point: the image pyramid is drawn upside down beyond the point with its eight edges, its hidden edges dashed, and the file holds five reflected points, eight segments, one hidden `ImagePlane` and the pyramid. Translate (`G V`), the sphere, two points: a second sphere, moved up and across. Phone size with touch events: Reflect in a point, the sphere taken and haloed; a tap on the pyramid as the centre says "Now tap a point, or empty space" and builds nothing; a tap on a point builds the image.

**Not looked at, stage 2**: under a finger on a phone; a prism, a plane's image and a figure from a selection in the browser (tested through the notifier); Dilate through its dialog; the dark theme. On the phone the image landed outside the view, and the view does not follow it.

**Departures from the plan, stage 2**

- **What is drawn in a plane is refused at the centre's tap, not at its own.** Whether a circle can be imaged depends on where the centre or the vector is, which the tool does not know when the circle is tapped. So the circle is taken, and the tap that would carry it out of its plane is refused with the reason (`ScopeRefusal.staysInPlane`) and unwound. In a figure such a curve is left out at the commit, and the chip, which counted before the centre was known, does not say so.
- **An image base uses the source's own plane when the transform holds every base corner in place**, and its `ImagePlane` otherwise. No case in stage 2 reaches the first branch; a cube mirrored in its base will, in stage 3.
- **`ImagePlane` is told from another by its map as well as its parents** in `equivalentExisting`: a reflection in a point and a dilation from it have the same parents.
- **No test in a tilted plane changed.** The risk the plan named did not show: every existing tool and provider test passed untouched with the three transforms on the space scope. The only tests rewritten are stage 1's own, which had the three refusing a solid they now take.
- `SolidTool`'s corners and edges were not pulled out into shared functions: `TransformImages` builds an image solid's edges from the edges the source has, which the tool's code does not do.
- A plane's image gets a patch around its own frame's origin, the least size until something is built in it. The source's patch may be much larger.
- A solid's image is named by the auto-namer like one from the solid tools, with the label shown.

**Stage 3 is built** (2026-12-31), steps 11 to 13.

- **Step 11**: `PlaneReflectedPoint`, in the codec (`_spaceTypes`, so version 4), the equivalence and the kind label. `ImagePlane` and `liesIn` needed nothing: stage 2 had the reflection in its signature.
- **Step 12**: `ObjectTransform.reflectInPlane`; the tool's mirror slot through `planeTargetOf(takeActive: true)`; the Space menu entry and `X F`.
- **Step 13**: tests in `test/application/providers/transform_mirror_test.dart`: fixtures 1, 2 and the mirror's half of 5, every kind against `SpaceTransform.reflection` through drags, the face's plane and its undo, a selection, a base with corners held and corners moved. Gate: analyzer clean, VM suite 5640, browser suite 52.
- **The look**, headless Chrome on the wasm build. Desktop with a mouse: `X F`, a tap in the pyramid's front face and a second in the same place: the image stands on that face, tipped toward the viewer, with two new corners named, a `FacePlane` and a hidden `ImagePlane` in the file. Then the sphere, a tap on empty space (refused), a tap on the solids: a second sphere. Phone size with touch: a point, a tap on empty space says "Now tap a plane" and keeps the point, a tap in the pyramid's face builds the image, which the file puts in face 1's mirror.

**A defect of stage 2, found here and fixed on `main` ahead of this stage** (`beeb92a5`): the reader held `CentralReflectionPoint` and `HomotheticPoint` to one plane, so a document with an image solid under a reflection in a point or a dilation was saved and then refused, on reload as well. Stage 2's round-trip tests built `ImagePlane` by hand and never read back what the tool builds. Each transform's images of a pyramid, a prism and a sphere are now read back in `transform_space_test.dart`.

**Not looked at, stage 3**: under a finger; a cube mirrored in a face and a selection, in the browser (tested through the notifier); the menu entry by hand (a widget test opens it); the dark theme.

**Departures from the plan, stage 3**

- **A circle is refused at its own tap by a mirror** (`ScopeRefusal.noImageInMirror`), unlike stage 2's refusal at the centre's tap: no plane tapped afterwards could give it an image.
- An empty tap as the first tap starts a free point to mirror, as the other transforms do.
- Requirement 11's wording, that a planar transform's refusal names the tool of space to use, waits for stage 4, when both tools exist.

**A second defect of stage 2, fixed on `main` before stage 4** (`ca97ddfa`): a centre that is a point of the same plane with a height has no value in it, and the rule that keeps a circle in its plane compared sheets only, so the circle's image was built undefined. And a planar angle carried out of its plane is read over three points of space, without a sense: a reflex angle's image showed the angle that completes it. Both are left in their plane now. An angle read in a plane is on the list of what stage 5 gives an image in the `ImagePlane` of its sheet.

**Stage 4 is built** (2026-12-31), steps 14 to 16.

- **Step 14**: `AxisRotatedPoint`, in the codec with its angle, the equivalence and the kind label.
- **Step 15**: `ObjectTransform.rotateAboutLine`; the tool's axis slot; `ToolInput.viewDirection`, filled by the canvas from `CanvasViewport.towardsViewer`; the dialog, the Space menu entry and `X W`. The refusals of the two planar transforms name their twins (requirement 11).
- **Step 16**: tests in `test/application/providers/transform_turn_test.dart`: fixture 3, the turn's half of fixture 5, the sense from above, from below, side-on and on a line drawn the other way, every kind against `SpaceTransform.rotation` through drags, an edge of the solid as the axis, a selection. Gate: analyzer clean, VM suite 5659, browser suite 52.
- **The look**, headless Chrome on the wasm build. Desktop with a mouse: `X W`, 90 typed into the dialog and Enter, the pyramid, a tap on empty space, a slanted edge: the image hangs off that edge, the edge shared, three corners named, a hidden `ImagePlane`. Phone size with touch: 120, the sphere, a tap on empty space says "Now tap a line, a segment or an edge" and keeps the sphere, a pyramid edge: a second sphere of the same size.

**Not looked at, stage 4**: under a finger; the same turn seen from the other side of the axis in the browser (the sign is tested with the view given by hand, and the canvas passes `-towardsViewer`, one line); the menu entry by hand (a widget test opens it); the dark theme.

**Departures from the plan, stage 4**

- `ToolInput.viewDirection` is filled in the plan view too, straight down, and is null only where an input is built by hand. The spec had it null outside the 3D view; the tool turns the space view on, and the plan view's answer is the right one.
- The angle dialog shows the chord of the tool it was opened for (`askRotationAngle(action:)`).
- `ScopeRefusal.noImageInMirror` serves the turn as well, with wording that names neither.

**Stage 5 is built** (2026-12-31), steps 17 to 19, and the intent is done.

- **Step 17**: in `TransformImages._rebuild`, a source the map carries off its sheet is built in the hidden `ImagePlane` of the sheet over adapters (`_readIn`). Every sheet-bound kind goes the same way, the planar angle with them, so the refusals of stages 2 to 4 for a circle are gone and `ScopeRefusal.noImageInMirror` with them.
- **Step 18**: `Cone` and `Cylinder` in `hasImage`, the rebuild and the equivalence. A cylinder's far end (`FacePlane`, `SolidEndCircle`) is added after the solid (`_after`).
- **Tests** in `test/application/providers/transform_round_test.dart`, 100 of them: thirteen planar kinds under each of the six maps of space, against `SpaceTransform` at rest and after a drag (centre and radius, an arc's extent, five points of a conic, two points of a line, a reflex angle's measure); a repeat and an undo; a cone and a cylinder with volume times |k|³ and the centroid carried; the section of an image cone by the image of the cutting plane against the source's; a circle in a tilted plane; a lifted point; a figure sharing one image plane and one adapter per point; a read-back of a saved document.
- **Gate**: analyzer clean, VM suite 5753, browser suite 52.
- **The look**, headless Chrome on the wasm build. Desktop with a mouse: a cone mirrored in a pyramid's face (`X F`) is drawn with its base ellipse in the tilted image plane, filled; a circle translated by a vector that rises (`G V`) is drawn as an ellipse over its source. Phone size with touch: a cylinder turned 90° about a pyramid edge (`X W`, 90) lies on its side with both ends drawn and the far arc dashed; a touch on the cylinder's far rim says "This tool cannot use that".

**Not looked at, stage 5**: under a finger; an arc, a conic and an angle in the browser (tested through the notifier against the map); the tree's rows for the hidden image planes; the dark theme.

**Departures from the plan, stage 5**

- **A planar angle goes with the circles.** The plan's risk table had it read in space, where a mirror "cannot get it wrong". A reflex angle shows that it can: read in the image plane it keeps its measure.
- **The cone brings its circle.** 027's rule gives a curve that rests on another curve an image only in a figure that holds both. A round solid is a solid, and is built as its tool builds it, on a circle that is there to be seen.
- The spec's open question on showing the image plane stands as answered: hidden. Nothing in the look called for scaffolding instead.

**What the intent leaves**

- A cylinder's far circle, a section and a sphere's section have no image on their own.
- A transform's figure chip counts before the centre is known; it is right now that nothing is left in its plane.
- A plane's image gets a patch of the least size, whatever the source's.
- Under a finger, none of the five stages was looked at.

**Gotchas**

- A touch on a cylinder near its far rim takes the rim, which has no image, and the tool says it cannot use that: the top-ranked curve decides, as it always has in this tool.
- The turn is stored about `GeoLine.spaceLine`'s direction. Every test line is through two points, whose direction is from the first to the second. A line whose representative changed sign under a drag would turn the image the other way; none is known to, and §"Orientation is the representative's sign" is the rule that says it must not.
- A menu item added to the Space menu pushes the last ones below an 800-pixel test window: a widget test that taps one needs `ensureVisible` first.
- Two solids that share a face each get their own `FacePlane` for it: after a pyramid is mirrored in a face, a tap there finds the image on top, and the second mirror was built on the image's base, which is the same plane in another object. Right by geometry, and two entries in the tree.
- A new kind of point of space must be read back from a document the tool made: the reader's one-plane check (`_needsNoSheet`) is not visible from the kind's own tests.
- A tapped plane whose image exists already as the hidden plane of an image base is "already there", and stays hidden.
- `dart format lib test` reformats two files that have nothing to do with the change (`proof_walk_provider.dart`, `derived_listing_test.dart`). Format the files touched, by name.
- An edge ranked under a solid in the hits is still handed to the tool and taken: `seenThrough` refuses only a tap that found nothing else.

# Plan: objects of space can be moved, mirrored and turned

Written 2026-12-31 from [spec](spec.md) · Status: approved 2026-12-31, with shortcuts for the two new tools · Branch: `intent-026-space-transforms`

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

**Gotchas**

- An edge ranked under a solid in the hits is still handed to the tool and taken: `seenThrough` refuses only a tap that found nothing else.

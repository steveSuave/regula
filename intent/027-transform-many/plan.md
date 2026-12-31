# Plan: a whole figure is transformed at once

Written 2026-12-31 from [spec](spec.md) · Status: waiting for approval · Branch: `intent-027-transform-many`

Two stages, each merged to `main` when complete, which deploys it. Stage 1 is the domain and is useful by itself: a polygon by a tap, and requirement 7. Stage 2 is the selection.

## Files that change

| File | Change |
|---|---|
| `lib/domain/tools/transform_images.dart`, new | The building: point images, fixed points, the rebuild per kind, what is left out |
| `lib/domain/tools/transform_object_tool.dart` | Takes a polygon by a tap; commits through `TransformImages`; holds a figure; `figureSize`, `leftOut`; hands over the image |
| `lib/domain/tools/transform_equivalence.dart` | The new kinds, with their parameters (radius, branch, vertex list) |
| `lib/domain/tools/tool.dart` | `TakesSelection`; `HandsOverSelection.takeSelection` returns a set |
| `lib/domain/tools/solid_tool.dart` (and any other `HandsOverSelection`) | A set of one |
| `lib/application/providers/tool_provider.dart` | `activate` offers the selection on the active sheet; selects the set handed over; dropping a figure clears the selection |
| `lib/presentation/canvas/active_plane_chip.dart` or a sibling | The figure chip, with ✕ |
| `lib/presentation/panels/toolbar.dart` | Menu texts and tooltip |
| `docs/DECISIONS.md`, `README.md`, `intent/README.md` | The rule; the feature; status |

## Order of work

**Stage 1: the image of a figure, in the domain**

1. **Baseline**: analyze, VM suite, browser suite. Counts recorded here.
2. **`TransformImages` over today's kinds**, and the tool's curve commit moved onto it with no change in behaviour: the 40 tests of `transform_object_tool_test.dart` pass untouched.
3. **Requirement 7.** Tests: a side turned, point-reflected and dilated about its own end; a triangle reflected in its own side; a point glued to the mirror; a point that only happens to lie on the mirror is imaged as before.
4. **`Polygon`, the two bisectors and the two radius circles**, with equivalence. Tests per kind and transform, each checked numerically against the transform applied to the source's value, at rest and after a drag. Fixture 1, in the domain and through the notifier.
5. **`ParallelLine`, `PerpendicularLine`, `TangentLine`**, built when what they refer to is in the figure. The tangent's property test (`glados`): point outside, on and inside the circle, all five transforms. DECISIONS in this commit.
6. **Gate, merge, check the runs.**

**Stage 2: the selection**

7. **`TakesSelection` and the figure in the tool**: taps go straight to the mirror or the parameters; what is left out is counted; `hasPartialInput`; reset drops the figure. Tests in the domain for fixtures 2, 3 and 4, and for a figure of only texts (the tool behaves as with no selection).
8. **The notifier**: offering on activation, the sheet filter, the hand-over as a set, the tool stepping aside. Tests through the command stack: one undo removes the image, redo brings it back, the image is selected, a selection off the active sheet is counted and not built.
9. **The chip and the menu texts.** Widget tests at 1280 and 400 px wide, by mouse and touch: the count, the left-out count, ✕, `Esc` twice.
10. **Gate, then a look** in headless Chrome: desktop with a mouse and phone size with touch events, the four fixtures by hand, in 2D and with a figure in a plane of space. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| Moving the commit onto `TransformImages` changes ids' order or what is reused | Step 2 changes no test; object order in the macro is kept as parameter points, image points, curves |
| The tangent's swapped branch is wrong in some position | Step 5's property test; if it cannot be made to hold everywhere, tangents are left out and counted, and the plan says so |
| Requirement 7 changes a document someone has | It changes only what a new gesture builds; nothing saved is read differently |
| `structurallyIncident` says yes for a point that moves off the mirror | It is decided from parent ties alone, the same test the intersection tool trusts for duplicates |
| A stale figure: a source deleted from the tree while the tool holds it | Sources not in `input.objects` are dropped at commit; a test |
| The circumcircle tool builds a kind outside requirement 8 | Checked in step 4; if so that kind is added there, since fixture 4 needs it |

## Proof

The four fixtures as tests through the notifier; the per-kind numeric checks; the CI gate (`flutter analyze`, `flutter test`, `flutter test --platform chrome test/web`); the look in step 10, with what was and was not looked at recorded here.

## Progress and gotchas

**Stage 1 is built** (2026-12-31), steps 1 to 5.

- **Baseline** (step 1): analyzer clean, VM suite 5456 passed. The browser suite's count was not captured by the baseline run; the stage's gate records it. The baseline's VM run overlapped step 2's edit, which changed no behaviour.
- **Step 2**: `TransformImages` in `lib/domain/tools/transform_images.dart`; `ObjectTransform` moved there and is still exported by the tool's file. The 40 tool tests passed untouched.
- **Step 3**: `holdsInPlace`. It holds for a tapped point too: a tap on a point of the mirror, then the mirror, is ignored, since there is nothing to add.
- **Step 4**: polygon, the two bisectors, the two radius circles. The fill is copied for every kind, which replaced the circle segment's own line. The circumcircle tool builds a `ThreePointCircle`, which had an image already.
- **Step 5**: parallels, perpendiculars, tangents. The branch swap held everywhere it was tried, so tangents stay in.

- **Step 6, the gate**: analyzer clean, VM suite 5489 passed (33 new), browser suite 52 passed. Nothing in stage 1 is drawn differently, so there was no look in a browser; that is step 10.

**Departures from the plan**

- The tangent's test is a seeded sweep of 60 positions round and through the circle, both branches, all five transforms, and not a `glados` property: each case needs a fresh construction, and a fixed seed makes a failure repeatable. Taking the swap out fails three tests.
- One case the spec did not foresee: a tangent at a point *glued* to its circle has no image (it would be read through a double root), while one at a point the circle is drawn through has. It is counted with what is left out.
- `TransformImages.build` sorts the figure by the construction's order itself; the caller need not.

**For stage 2**

- `hasImage(transform, object, figure: …)` is what the tool counts with; a figure's closure (a selected curve's points) needs nothing, since `build` images defining points on demand.
- `build` returns `images` in the order of its sources: that is the set to hand to the selection.

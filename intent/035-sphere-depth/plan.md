# Plan: a sphere looks like a sphere

Written 2027-01-02 from [spec](spec.md) · Status: approved 2027-01-02; **done**, merged to `main` 2027-01-02 · Branch: `intent-035-sphere-depth`

One stage. It ends green on the full gate, with a look, and merges to `main`, which deploys it.

## Files that change

| File | Change |
|---|---|
| `lib/presentation/canvas/round_outline.dart` | `sphereEquator`; `RoundPartPicture.equator` and the kept stretch in `roundPartPicture` |
| `lib/presentation/canvas/geometry_painter.dart` | The round-solid branch strokes the equator; the stroking of intervals lifted out of `_drawCurveSplit` into a helper both use; one constant for the equator's share of the width |
| `test/presentation/canvas/round_outline_test.dart` | `sphereEquator`: its points are on the sphere and level with the centre; null looking straight down and for a sphere past the threshold; a cap's kept stretch |
| `test/presentation/canvas/hidden_curves_test.dart` | The equator's hidden intervals: the far half and no more, alone; more behind a cube; steady through the two places it touches the outline as the camera turns |
| `test/presentation/canvas/`, the painter's widget tests | A sphere paints one more stroke in a tilted view and none looking down; a hidden sphere paints none; the halo pass paints none |
| `test/web/` | One case: the near half an unbroken stroke, the far half dashes at the hidden opacity, for a sphere with nothing on it |
| `test/presentation/goldens/goldens/*.png` | Regenerated; each diff read |
| `docs/DECISIONS.md` | A new section, §"A sphere is drawn with its equator", and its place in the map of §Architecture |
| `intent/README.md`, `README.md` if it describes how a sphere is drawn | Status; the candidate this closes is already out of the table |

`CLAUDE.md` does not change. Nothing under `lib/domain/` or `lib/application/` changes.

## Order of work

1. **Baseline.** `flutter analyze`, the VM suite and the browser suite, counts recorded here. The goldens regenerated on a clean tree to confirm they are current before anything moves.
2. **`sphereEquator`, tests first.** The tests of `round_outline_test.dart` above, failing, then the function.
3. **Its hidden intervals.** The tests of `hidden_curves_test.dart`: with the sphere's own hider the far half is hidden, to the margin at the two ends; with a cube in front, more; a property test over random cameras that the hidden share is a half, within the margin's reach, and that there is one hidden run.
4. **The helper.** The second half of `_drawCurveSplit` becomes a function of a curve, its hidden intervals and the two paints. No pixel changes: the goldens are the watch, run before step 5.
5. **The painter strokes the equator** of a whole sphere. Widget tests as above.
6. **A cap.** `RoundPartPicture.equator`, its test, and the painter's branch.
7. **The browser case** in `test/web/`.
8. **Goldens.** Regenerate, read every diff, list here which moved and what moved in each.
9. **Cost.** Frame time of a figure of twenty spheres before and after, in the benchmark harness.
10. **DECISIONS and the comments**, in the commit that makes them true.
11. **The look**, in headless Chrome, mouse and touch, both themes: a sphere alone, orbited from the side to straight down; two spheres; a cube in its sphere; a sphere in a cube; a sphere with a drawn equator; a cap above the equator, one below, one cut through it; a hidden sphere under "show hidden"; a selected sphere. The width is settled here.
12. **The gate, the merge, and `gh run list`.**

## Risks

| Risk | What is done about it |
|---|---|
| The equator flickers where it touches the outline | Step 3's turning-camera test; the margin is the one a drawn equator already passes with |
| Lifting the helper moves a pixel | Step 4 is its own commit, with the goldens unchanged |
| The equator is asked without the sphere's own hider and is drawn whole | Step 3 tests the far half with the frame's real `Hiders`, not a hand-made list |
| A thin ring inside the outline near the pole view | Requirement 6's gap; judged in the look |
| A golden moves for a reason that is not an equator | Every diff is read before it is committed |
| It is too much ink on a busy sphere | The look includes a cube in its sphere with a drawn circle; if it fails, stop and ask before the merge |

## Proof

- `flutter analyze && flutter test && flutter test --platform chrome test/web` green, counts beside the baseline's.
- The tests of steps 2, 3, 5, 6 and 7.
- The goldens' diffs, listed.
- The look of step 11, with what was and was not looked at written here.

## Progress and gotchas

**Done 2027-01-02**, in one session.

- **Baseline**: analyze clean, 6647 VM tests. The browser count of the baseline run was lost to a filter on its output; the gate at the end is 75.
- **At the end**: analyze clean, 6661 VM tests, 75 browser tests, all green.

**Departures from the plan and the spec**

- **`sphereEquator` became two functions.** `roundEquator` in `round_outline.dart` gives the circle of space, for a sphere and for a part of one alike; `equatorInkOf` in `curve_ink.dart` gives its ink. `InkCurve` lives in `curve_ink.dart`, which imports `round_outline.dart`, and the other way round would be a cycle. `RoundPartPicture` gained no field: a part's stretch is `roundEquator`'s answer, so it was never among the picture's curves.
- **Steps 2 to 6 are one commit**, with the helper (`_strokeCutCurve`) in it. The goldens that should not move did not.
- **A circle drawn on the equator replaces it** (spec requirement 9 said it is stroked over it). The browser gate found why not: two dashed strokes at the hidden opacity on one line add up to `1 − 0.4²`, and the existing case for a drawn equator read its far half as a whole stroke. The sphere now draws none of its own where a visible circle lies on it to half a pixel (`_equatorIsAnObject`). So `hidden_curves_light` and `sphere_kinds_light`, which draw an equator as an object, did not move.
- **The gap is four pixels, not one** (requirement 6). At 1.6 pixels the look showed a ring just inside the outline that read as the outline drawn twice.
- **A hidden sphere shown with the hidden objects** is not among the hiders. The painter builds its hider for its own equator, so the far half is dashed there too.
- **The box filter on hiders** was left out at first and added after the cost was measured.

**Goldens that moved** (five, each read): `more_spheres_light`, `point_on_sphere_light`, `great_circle_arc_light`, `spherical_triangle_light`, `round_part_light`. In each the only change is an equator: three in `more_spheres`, two in `point_on_sphere`, one each in the others; in `round_part` the rest of the sphere has one and the cap over it has none.

**Tests that sampled where the equator now runs**: `large_sphere_pixels.dart` and `spherical_triangle_pixels.dart` check that a tint is even, and now step over the equator's ellipse. `hidden_curves_test.dart`'s cube in its sphere expects one more dash, the sphere's equator.

**Cost**: twenty overlapping spheres of 120 px, each equator asked of all twenty, in the VM (JIT): 1.40 ms a frame before and 3.15 ms after, so about 0.09 ms a sphere. Measured before the box filter, which does nothing for spheres that overlap and spares a figure whose solids are apart. Not measured AOT or on a phone.

**The look**, headless Chrome on the wasm build:

- Mouse-size window, light theme: two spheres alone from the side, at 60°, nearly straight down and from below; a sphere with a drawn equator beside one without; a cube with the sphere around it and the sphere inside it; the round parts (a cap and the rest of its sphere).
- Dark theme: two spheres, the cube with its spheres, the round parts.
- Phone size with touch events, dark theme: two spheres, and a one-finger drag that turned the view through the horizon; the near and the far half changed places as they should.
- **Not looked at**: under a finger on a phone; a selected sphere and a hidden sphere under "show hidden" (tests only); a sphere in a cube with nothing else; the light theme at phone size; a cap cut through the equator (test only).
- **Judged by me, not by the user**: half the width, and that a cube in its sphere with the inner sphere is not too much ink.

**Left**

- No switch to turn the equator off.
- A sphere too large to walk has none, and gets none when part of it is on the canvas.
- An arc or a conic that lies on part of the equator does not replace it; only a whole circle does.

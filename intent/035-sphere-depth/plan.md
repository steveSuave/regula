# Plan: a sphere looks like a sphere

Written 2027-01-02 from [spec](spec.md) · Status: **waiting for approval**, no code · Branch: `intent-035-sphere-depth`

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

Nothing built yet. The intent was accepted on 2027-01-02 and the spec and this plan written the same day.

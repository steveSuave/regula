# Plan: what is inside a round solid keeps its depth, and a point behind a solid is drawn behind it

Written 2027-01-02 from [spec](spec.md) · Status: **waiting for approval**, no code · Branch: `intent-034-hidden-depth`

Two stages. Each ends green on the full gate, with a look, and merges to `main`, which deploys it.

- **Stage A — the inside of a round solid**: requirements 1 to 7.
- **Stage B — points behind a solid**: requirements 8 to 12.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/presentation/canvas/hidden_line.dart` | `SphereHider.hides` gains the second test; `cutsAlong` gains the sphere taken the margin nearer; the `Hider` doc states the rule | A |
| `lib/presentation/canvas/round_outline.dart` | `RoundHider.hides` and `cutsAlong`, the same | A |
| `lib/presentation/canvas/hiders.dart` | The comments on a round solid hiding whole; `isPointBehindSolid` | A, B |
| `lib/presentation/canvas/geometry_painter.dart` | `dim` reads `isPointBehindSolid` | B |
| `lib/presentation/canvas/geometry_canvas.dart` | `_isBehindSolid` calls it | B |
| `test/presentation/canvas/hidden_behind_test.dart`, `round_outline_test.dart`, `hidden_curves_test.dart` | The rule restated; the five rows of the spec's table; a cube in its sphere; a prism in a cylinder | A |
| `test/presentation/canvas/hiders_test.dart`, new or the nearest existing file | `isPointBehindSolid`, and its agreement with the ink | B |
| `test/presentation/goldens/goldens/*.png` | Regenerated; each diff read | A, B |
| `docs/DECISIONS.md` | §"Hidden ink is asked of the occluder": the bullets on the margin and on a round solid hiding whole, and intent 018's bullet on a tapped point | A, B |
| `intent/README.md`, `README.md` if it describes hidden edges | Status; the candidates this closes | A, B |

`CLAUDE.md` does not change. Nothing under `lib/domain/` or `lib/application/` changes.

## Order of work

**Stage A**

1. **Baseline.** `flutter analyze`, the VM suite and the browser suite, counts recorded here. The goldens regenerated on a clean tree to confirm they are current before anything moves.
2. **The tests first.** In `hidden_behind_test.dart`: a point walked along a view ray through a sphere, a cone and a cylinder gives the five rows of the spec's table; a segment through a sphere's centre is hidden from its far end to the far surface and whole from there. These fail.
3. **`SphereHider`.** The second test in `hides`, the third quadratic in `cutsAlong`. Then a property test: for random strokes and random spheres, the intervals of `hiddenBehind` agree with `hides` asked at a thousand points of the stroke, away from the cuts.
4. **`RoundHider`.** The same two changes, and the same property test over cones, cylinders and parts. `round_outline_test.dart`'s random strokes are brought to the new rule.
5. **Figures.** A cube in its sphere has the hidden intervals of the cube alone on every edge, to rounding. A circle of a sphere, a great-circle arc and a cone's base rim have the intervals they had: these tests exist and must pass untouched.
6. **Goldens.** Regenerate, read every diff, list here which moved and what moved in each.
7. **DECISIONS and the comments**, in the commit that makes them true.
8. **The look**, in headless Chrome, mouse and touch, both themes: a cube in its sphere, a tetrahedron in its sphere, a sphere in a cube, a line through a sphere, a pyramid in a cone, a prism in a cylinder, a frustum with a segment inside it, each orbited.
9. **Stop for the decision on flat ends** (spec, areas of concern) with screenshots of the pyramid in a cone and the prism in a cylinder. Then the gate, the merge, and `gh run list`.

**Stage B**

10. **`isPointBehindSolid`** with its tests: a point behind a face, in a face, inside a polyhedron, inside a sphere, on a sphere's far side glued and not glued, a glued point on its own outline.
11. **The painter and the canvas read it.** A widget test that a tapped point is ringed exactly when the painter's `dim` is below 1, over a figure with one of each case.
12. **Cost.** The frame time of a figure of about a hundred points and a hundred faces, before and after, in the benchmark harness.
13. **Goldens**, as step 6.
14. **DECISIONS**, the look (a free point behind a cylinder, a generator's far end, a pyramid's foot, a cube's far corner, a sphere's centre tapped), the gate, the merge.

## Risks

| Risk | What is done about it |
|---|---|
| A cut is missed and a stretch is decided wrong | The property tests of steps 3 and 4 compare intervals with the per-point answer |
| Ink on a far surface flickers | The margin on the far surface is the one the near surface has; the existing tests on circles of a sphere and a cone's rim are the watch |
| A sphere too large for the canvas, whose margin is the canvas's width | `more_spheres_view_test.dart`'s cube beside a sphere of radius 1e6 must pass untouched |
| A golden moves for a reason that is not the rule | Every diff is read before it is committed |
| Flat ends read wrong | Step 9 stops for a decision |
| Faint points cost frames | Step 12 measures; the box test is first |

## Proof

- The gate: `flutter analyze && flutter test && flutter test --platform chrome test/web`.
- The property tests of steps 3 and 4, and the agreement test of step 11.
- The golden diffs, listed.
- The two looks, with what was and was not looked at written here.

## Progress and gotchas

- **2027-01-02.** Intent accepted as proposed; spec and plan written. No code. The next session starts at step 1 once the plan is approved.
- **Read before writing**: the margin is `hiddenDepthMargin` (1e-6) times the depth of the figure, plus a floor, so the stretch of a cube's edge within the margin of its sphere at a far corner is far under a pixel.
- **Not checked yet**: whether a point can be glued to a part of a round solid. A part is not in `Hiders.own`, so if one can, step 10 needs its hider found another way.

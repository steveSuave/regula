# Plan: what is inside a round solid keeps its depth, and a point behind a solid is drawn behind it

Written 2027-01-02 from [spec](spec.md) · Status: approved 2027-01-02; **done**: stage A and stage B merged to `main` 2027-01-02 · Branch: `intent-034-hidden-depth`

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
- **A point cannot be glued to a part of a round solid** (checked in stage B): `PointOnSphere` takes a `GeoSphere` and `PointOnSide` a cone or a cylinder, and a `RoundPart` is neither. So the host's hider is always in `Hiders.own`.
- **Plan approved 2027-01-02.**
- **Step 1, the baseline, was spoiled and then recovered.** The VM suite was started in the background and the hiders were edited while it ran, so its five golden failures were the change's own. The count before any code is intent 031's closing one, 6,636 VM tests and 74 browser tests, on the same commit of `lib/`.
- **Steps 2 to 5, done.** `SphereHider.hides` and `RoundHider.hides` keep the length in front and add `depth − far ≤ margin`; each `cutsAlong` names the surface shifted by the margin both ways. `SphereHider.insideBy` is new and tested.
  - **The random-stroke tests needed no change**: they compare the intervals with `hides` itself, so they hold the cuts to the new rule. The sphere's count of strokes hidden somewhere fell from over 150 to 147 of 600, and its floor is now 120.
  - **A stroke that ends on the far surface is hidden for the margin's worth of its length**, under a millionth of it. `hiddenBehind` returns that stub and the painter's `absorbSlivers` drops it. The test on a chord says so.
  - **The chords of a curve on a sphere now err the other way.** `hidden_curves_test.dart` had the sagging chords of an equator hidden nearly whole; they are now hidden nowhere, which would draw the far half as seen. The rule that a curve on a round surface is decided at its own points is needed as much as before, and the test and DECISIONS say which way the mistake goes.
  - **The cube in its sphere** paints the strokes of the cube alone, under three cameras (`hidden_curves_test.dart`). A hidden sphere stands for "alone", since a solid that is not shown hides nothing.
  - **No test pinned a sphere's centre as hidden under a tap**; the suite passed without one being touched.
- **Step 6, the goldens: five moved, each read.** Three VM tests were added: 6,639.
  - `sphere_kinds_light`: the line through the sphere is whole between its two meets.
  - `round_solids_above_light`, `round_solids_below_light`: the segment through the cylinder is whole.
  - `point_on_sphere_light`: the segment between two points of the sphere is whole.
  - `more_spheres_light`: of the two spheres that meet, each outline is whole inside the other; the far half of the circle they meet in is dashed as before.
  - The other goldens the spec named did not move.
- **Step 7, done.** DECISIONS §"Hidden ink is asked of the occluder" has the rule, the flat ends as they stand, the chords, and the tapped point; the README's line on hidden lines has a sentence.
- **Step 8, the look, done** (2027-01-02), on the wasm build in headless Chrome. The figures were written into the tab's stored document by a throwaway test, not built by taps.
  - **With a mouse, light theme, each orbited by a drag on empty space**: a cube with the sphere around it and the sphere inside it; a regular tetrahedron with both; a pyramid in a cone and a prism in a cylinder, on three corners and on four; a sphere with a line through it; a cone's frustum with a segment inside it.
  - **Dark theme, stills**: the same figures.
  - **At phone size with touch events**: the cube and the four-cornered pair, each orbited by one finger.
  - **What was seen.** The cube and the tetrahedron read as they do alone, near edges whole and far ones dashed, inside the whole outline of their sphere. The sphere inside a solid is dashed all round, by the solid's faces. A prism in a cylinder has its top face whole, its near side edges whole and its far ones dashed, and its bottom face dashed all round; seen from below the top and the bottom change places. A pyramid in a cone has its base dashed all round. The segment in the frustum is whole.
  - **A cone's height and a cylinder's axis are still dashed when a pyramid or a prism is inscribed**: they are inside the polyhedron, which hides its inside. Alone in a cone a height is whole.
  - **Not looked at**: a cap of a sphere and a wedge with ink inside; a part of a round solid in the dark theme; the tapped centre of a sphere, which is stage B's; a finger on a phone.
  - **A solid built by hand has no edges**: a `Pyramid` or a `Prism` paints its faces, and its edges are `Segment`s the tools add. The first run of the inscribed figures showed tints and no strokes.
- **Step 9: stopped for the decision on flat ends.** The gate is green on the commit of steps 1 to 7 (analyze clean, 6,639 VM tests, 74 browser tests, the wasm build). Not merged.
- **Step 9, answered 2027-01-02.** Shown the prism in a cylinder and the pyramid in a cone, the user did not ask for flat ends to change and said to go on to stage B. They stay dashed, as DECISIONS already says. That is my reading of "proceed with stage B", not a sentence of theirs about flat ends.
- **Asked at the same time: a sphere looks like a circle.** Not this intent's: it is how a sphere is drawn alone, not what hides what. A row of the candidates in `intent/README.md`.
- **Stage A closed and merged** (2027-01-02). Analyze clean, 6,639 VM tests, 74 browser tests, the wasm build.
- **Steps 10 and 11, done.** `isPointBehindSolid` in `hiders.dart`; the painter's `dim` and the canvas's `_isBehindSolid` both call it. `test/presentation/canvas/point_behind_solid_test.dart`: a cube and a sphere, each case of the plan's step 10, and the painter's dots held to the function's answer point by point. The agreement with the tap is by construction, one function, and not a widget test of its own: the plan asked for one, and the existing canvas tests of the ring pass unchanged.
- **Step 12, the cost.** 128 points against 96 faces: 0.12 ms a frame for the points, beside 0.13 ms to collect the hiders. Measured in the VM with a throwaway test, not AOT, not wasm, not on a phone, and not in the benchmark harness the plan named.
- **Step 13, the goldens: sixteen moved.** Each diff is a handful of patches no larger than a dot and its name (measured: at most six patches a picture, the largest 96 by 48 pixels), and two were read whole, `round_solids_below_light` and `solid_kinds_light`: the corner a cube's faces cover, the foot under a pyramid, the far centre of a cylinder seen from below, each faint with its name.
- **Step 14, the look** (2027-01-02), wasm in headless Chrome, figures loaded as stored documents: the cube with its spheres, the tetrahedron, and the pyramid in a cone with the prism in a cylinder, stills in both themes with a mouse orbit in the light one; the last at phone size with a one-finger orbit.
  - **Seen**: the hidden corner of each solid faint; the base centres of the cone and the cylinder faint from above, the cylinder's far centre whole.
  - **A corner of a cube on the far half of its sphere is faint though its edges are whole.** The corner is on the sphere's far surface, where a point glued to the sphere is faint too; the edges leave the surface at once and are inside. It is the rule, and it may read as odd: two outline corners of the cube are faint.
  - **Not looked at**: a tap on a faint point and its ring in a browser; a generator's far end; a free point on the ground behind a cylinder; the tapped centre of a sphere; a finger on a phone.
- **Stage B closed** (2027-01-02). Analyze clean, 6,647 VM tests, 74 browser tests, the wasm build, nothing changed under `lib/domain`, `test/fixtures` or `test/v1_oracle`.

## What is left

- A corner of a solid on the far half of its sphere is faint while its edges are whole.
- Ink in a flat end seen from inside stays dashed.
- Names and values of strokes behind a solid are not dimmed.
- The cost of the faint points is not measured on a phone.


# Plan: a figure works the same wherever it is drawn, and a circle of radius 2 is not a dot

Written 2026-12-27 from [spec](spec.md) · Status: **approved 2026-12-30; stages 1 and 2 done and merged 2026-12-30, stage 3 in progress (steps 8 and 9 done)** · Branch: `intent-025-far-from-origin`

Three stages. Each is useful alone and is merged to `main` when complete, which deploys it.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/application/providers/viewport_provider.dart`, `opens_empty_provider.dart`, `lib/application/persistence/restore_document.dart`, `lib/main.dart`, `lib/presentation/canvas/space_view.dart`, `fit_viewport.dart` | the opening view, New, and both resets | 1 |
| `lib/presentation/canvas/fit_viewport.dart`, `geometry_canvas.dart` | the view that shows a typed circle or segment | 1 |
| `lib/domain/construction/construction.dart`, `trace_acceptance.dart` | the figure's frame for a traced pass, used by every comparison | 2 |
| `test/domain/projective/tracing/recompute_along_path_test.dart`, `test/domain/tools/drag_session_tracing_test.dart` | the four pinned step counts and bounds, measured again | 2 |
| `lib/domain/projective/{proj_point,proj_line,conic_matrix,conic_intersection,conic_shape}.dart`, `tracing/drag_path.dart` | conversions take an origin; internal ones stay relative | 3 |
| `lib/domain/construction/geo_object.dart`, `construction.dart`, `objects/` | the origin carried from the free points; views in world coordinates | 3 |
| `lib/domain/tools/` | free points made through one function | 3 |
| `lib/presentation/canvas/` | the five files that read kernel values | 3 |
| `docs/DECISIONS.md` | the opening view (1); the tracing measure (2); "Kernel values are relative to an origin near the figure" (3) | 1–3 |

## Order of work

**Stage 1: the view**

1. **Baseline**: analyze, VM suite, browser suite, goldens, drag benchmarks. Recorded here.
2. **The opening view.** The canvas has no size before its first frame, so launch sets the view after it, and never over a restored document or a link. A search for sizes in world units that assumed one pixel each.
3. **Typed sizes are visible**, with tests at 1, 50 and 2000 pixels per unit.
4. **Gate, then a look in Chrome**, desktop and phone layout: an empty sheet, radius 2, 3 and 4, radius 200, an old document, a link, a refresh. Merge, check the runs.

**Stage 2: the drag's measure**

5. **Failing tests**: the tangency figure at 20 and 80 units, where today some trips do not trade.
6. **The figure's frame in the traced pass.** The four pinned tests are read one by one: a step count may move, an outcome may not. DECISIONS in the same commit.
7. **Gate**: both suites, the locus fixtures, intent 011's round-trip harness, the benchmarks. Merge, check the runs.

**Stage 3: the origin**

8. **Failing tests**: both figures at 839 and 5000 units, and the moved-fixture comparison.
9. **Conversions take an origin**, passed as zero everywhere. Nothing may change, bit for bit.
10. **Objects carry it, tools create with it, views add it back.** Still zero, with the assertion on.
11. **Presentation and space** read it, tested with a non-zero origin set by hand.
12. **The construction chooses it**, on load and after a command. The distance at which it leaves zero is measured with `harness/` and recorded here. DECISIONS and CLAUDE.md's kernel notes in the same commit.
13. **The spread-out figure**: a small circle 800 units from the rest, measured and recorded.
14. **Gate, benchmarks, a look in Chrome** on both reported links, dragged slowly. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| An object mixes values with two origins | The assertion, on in every test from step 10 while the origin is still zero, and in the moved-fixture run |
| A branch or a parameter changes meaning when the origin moves | Every fixture is compared with itself moved; a difference stops the stage |
| Stage 3 is wide, about fifty object kinds | Steps 9 to 11 change no behaviour, and each is a commit that can be reverted alone |
| The new opening view hides an assumption of one pixel per unit | Step 2's search, and the look in step 4 |
| Moving the origin costs a full recompute | Only between gestures, and rarely; timed in step 14 |

## Harness

[`harness/`](harness/) holds the prototype as a patch, and the two probes behind the spec's numbers. To run a probe, copy it into `test/` as a `_test.dart` file; both import the prototype's `kernel_origin.dart`.

## Progress and gotchas

- Prototype gotcha: adding a zero origin turns −0.0 into 0.0 and moved one conic test. At zero, a conversion must not add at all.
- **Baseline, 2026-12-30, `main` at `753d6810`**: analyze clean; VM suite 5093 passed; goldens 47 passed. Drag benchmarks on the VM (`drag_budget_bench.dart`, `tracing_bench.dart`): the 100-object stress construction 0.128 ms a traced frame (2% of the 8 ms budget), 1.671 ms with a 128-sample locus (21%); a starving frame at the derived budget of 128 trials 4.7 ms, 10.2 ms with the locus. The browser suite's own baseline line was lost to a truncated log; it is run at the stage's gate.
- **Step 2 done, 2026-12-30.** Departures from the plan, all recorded in DECISIONS §"An empty sheet opens on the origin, in ones":
  - **Who decides that a tab starts empty is `restoreDocument`, not the screen.** It leaves a note (`opensEmptyProvider`) that the screen takes after its first frame. The first version had the screen ask "is the construction empty?", and 179 widget tests failed: they mount the editor on a bare container and tap at pixel coordinates read as world units. Those tests are about tools at one pixel per unit and stay as they are; a container nothing was restored on keeps the bare default.
  - **An empty sheet the tab was keeping gets the opening view** and not its stored one (the user's answer, 2026-12-30). An empty hyperbolic or elliptic sheet keeps its view.
  - **Zoom to 100 % (`0`) is the opening scale**, and a single point is fitted at it. Both were "scale 1", which is now a zoom nobody starts from.
  - **Reset in a hyperbolic document frames the absolute.** It used to go to one pixel per unit, where the disc is a dot; 50 pixels per unit is no better there.
  - **`ViewportNotifier.reset()` is gone**: a reset needs the canvas size, so it lives with the screen. The Reset button's tooltip is "Reset view (origin in the middle)".
  - The search for sizes that assumed one pixel per unit found none that needs changing: the plane patch, hit radii and markers are sized in pixels, and a locus takes its span from the visible width.
- **Step 3 done, 2026-12-30.** `viewShowingTypedSize` is the rule, and the canvas calls it when one of the three typed-size tools commits, since the canvas is where a tap becomes a command and where the size is known (the plan said `main.dart`). It reads the object that was made and not the number that was typed, so a circle in a hyperbolic document is judged by how large it is drawn. "Does not fit" means wider than the canvas's shorter side, wherever it stands. The view is no part of the command. Gate after step 3: analyze clean, VM suite 5118, goldens 47, browser suite 49.
- **Step 4, the look, 2026-12-30**, in a separate headless Chrome on the wasm release build, mouse on a 1280 by 800 window and touch on a 400 by 800 phone layout. Seen: an empty sheet with the origin in the middle and the axes in ones; radius 2 a circle 200 pixels across; radius 200 brought into view at half the shorter side on both layouts; a refresh keeping the view of a sheet with something on it; Reset going back to the opening view; the same figure stored at one pixel per unit opening as it was, and a radius of 2 drawn at (774, −324) in it brought up where it stands. Not looked at in the browser, and covered by widget tests only: a link, a typed segment, and the space view's reset. Not looked at under a finger on a phone.
- **Found by the look: the first frame is not the final size.** The phone layout's first frame was 163 by 278 logical pixels and the origin was centred in that, off to the top left of the real canvas. An untouched empty sheet now follows its canvas (`_followCanvas` in `main.dart`), which also keeps the origin centred when a window is resized before anything is drawn. A widget test cannot see the first-frame size, so the tests resize the window instead.
- Gotcha for the next look: with the phone override, inputs sent in a second script run after the first one disconnected landed on the wrong things. One run from navigate to the last screenshot worked every time.
- **Step 5 done, 2026-12-30.** `test/domain/tools/drag_far_from_origin_test.dart` moves the tangency figure along the ray to (774, −324) and runs 30 trips (two far ends, legs of 6, 13, 20, 33 and 60 frames, three phases) through `DragSession` and its command. Before the frame: 0 trips failed at 0 units, 5 at 20 and 11 at 80, which is the intent's table. The figure is copied to `test/fixtures/tangency-trade.rgl` (a v1 file) so the test does not read from `intent/`.
- **Step 6 done, 2026-12-30.** `TraceFrame` in `trace_acceptance.dart`, built by `Construction._traceFrame` when a pass starts. All 30 trips trade at 0, 20 and 80 units. DECISIONS §"A traced drag measures in the figure's own frame". Departures from the plan and the spec:
  - **The frame is fitted to stored points only** (free points and glued points on the dragged point's sheet), where the spec says "its points" and the prototype read every point. A derived point near a degeneracy is real and far away, and would shrink the figure to a dot in its own frame.
  - **The locus sweep is not touched.** It has had its own frame since Phase 117, and its collision pairs are still read in the raw measure; `collisionCheckPairs` takes the frame as an optional argument that only the drag passes.
  - **Comparisons outside the walk are not touched**: `IntersectionPoint`'s structural role and the static solve. Those are stage 3's.
  - **The four pinned tests, read one by one.** The toy tangency drag (0,5)→(0,0) throws below 54 trials, keeps from 54 to 74, completes from 75 (it was 74, 101, 102); to (0,1) it is 62, 80 and 81 (it was 83, 108, 109). The three tests that pin those budgets start their search at 40 instead of 60, and the session test runs at 71 instead of 96. The fourth bounds the hop across a detour at 0.3 and now reads it in the frame: 0.155, against 0.309 from the origin. No outcome moved.
- **Step 7, the gate, 2026-12-30**: analyze clean; VM suite 5137; goldens 47; browser suite 49. Intent 011's round-trip simulation: 288 of 288 with the frame and 288 of 288 on `main`. Benchmarks on the VM: a traced frame 0.133 ms (2% of the budget; 0.128 before), 1.523 ms with the locus (19%; 1.671 before); a starving frame at 128 trials 4.3 ms (4.7 before), 9.8 ms with the locus (10.2 before). No frame is over its budget that was under it.
- **Step 8 done, 2026-12-30.** Three sets of tests, and the ones that fail today are skipped with a reason that names stage 3, so the gate stays green until step 12 takes the skips off. Measured on today's code:
  - **Tangency figure** (`drag_far_from_origin_test.dart`): 15 of 30 trips fail at 839 units and 24 of 30 at 5000. The intent's table had 23 failing at 839 before stage 2's frame, so the frame alone took that to 15.
  - **Right-angle figure** (the same file; the figure is copied to `test/fixtures/right-angle-flicker.rgl`, a v1 file): the square is lost at 19 of 1440 positions at 839 units (furthest from a right angle 8.1e-8) and at 134 at 5000 (5.0e-5). None at 0.
  - **Moved fixtures** (`test/application/persistence/moved_fixture_test.dart`): each of the 15 fixtures is moved by (774, −324) and compared with itself, within 1e-9 relative to how far out a position is. Ten are the same figure today. Five wait: `apatitos-topos` (a three-point circle off by 6.0e-9, its locus by 1.6e-5), `provoleas2` (two meets, up to 5.4e-7), `right-angle-flicker` (a three-point circle, 4.8e-8), `tangent-chase` (two meets, up to 5.7e-8), and `locus-miss` (see below). No branch, sign or defined state differs in any fixture: every difference is a position.
  - **Moving a document is more than moving its free points.** A point glued to a line stores its distance from the foot of the world origin, and a locus driven along a line stores its window's middle the same way. The test reads both again on the moved host; everything else stored is kept as it is.
  - **A locus is compared as a curve**, each sample of either against the other's polyline, within 1e-6. Its sampling is adaptive, so the moved locus has other samples and not as many (332 against 327 in `locus-hyperbola-chords`), and comparing sample by sample called four loci different that are the same curve to 1e-10.
  - **Open, for step 12: `locus-miss`'s locus is a different curve when moved**, and this is not rounding. The moved locus has samples along an arm near x = 480, from y = −168 to −1210 in the unmoved figure's coordinates, that are 3 to 31 units from anything the unmoved locus draws. Not looked into further. If the origin does not make the two agree, find out which of the two is right before the stage closes.
  - **Not tested in step 8, because nothing can be yet**: the spec's "every fixture saved again without edits has the same numbers" passes trivially until an origin exists, and is a test of step 12.
- **Step 9 done, 2026-12-30.** `KernelOrigin` (`lib/domain/projective/kernel_origin.dart`) is the value, and `ProjPoint.lift` / `toVec2`, `ProjLine.lift` / `toLineEq` / `toOrientedLineEq`, `ConicMatrix.lift` / `toCircleEq` and `DragPath` take one as a last optional argument. VM suite 5208, goldens 47, nothing moved. Departures from the plan:
  - **No call site passes zero.** The argument defaults to zero, and a conversion without one is in the kernel's own coordinates. So the kernel's internal conversions (the conic solvers' centres, the order keys, `ConicShape`) are relative by saying nothing, and needed no change. The cost is that a call site in `construction/` or `presentation/` that forgets the origin compiles; step 10 goes through every one of them by search, and the moved-fixture test is what catches a miss.
  - **At zero a conversion returns its argument**, the same object, through `KernelOrigin.toKernel` / `toWorld` and their line and circle twins. That is the prototype's −0.0 gotcha answered in one place.
  - **`LineEq.translated`** is new: a line moved without its normal being normalized again.
  - The comment in `kernel_origin.dart` cannot cite its DECISIONS section until step 12 writes it: `decision_citations_test.dart` fails on a citation that does not resolve.
- **Stage 3 continues at step 10**: objects carry the origin, tools create with it, views add it back, with the origin still zero and the assertion on.

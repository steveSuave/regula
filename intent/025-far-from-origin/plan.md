# Plan: a figure works the same wherever it is drawn, and a circle of radius 2 is not a dot

Written 2026-12-27 from [spec](spec.md) · Status: **done; all three stages merged to `main` 2026-12-30** · Branch: `intent-025-far-from-origin`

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
  - **Moved fixtures** (`test/application/persistence/moved_fixture_test.dart`): each of the 15 fixtures is moved by (774, −324) and compared with itself. No branch, sign or defined state differs in any fixture: every difference is a position. The tolerance first used here was too tight; see the note under steps 10 and 11 for what the comparison is now and which fixtures wait.
  - **Moving a document is more than moving its free points.** A point glued to a line stores its distance from the foot of the world origin, and a locus driven along a line stores its window's middle the same way. The test reads both again on the moved host; everything else stored is kept as it is.
  - **A locus is compared as a curve**, each sample of either against the other's polyline, within 1e-6. Its sampling is adaptive, so the moved locus has other samples and not as many (332 against 327 in `locus-hyperbola-chords`), and comparing sample by sample called four loci different that are the same curve to 1e-10.
  - **Open, for step 12: `locus-miss`'s locus is a different curve when moved.** The moved locus has samples along an arm near x = 480, from y = −168 to −1210 in the unmoved figure's coordinates, that are 3 to 31 units from anything the unmoved locus draws.
- **Step 9 done, 2026-12-30.** `KernelOrigin` (`lib/domain/projective/kernel_origin.dart`) is the value, and `ProjPoint.lift` / `toVec2`, `ProjLine.lift` / `toLineEq` / `toOrientedLineEq`, `ConicMatrix.lift` / `toCircleEq` and `DragPath` take one as a last optional argument. VM suite 5208, goldens 47, nothing moved. Departures from the plan:
  - **No call site passes zero.** The argument defaults to zero, and a conversion without one is in the kernel's own coordinates. So the kernel's internal conversions (the conic solvers' centres, the order keys, `ConicShape`) are relative by saying nothing, and needed no change. The cost is that a call site in `construction/` or `presentation/` that forgets the origin compiles; step 10 goes through every one of them by search, and the moved-fixture test is what catches a miss.
  - **At zero a conversion returns its argument**, the same object, through `KernelOrigin.toKernel` / `toWorld` and their line and circle twins. That is the prototype's −0.0 gotcha answered in one place.
  - **`LineEq.translated`** is new: a line moved without its normal being normalized again.
  - The comment in `kernel_origin.dart` cannot cite its DECISIONS section until step 12 writes it: `decision_citations_test.dart` fails on a citation that does not resolve.
- **Steps 10 and 11 done together, 2026-12-30.** With the origin still zero the suite is as it was (VM 5369, goldens 47), and `Construction.moveKernelOrigin` moves it by hand. Both reported figures, with the origin put beside them by hand, pass at 839 and 5000 units: 30 of 30 trips, no square lost in 1440 positions. How it is built, and where it departs from the plan and the spec:
  - **The origin is carried by a `KernelFrame`, one per `Construction`**, which `add` hands to each object before recomputing it. A free point made through `ToolInput.freePoint` (the one function; eight of the nine sites, and the pyramid's apex takes its base's frame) has it at once. Outside a construction an object reads its parents', and parents that disagree fail an assertion. A figure built by hand has no frame and is written from the world origin, and takes the construction's when it is added, so the 773 tests that drive a tool over such a figure needed no change.
  - **Only the base plane has an origin.** `GeoObject.kernelOrigin` is zero on any other sheet, whose coordinates are the plane's own. The sheet's lift to space puts the origin back (`projPointToWorld`), and a section lying in the base plane is found in world coordinates and written beside the origin (`conicToKernel`).
  - **`worldPoint` / `worldLine` / `worldCircle` / `worldAngle` on `GeoObject`** are how a kind projects. Most kinds compute in kernel coordinates end to end and changed in one line.
  - **A free point stores its world coordinates** beside its kernel value (spec requirement 8), and a traced pass walks one path in kernel coordinates for real steps and detours alike. `DragPath` lost the origin parameter step 9 gave it: nothing needed it.
  - **A glued point is evaluated on the kernel's own form of its host** (`PointOnObject.kernelLine`, `kernelCircle`). On a line the stored parameter is an arc length from the foot of the world origin, and the kernel's foot is its own origin's, so the two differ by the origin's reach along the line. The drag's complex evaluators and the locus sweep use the same forms.
  - **Departure, the spec's first area of concern: a pencil angle is not kept by a translation.** `ConicShape` sweeps a coordinate line of whatever frame its matrix is in, so the same ellipse written beside another origin gives the same angle to another point (found by the test: every general conic off by units). Files store angles of the world's frame. So a `ConicShape` is always built from `GeoCircle.worldConic`, the conic translated back, in the glued point, the drag, the locus, the tools and the five presentation files. A point glued to a general conic is therefore no more accurate far from the world origin than it was. Not in either reported figure.
  - **Departure, the same concern: the order of two conics' non-real meets is not kept either.** `Im(x̄y)` takes up the other two forms when the frame moves. `intersectConicConic` takes the origin and sorts the non-real points as the world would. Real meets and line–conic meets order by differences and needed nothing.
  - **The locus sweep's balance** is fitted to world positions and applied to kernel roots, so its centre is written beside the origin.
  - **Texts' `x()` and `y()`** answer in the world. Every other text function is a length, an angle or an area.
  - **Known cost, not fixed:** a polygon's area and a locus's samples are still computed from world positions.
- **The tests of steps 10 and 11.** `kernel_origin_fixture_test.dart`: every kind (`test/kitchen_sink.dart`'s ten builders) and all 26 fixtures, planar and space, compared with themselves across three origins near the figure, and saved again with the same numbers after the origin moves. `kernel_frame_test.dart`: the carried origin, the assertion, drags of a free point and of a point glued to a line, a circle and an ellipse beside an origin against the same drags from the world, and two circles coming together from a conjugate pair.
- **What "the same figure" means was wrong in step 8, and is corrected** (`test/same_figure.dart`). Positions are compared within 1e-6 of their distance from the figure's middle, and loci within 1e-3 as curves. Step 8 used 1e-9, and five fixtures failed it; but they fail it between two origins two units apart as well, on a figure at the world origin (`apatitos-topos`). A meet that is nearly a tangency turns a rounding of 1e-16 into 1e-8 wherever it is computed from. So the comparison is the tolerance of a mistake (a value read beside the wrong origin is off by units) and the two reported figures are what test digits. At 1e-6 the moved-fixture test passes for 13 of 15 on today's zero origin; `locus-miss` (its locus off by 0.17) and `provoleas2` (a meet off by 1.0e-6) still wait for step 12.
- **`locus-miss` stands on a degeneracy**: its arc `e` goes through D, A and their midpoint, three points on one line, and rounding decides whether it exists. It is excepted by name in the origin test. Whether that explains its locus when moved is for step 12.
- **Step 12 done, 2026-12-30: the construction chooses the origin.** `Construction.settleKernelOrigin` runs when a document has loaded (`decodeDocument`) and after each command, undo and redo (`CommandStack`). The skipped tests are on and pass: both figures at 839 and 5000 units trade on 30 trips of 30 and lose no square in 1440 positions, and all 15 fixtures moved by (774, −324) are the same figure. VM 5384, goldens 47, browser 49. DECISIONS §"Kernel values are relative to an origin near the figure" and CLAUDE.md's kernel note are in the same commit.
  - **The distance, measured** (the probe is `harness/distance_probe.dart.txt` run over more distances, origin left at zero, both figures 8 units across):

    | distance | widths | square lost of 1440 (worst) | trips trading of 30 |
    |---|---|---|---|
    | 80 | 10 | 0 (4.0e-11) | 30 |
    | 160 | 20 | 0 (7.3e-10) | 30 |
    | 240 | 30 | 1 (2.5e-9) | 30 |
    | 320 | 40 | 2 (7.4e-9) | 24 |
    | 480 | 60 | 8 (2.4e-8) | 15 |

    That would have allowed about 8 widths. **The locus in `locus-miss` set it lower.** With the reach at 8 or at 4 the fixture moved by (774, −324) stood 5.5 widths out, kept the zero origin, and traced a different curve (off by 0.17 and 0.64). At 2 it takes an origin and traces the curve it traces at home, where it is 2.6 widths out and always has been. So `kernelOriginReach` is 2. This answers step 8's open question: the different curve was lost digits, not the arc through three collinear points.
  - **Hysteresis, and home.** The test is against the origin the construction has, so an origin near enough stays through ordinary edits. When it must move, the world's origin is tried first: a figure dragged far and brought back (or undone back) is computed from zero again. A test caught the first version leaving a returned figure at (5, 4).
  - **Departure from the plan's "middle of the free points' box":** glued points count too, as in stage 2's frame, or a figure with one free point (a centre and a point on its circle) would have no size.
  - **A figure with no extent is left alone**: no points, one point, or all in one place. A single far point with a typed-radius circle about it therefore keeps the zero origin. Accepted: the spec's cases all have two stored points, and there is no size to scale the reach by.
  - **A figure smaller than a unit** gets an origin on a grid of a power of two below its size, so the origin is still written exactly.
  - **Hyperbolic and elliptic documents**: `settleKernelOrigin` puts the origin at zero, `moveKernelOrigin` throws on any other, and `switchKernel` / `replayKernel` move it to zero before the switch reads anything.
  - **Nothing a traced pass keeps between gestures is in kernel coordinates.** Checked: every object's cached value is rewritten by the recompute that follows a move, and a drag session's own state (grab point, last preview, delta) is the world's and does not outlive the gesture.
  - **A point a tool is still holding** is in no construction, so `moveKernelOrigin` cannot reach it. A `FreePoint` remembers the origin its kernel value was written beside and writes it again when it is read beside another. Undo and redo already reset a tool in progress; this covers a command from a menu.
  - **`same_figure.dart` measures against the figure's size**, not a unit: `provoleas2` is 576 units across and its near-tangent meet differs by 1.0e-6 of a unit, which is 2e-9 of the figure.
  - **Benchmarks, VM**: tracing 0.128 ms and 1.486 ms per frame (baselines 0.133 and 1.523); starving frame 4.17 ms at budget 128 and 9.04 ms at 2048 (4.3 and 9.8). No cost.
- **Step 13 done, 2026-12-30: the spread-out figure, measured.** Each reported figure, 8 units across, with two more free points standing for "the rest" of the document. No code changed.

  | the small figure | the rest | the origin chosen | figure from it | square lost of 1440 (worst) | trips trading of 30 |
  |---|---|---|---|---|---|
  | 839 out | none | beside it | 1 | 0 (1.1e-15) | 30 |
  | 839 out | by the world origin | zero | 839 | 19 (8.1e-8) | 19 |
  | at the world origin | 800 away | zero | 0 | 0 (1.3e-15) | 30 |
  | 5000 out | 800 nearer | the middle | 400 | 7 (1.4e-8) | 29 |
  | 5000 out | 200 nearer | the middle | 100 | 0 (8.6e-11) | 30 |
  | 5000 out | 100 nearer | the middle | 50 | 0 (1.3e-11) | 30 |
  | 5000 out | 40 nearer | the middle | 20 | 0 (2.2e-13) | 30 |

  - **A small figure 800 units from the rest of its document has the error it had before this intent** (second row), and half of it when both are far out (fourth row). This is the limit the intent's non-goals name: one origin cannot be near everything.
  - **It does not show in an ordinary figure.** At 50 pixels per unit, 800 units is 40 000 pixels, and at 100 units apart (a part of the document six screens away) nothing is lost. So the spec's condition for a solver repair is not met, and none is planned. It is parked in `intent/README.md` with that trigger.
  - Stage 2's frame is the whole document's box too, so in the second row it is a hundred times the small figure. That is the same limit, seen by the tracer.
- **Step 14, the gate and the look, 2026-12-30.** Analyze clean; VM suite 5384; goldens 47; browser suite 49. Intent 011's round-trip simulation 288 of 288 (trades without jitter, parity with it). Benchmarks on the VM within noise of stage 2's: a traced frame 0.128 to 0.133 ms, 1.49 to 1.57 ms with the locus, a starving frame 4.17 ms at budget 128 and 9.04 ms at 2048.
  - **The look**, in a separate headless Chrome on the wasm release build, 1280 by 800, each figure as it was reported: at (774, −324), in its own saved view. The tangency figure: C dragged with the mouse in 240 steps past the tangency and 240 back; D and E vanish beyond it and come back traded, D at the chord's other meet and E still above the chord, and the stored document has D's branch changed once and C's parameter exactly as it was. The right-angle figure: C′ taken once round in 720 steps; all four marks are squares in each of the eight frames captured, and every stored number is as it was. Eight frames is not 720: that the square holds at every position is the domain test's claim (1440 positions), not the look's.
  - **Not looked at:** the links themselves (the figures were put in the tab's store, which is what a link arrives as), touch, and a phone.
- **Closed.** What is left is parked in `intent/README.md`: a small figure far from the rest of its document.

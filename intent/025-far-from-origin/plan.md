# Plan: a figure works the same wherever it is drawn, and a circle of radius 2 is not a dot

Written 2026-12-27 from [spec](spec.md) · Status: written, **not started: the user put the implementation off on 2026-12-27**; confirm the plan with them before step 1 · Branch: `intent-025-far-from-origin`

Three stages. Each is useful alone and is merged to `main` when complete, which deploys it.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/application/providers/viewport_provider.dart`, `lib/main.dart`, `lib/presentation/canvas/space_view.dart` | the opening view, New, and both resets | 1 |
| `lib/presentation/canvas/fit_viewport.dart`, `lib/main.dart` | the view that shows a typed circle or segment | 1 |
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

# Plan: every tool of space that makes a point makes it on a sphere

Written 2027-01-01 from [spec](spec.md) · Status: done 2027-01-01 (express) · Branch: `intent-032-point-tools-on-sphere`

## Files that change

- `lib/domain/tools/point_resolution.dart`: `resolveSpacePoint`, with the filter that is `TransformObjectTool._pointTap` today.
- `lib/domain/tools/transform_object_tool.dart`, `point_and_plane_tool.dart`, `point_and_line_tool.dart`, `plane_tool.dart`: call it.
- `test/domain/tools/point_resolution_test.dart`, `plane_tools_test.dart`, `point_and_line_tool_test.dart`, the transform tool's space tests; one canvas test.
- `docs/DECISIONS.md`: a paragraph under §"A point on a sphere is glued by one complex number", or a section of its own if it does not fit there.
- `intent/README.md`, this plan.

Not touched: `PlaneScope`, the codec, any kind, `test/fixtures`, `test/v1_oracle`.

## Order of work

1. **The function.** `resolveSpacePoint` in `point_resolution.dart`; the transform tool's point slots call it and gain the sphere's rung. Tests: the filter's cases moved with it; Translate, Reflect in a point and Dilate in space, a parameter tap on a sphere, one undo; a sphere behind the ground is not taken; and what Segment does with a circle of another plane (spec, areas of concern).
2. **`PointAndPlaneTool`.** Tests, for Perpendicular to a plane and for Parallel plane: a tap on a sphere then the plane, and the plane then the sphere, each one undo and the point a `PointOnSphere`; a tap on a line and on a circle glues; on a crossing, the intersection point; with the point held, a tap on a sphere is `notUsable`; bare ground still a free point.
3. **`PointAndLineTool` in space.** The same tests for Parallel line and Perpendicular plane, and: with the line held a second line takes a glued point; with `ToolScope.plane` the existing suite passes unedited and a sphere is seen through.
4. **`PlaneTool`.** Its hand-made point through the same function; its suite from intent 022 unedited.
5. **The close.** A widget test, mouse at 1280×800 and touch at 400×800: Parallel plane by a tap on a sphere and a tap on a plane. DECISIONS, README, the gate, the look, merge, the workflows.

One commit a step.

## Risks

| Risk | What is done about it |
|---|---|
| The ladder changes a tap these tools already took | The operand is tried first (requirement 2); each tool's existing suite runs unedited before its new tests are written |
| A planar document changes | `ToolScope.plane` keeps its branch; goldens; the planar suites unedited |
| Segment is found gluing to a circle of another plane | Reported here, fixed by the shared filter in a commit of its own, with a test |
| The held point of space has no marker before the second tap | Checked in step 2 against what Segment shows; written here |

## Proof

- The gate at each step: `flutter analyze && flutter test && flutter test --platform chrome test/web`.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty; no golden moves.
- The look, release build in headless Chrome, 1280 with a mouse and 400×800 with touch: Parallel plane and Perpendicular to a plane at a tap on a sphere, a parallel line through one, a translation whose vector ends on one; undo of each. What was not seen is written down.

## Progress and gotchas

- **Before the plan** (2027-01-01): the callers of `ToolInput.freePoint` listed in the spec. `PointAndPlaneTool` ignores every `GeoSolid`, a sphere among them, with no reason given. The transforms of space already use the ladder for their later point slots, behind a filter that drops a sphere and answers `wantsPoint`.
- **Baseline** (2027-01-01): analyze clean, 6,268 VM tests.
- **Step 1, done.** `resolveSpacePoint` answers a point, a reason, or neither. The transform tool's `_pointTap` is gone into it.
  - **A sphere behind the ground is seen through, and not refused.** The old filter answered `wantsPoint` for every sphere. Now a sphere in front takes the point and one behind the ground lets the tap fall on the plane, as for Segment. A pyramid, a plane's patch and a face are refused as before.
  - **The probe for "is there a sphere to take it" must not spend an id**, so it is asked with an id of its own that is thrown away.
- **Segment did glue to a circle of another plane, at a place the tap did not name** (the check in the spec's areas of concern). The point was on the circle, at the place nearest the tap's coordinates read as if they were that plane's. Fixed in the ladder itself and not by the filter, in a commit of its own: `_isOfAnotherSheet` is true of such a circle, so no rung glues to it or meets it, for every tool that hands the ladder a tap. The tap falls on the ground. A point on a circle of another plane still takes making that plane active.
- **Step 2, done.** `PointAndPlaneTool` takes a point, then a plane while it has none, and gives every other tap to `resolveSpacePoint`.
  - **Two expectations of its old suite changed**, both announced in the spec: a tap on a line was ignored and now holds a point glued to the line; a second tap on a plane with the plane held was ignored in silence and is now refused as `wantsPoint`.
  - **A new point of a sphere held by the tool has no marker before the second tap**: `previewPositions` reads `position`, which it does not have. Segment is the same today. Left as it is, and looked at in step 5.
- **Step 3, done.** `PointAndLineTool` with `ToolScope.space` takes its taps in `_takeInSpace`; with `ToolScope.plane` the old switch runs untouched. Its existing suite passed unedited.
- **Step 4, done, with two departures from the plan.**
  - **Two suites were edited, where the plan said unedited.** Intent 022's test that the Plane tool ignores a sphere behind the ground now says it is seen through to the plane: keeping the old answer would have meant a second rule beside the shared one. And intent 004's test of what the tool ignores: a circle takes a glued point, and a plane's patch is refused as `wantsPoint` where it was ignored in silence.
  - **A line never takes a point for the Plane tool.** On the ladder a line tapped after two points would hold a third point glued to it, and when the two points are the line's own that is three points in a row and no plane. A second line, and a line after two points, are ignored as before, now with `notUsable`.
- **Step 5, done: the intent is closed (2027-01-01).** A widget test of the Parallel tool on a sphere, mouse and touch; DECISIONS; the README.
  - **A held point of space is marked now, which the plan had left as it was.** The look at phone size showed why it could not stay: the tap for the plane fell on the first perpendicular, which crosses the plane's patch, and by the ladder that is a point of the line. The tool held it with nothing on screen, and the next taps said "This tool cannot use that". `SpacePointPreview` gives the painter the place of such a point, for these tools and for Segment's family and the transforms, which had the same blank.
  - **The gate**: analyze clean, 6,309 VM tests, 64 browser tests; no golden moved; `test/fixtures` and `test/v1_oracle` untouched.
  - **Looked at** in a release build in headless Chrome, light theme, a sphere, a tilted plane and a line, Perpendicular to a plane by its keys (`G J`). At 1280×800 with a mouse: a tap on the sphere, the marker on it, a tap on the plane, the perpendicular through a point of the sphere and dashed inside it; the plane first and then the sphere; with a point held, a tap on the sphere saying "This tool cannot use that". At 400×800 with touch events: the sphere then the plane, and the same refusal.
  - **Not looked at**: a finger on a phone; the dark theme; Parallel plane, the parallel line, the perpendicular plane and the transforms in a browser (domain tests, and the Parallel tool's widget test); undo in the browser.

## What this left

- **A line that crosses a plane's patch takes the tap meant for the plane**, once the plane tools glue. It is the ladder's order, a curve before ground, and the marker now shows what was taken; Esc drops it. A tool that is waiting for a plane could prefer the plane under the tap to a curve.
- The first slot of a transform of space still makes its free point by hand, with no ladder.
- A point in a plane's patch still takes making that plane active.

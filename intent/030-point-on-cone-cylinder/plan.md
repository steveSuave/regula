# Plan: a point that slides on a cone or a cylinder

Written 2027-01-01 from [spec](spec.md) · Status: approved 2027-01-01, with the spec's five decisions as recommended · Branch: `intent-030-point-on-cone-cylinder`

Two stages. Each ends green on the full gate, with a look, and merges to `main`, which deploys it.

- **Stage A — the point: stored, placed by the Point tool, dragged, drawn, saved.**
- **Stage B — the tools of space place it too, and the Generator tool.** The generator only if decision 4 of the spec is taken.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/side_parameter.dart`, new | `angle` and `along`; the normalised form | A |
| `lib/domain/math/round_shape.dart` | On `DiscSolidShape`: `sidePoint`, `sideNormal`, `sideUnder` | A |
| `lib/domain/construction/objects/point_on_side.dart`, new | The kind | A |
| `lib/domain/construction/construction.dart` | `setPointOnSide` | A |
| `lib/domain/commands/set_point_on_side_command.dart`, new | The command | A |
| `lib/domain/construction/mutable_roots.dart` | The new root, displaced and restored | A |
| `lib/domain/tools/side_slide_session.dart`, new | The drag | A |
| `lib/domain/tools/plane_scope.dart` | The Point tool is handed a cone or a cylinder | A |
| `lib/domain/tools/point_resolution.dart`, `point_tool.dart`, `multi_point_tool.dart`, `plane_tool.dart`, `tool.dart` | The rung for surfaces, renamed; stage B opens it to tools of space | A, B |
| `lib/application/persistence/construction_codec.dart` | The types, and their place among the kinds with no sheet | A, B |
| `lib/application/providers/tool_provider.dart` | Start, update and end of the slide | A |
| `lib/presentation/canvas/geometry_canvas.dart`, `geometry_painter.dart`, `hiders.dart`, `screen_figure.dart` | The pointer read on the side; the faint far part | A |
| `lib/presentation/panels/object_kind_label.dart` | The names | A, B |
| `lib/domain/construction/space_incidence.dart` | `onSide` | B |
| `lib/domain/construction/objects/side_line_end.dart`, new | An end of the line of the side through a point | B |
| `lib/domain/tools/generator_tool.dart`, new | The tool | B |
| `lib/main.dart`, `lib/presentation/panels/toolbar.dart`, `lib/presentation/shortcuts/shortcut_table.dart` | The Space menu item and its shortcut | B |
| `CLAUDE.md`, `docs/DECISIONS.md`, `README.md`, `intent/README.md` | The invariant; a section of its own; the feature; status | A, B |

## Order of work

**Stage A**

1. **The readers.** Go through intent 022's list of what needed an arm (the codec, `MutableRoots`, the kind label, the canvas's pointer-down, the far-side test) and what intents 032 and 033 added since. Read how a point glued to a circle turns its stored angle into a place, and confirm it is the angle from the sheet's first axis about the centre. Write here what was found. No code.
2. **The kernel.** `SideParameter`, and on `DiscSolidShape` the point at a pair, the outward normal at an angle, and `sideUnder`. Tests:
   - the point at a pair is on the solid's surface (`contains`, and the side's equation to rounding), right and oblique, cone and cylinder;
   - a pair read by `sideUnder` from the pointer line through a known point gives that point back;
   - facing and facing away: the two answers for one pointer line are the two meets, and each has the normal it was asked for;
   - **continuity**, a pointer swept in small steps across the outline, across each rim, through the apex, and across the place where the view direction enters the cone: no step moves the point farther than a bound set by the step;
   - a finger past a rim leaves `along` at exactly 0 or 1 and the angle unchanged;
   - a view along the axis, along a line of the side, and from below the base;
   - a solid a million units from the origin and one of radius 1e6;
   - `along` outside `[0, 1]` and an angle outside `(−π, π]` name the points the spec says.
3. **The kind, the mutation, the command, the probe.** Tests:
   - the point keeps its angle and its share while the base circle's centre, its radius and the apex or top are dragged;
   - **a point glued to the base circle at the same angle is the foot of its line of the side**: the three are in line with the apex, or the two are a translate of the rise on a cylinder;
   - the solid undefined and back, the point where it was; a flat solid, the point defined;
   - the command applied, undone and redone, both numbers compared by bits;
   - `setPointOnSide` on another kind throws; the constructor refuses a sphere and a cut part;
   - `MutableRoots` displaces and restores it, `along` staying in range.
4. **The file.** Tests: the round trip, bytes equal; an `along` of 1.5 and an angle of 7 kept as written; a non-finite number and a parent that is neither a cone nor a cylinder are format errors; the new kind in the round-trip sweep; the version stamped is the one stamped without it.
5. **The Point tool.** `PlaneScope` and the rung. Tests: a tap on the side of each solid, right and oblique; on a flat end, what it did before; on the base circle, glued to the circle; on an existing point, as before; beside the solid, a free point; a cone behind the ground of an active face, the face's; one undo; a planar document's taps unchanged; intent 022's and 032's suites green with only the renamed symbols edited.
6. **The drag.** `SideSlideSession`, the provider, the canvas. Tests:
   - at session level: a drag ends in one command, a return to the start in none, a cancel leaves the bytes of the document unchanged, an undo under the gesture is survived, and a drag to the apex and away ends with the angle of the line it left on;
   - at widget level, 1280×800 with a mouse and 400×800 by touch: the point stays within a pixel of the pointer over the side; past a rim it is on the rim; off sideways it is on the outline; a point grabbed on the far part stays there; the solid's own points do not move.
7. **The picture and the names.** The faint far part, the kind labels "Point on a cone" and "Point on a cylinder", the image under each transform of space. New golden `point_on_side_light`; no other golden moves.
8. **Stage A closes.** Fixture `test/space_fixtures/point_on_side.rgl`, dragged at session level; the invariant in CLAUDE.md; DECISIONS §"A point on a cone or a cylinder is glued by an angle and a share of the height"; README; the look; the gate; merge.

**Stage B**

9. **The rung for tools of space.** `resolveSpacePoint` and `MultiPointTool` take a cone or a cylinder as they take a sphere, and no longer refuse its side as ground. Tests: Segment, Line, Ray, Midpoint, Distance, Plane through three points and Perpendicular to a plane, each by a tap on a side, each in one undo; a tool of the plane still makes its point in the plane; a tap on a flat end with a tool of space is what it was.
10. **The generator.** `onSide`, `SideLineEnd`, the Generator tool, its menu item and shortcut, the codec. Tests:
    - `onSide` true of the point's own solid and false of another through the same place;
    - the segment runs from rim to apex, or rim to rim, through the point, while the point and the solid are dragged;
    - at the apex the segment is the one at the stored angle;
    - a tap on bare side makes the point, the ends and the segment in one undo; a tap on a point that is not on a side is refused with a reason;
    - the round trip, and the shortcut not taken by another action.
11. **Stage B closes.** README, DECISIONS, the look, the gate, merge; the status row and the candidates in `intent/README.md`.

One commit a step, or one for several steps whose tests lean on each other, as intent 022's steps 2 to 6 did.

## Risks

| Risk | What is done about it |
|---|---|
| `sideUnder` jumps at a boundary on a cone | Step 2's continuity sweeps come before anything is built on it; if a boundary cannot be made continuous it is written here and the point lags there instead of jumping |
| A switch over point kinds misses the new one in silence | Step 1's list; the round-trip sweep; one test that runs the point through every transform of space |
| The general drag takes the point first and moves the solid | The slide is tried before it, and step 6 asserts the solid's points are bitwise where they were |
| The renamed rung changes what a sphere does | Intent 022's and 032's tests are edited for names only, and the diff of those files is read for anything else |
| A tap on a flat end is read as the side, or the reverse | Step 5 tests both on each solid from above and from the side |
| The base circle's angle is not the one assumed | Step 1 reads it, and step 3's foot test fails if it is not |
| The Generator's shortcut collides | Step 10 picks it from the table and the table's own uniqueness test covers it |

## Proof

- **The gate** at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**, release build, headless Chrome, 1280 with a mouse and 400×800 with touch: a point placed on a cone and on a cylinder; dragged to each rim, to the apex and away, to the outline and back; the view turned and a point taken from the far part; the apex and the base circle dragged under it; in stage B a segment between two points of a side and a generator on each solid; undo of each where the script can reach it. What was not seen is written down.

## Progress and gotchas

- **Before the plan**: the readers of `PointOnSphere` are 43 lines in 13 files of `lib/`. `surfacePointUnder` gives where the view ray enters a round solid and does not say whether that is the side or an end; `sideUnder` is what tells them apart. Nothing in `lib/domain/` draws a line of the side today.
- **Baseline** (2027-01-01, before any code): analyze clean, 6,353 VM tests.
- **Step 1, done.** A point glued to a circle stores its polar angle about the centre in its sheet's axes (`PointOnObject`, "a circle keeps its polar angle"), and a `DiscSolidShape`'s `u` and `v` are those axes. So the side's angle is the base circle's, as assumed. The readers are intent 022's: the codec (its kinds with no sheet, its list of space types, write and read), `MutableRoots`, the kind label, the canvas's pointer-down ahead of the general drag, and the far-side test. `onSphere` and intent 033's image rule are about spheres and need nothing. By `spacePosition`, so nothing to change: the painter's dot and name, the hit test, Fit, the transforms' images, Hide, Delete, Name points, texts.
- **Steps 2 to 7, done, in one commit**: the kernel, the kind, the file, the Point tool, the drag and the picture lean on each other's tests. `SideParameter`, `DiscSolidShape.sidePoint`, `sideNormal`, `sideFacing` and `sideUnder`, `PointOnSide`, `Construction.setPointOnSide`, `SetPointOnSideCommand`, `SideSlideSession`, the codec, the canvas, `isOnFarSideOfItsSurface`, golden `point_on_side_light`; the other 51 goldens did not move.
  - **The continuity sweep found a jump, and it is fixed.** Off the outline the place was the nearer of the two bounding lines of the side, each held to its ends first. Below the base the two rim ends are equally near somewhere, and the point leapt a diameter between them. The lines are now carried on past the base (and past a cylinder's far rim), so the part's picture is a convex strip or wedge with one nearest place, and the share is held to `[0, 1]` afterwards.
  - **Continuity is measured on the picture, not in space.** Seen nearly along the axis, a pixel of the pointer at the outline is a long way up the side: the point stays under the finger and its depth moves fast. The sweep measures what the screen shows.
  - **Placing reads the side by its own function, `sideFacing`**, and not by a flag on `sideUnder` as the spec's words had it: the tap is on the side when the meet that faces the viewer lies between the ends. It needs the view direction, so an input that does not say which way the viewer looks puts no point on a side. A sphere needs none and still takes such a tap.
  - **A gesture keeps an angle that is already within the turn to the bit.** Wrapping every angle through `atan2` changed its last bit, and a drag back to its start was then a command.
  - **The rung is one, so Segment and its kin place points on a side already in stage A.** `MultiPointTool` asks the same ladder with the same flag. What stage B still opens is `resolveSpacePoint`, the tools with another operand.
  - **A rule that passed over a curve lying behind the surface was tried and taken out.** At a finger's reach, low on a cone seen from above, the far half of the base circle is near every tap and takes the point. Passing it over also took a tap on a section's chord, dashed behind the side, away from the chord (`round_section_flow_test`). A stroke under the finger is what was tapped; the order stays. The widget tests look at their solids from low down, where a tap on a side falls far behind the base.
  - **With touch, a tap low on the facing line of a cylinder takes the centre of its base**, 16 pixels away behind the side, and the Point tool then has nothing to add. Points have always been taken before surfaces.
  - `isOnFarSideOfItsSphere` is `isOnFarSideOfItsSurface`; `pointOnSphereUnder`, `onSpheres` and `pointsOnSpheres` are `pointOnSurfaceUnder`, `onSurfaces` and `pointsOnSurfaces`. Intent 022's tests changed by those names only.
  - The fixture `test/space_fixtures/point_on_side.rgl` and its session-level drags came with the codec, ahead of step 8.
  - Gate: analyze clean, 6,485 VM tests, 64 browser tests, 52 goldens.
- **Step 8, done: stage A is closed (2027-01-01).** `test/space_fixtures/point_on_side.rgl` is what `buildPointOnSide` builds, and is dragged at session level, the solids and the points on them. The invariant in CLAUDE.md, DECISIONS §"A point on a cone or a cylinder is glued by an angle and a share of the height", and the README came with the code.
  - **Looked at** in a release build in headless Chrome, in the dark theme. At 1280×800 with a mouse: the fixture loaded; P dragged down its line and past the base (on the rim, the same angle), up past the apex (at the apex, the angle it arrived with), down another line, off to the left (on the outline) and back; Q dragged on the part of the cylinder that faces away, faint throughout and the segment to it dashed; the Point tool by its key, a tap on the cone, one on the side of the cylinder and one on its far end (a point on each side, and a free point of the plane); Segment by its key, a tap on each solid. At 400×800 with touch events, the cone filling the screen: P dragged the same way, and the Point tool from the menu, a tap high on the cone.
  - **Not looked at**: a finger on a phone; the light theme (the golden is light); undo in the browser; the view turned by hand; a solid dragged under its point in the browser (session-level tests).
  - **At phone size with the whole fixture on screen, a finger on P took the name of O**, 20 pixels away: a name within reach is grabbed before a point, as it always was. The look was redone with the cone filling the screen.
  - **At phone size a tap low on the facing line of the cone was refused**: the centre of the base, behind the side, is within a finger's reach there. The gotcha above, seen.
  - **A free point made by a tap on a cylinder's far end is drawn on the end** and is in the base plane behind the solid. A point behind a solid has always been drawn as if in front.
- **Steps 9 to 11, done: stage B is closed (2027-01-01).**
  - **Step 9 was two lines.** `resolveSpacePoint` asked for a sphere in two places and now asks `hostsSurfacePoints`. `_isSolidGround` was left as it is on purpose: a cone or a cylinder stays solid ground, so a tap through a flat end, or on a solid behind the ground, is still refused as wanting a point. Segment, Line, Ray, Midpoint and Distance already placed their points on a side after stage A, through `MultiPointTool.pointsOnSurfaces`.
  - **Tests are by class of tool, not one per menu item**: Segment (`TwoPointTool` of space), Plane, Perpendicular to a plane (`PointAndPlaneTool`), a planar `TwoPointTool`, and the flat end. Line, Ray, Midpoint and Distance have no test of their own on a side; the look placed a Segment in stage A.
  - **The shortcut is `X J`.** `X G` is taken; J was free with and without shift.
  - **The fixture gained the two lines** (`pf`, `pg`, `qf`, `qt`, `qg`), so `point_on_side.rgl` and the golden `point_on_side_light.png` were written again. The golden shows the cone's line whole and the cylinder's dashed, behind the solid.
  - **A far end on a cone is an `ArgumentError` in the constructor**, which the decoder reports as a format error, as it does for the other kinds.
  - **Looked at** in a release build in headless Chrome at 1280×800 with a mouse, dark theme: `X J`, a tap on P (the foot and the segment to the apex), a tap on the bare side of the cylinder (the point, two ends and the segment), a tap on the cylinder's far end (refused, with the message "Tap the curved side of a cone or a cylinder, or a point placed on one"), P again (nothing added), then P dragged round and up the cone with its line following.
  - **Not looked at**: the Generator tool by touch or from the Space menu; undo in the browser; Plane and Perpendicular to a plane on a side in the browser (tool-level tests).

## What this left

- **An end of a line of the side is never drawn faint**, also on the part that faces away. `isOnFarSideOfItsSurface` knows `PointOnSide` and not `SideLineEnd`.
- **`onSide` is asked by the Generator tool only.** It does not know a point of the base circle or a meet of a line with the solid, and no tool yet needs it to: a plane touching a cone along a line of its side would.
- **A tap at a finger's reach of a stroke behind a side is taken by the stroke** (the far half of the base circle, the base centre), and a name within reach is grabbed before a point. Both are older than this intent and are seen most at phone size.
- **A free point made through a cylinder's flat end is in the base plane**, and is drawn as if in front of the solid.

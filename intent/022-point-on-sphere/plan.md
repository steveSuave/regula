# Plan: a point that slides on a sphere

Written 2027-01-01 from [spec](spec.md) · Status: approved 2027-01-01, with the spec's six decisions as recommended; done 2027-01-01, both stages · Branch: `intent-022-point-on-sphere`

Two stages. Each ends green on the full gate, with a look, and merges to `main`, which deploys it.

- **Stage A — the point: stored, placed by the Point tool, dragged, drawn, saved.**
- **Stage B — the other tools of space place it too.** Only if decision 5 of the spec is taken.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/projective/space/sphere_parameter.dart`, new | `u` and `pole`; to a direction and back | A |
| `lib/domain/projective/space/sphere3.dart` | `pointUnder`: the pointer's line read on the sphere, near or far, and on the outline when it misses | A |
| `lib/domain/construction/objects/point_on_sphere.dart`, new | The kind | A |
| `lib/domain/construction/construction.dart` | `setPointOnSphere` | A |
| `lib/domain/commands/set_point_on_sphere_command.dart`, new | The command | A |
| `lib/domain/construction/mutable_roots.dart` | The new root, displaced and restored | A |
| `lib/domain/construction/space_incidence.dart` | `onSphere` knows it | A |
| `lib/domain/tools/sphere_slide_session.dart`, new | The drag | A |
| `lib/domain/tools/point_resolution.dart`, `point_tool.dart`, `tool.dart` | The rung; stage B opens it to tools of space | A, B |
| `lib/domain/tools/transform_images.dart`, `transform_equivalence.dart` | Its image is a point's image | A |
| `lib/application/persistence/construction_codec.dart` | The type, and its place among the kinds with no sheet | A |
| `lib/application/providers/tool_provider.dart` | Start, update and end of the slide | A |
| `lib/presentation/canvas/geometry_canvas.dart`, `geometry_painter.dart`, `label_layout.dart` | The pointer read on the sphere; the faint far side | A |
| `lib/presentation/panels/object_kind_label.dart`, `object_tree_panel.dart` | Its name | A |
| `CLAUDE.md`, `docs/DECISIONS.md`, `README.md`, `intent/README.md` | The invariant; a section of its own; the feature; status | A, B |

## Order of work

**Stage A**

1. **The readers.** Read every switch and `is` test over the kinds of point, and every place a derived point is dragged, and write here which need an arm. No code.
2. **The kernel.** `SphereParameter` and `Sphere3.pointUnder`. Tests:
   - the harness's families in Dart, at its bounds;
   - `|u| ≤ 1` for every direction read, and the pole chosen by the sign of `z`, level counting as down;
   - a stored `u` with `|u| > 1` names the point its reciprocal names under the other pole;
   - `pointUnder`: on the sphere to rounding; near and far are mirror images in the plane through the centre across the view; continuous across the outline from both sides; a sphere of radius 1e6 a million units from the origin; a view along each axis.
3. **The kind, the mutation, the command, the probe.** Tests:
   - the point is at the radius from the centre through a drag of the centre and of the through point, and its direction does not change;
   - the sphere undefined and back, the point where it was;
   - the command applied, undone and redone, the stored value compared by bits;
   - `setPointOnSphere` on another kind throws;
   - `onSphere` is true of its own sphere and false of another through the same place;
   - the probe: a line through two such points meets the sphere again in points the probe calls the same as them, and a free point that only happens to sit where one is stays distinct.
4. **The file.** Tests: the round trip, bytes equal; a `u` past the unit disc kept as written; a non-finite `u`, a bad pole and a parent that is no sphere are format errors; the new kind in the round-trip sweep that caught `SphereCenter`; the version stamped is the one stamped without it.
5. **The Point tool.** Tests: a tap on each kind of sphere; on a section circle of it, glued to the circle; on an existing point, nothing; beside the sphere, a free point as today; one undo; a planar document's taps unchanged.
6. **The drag.** `SphereSlideSession`, the provider, the canvas. Tests:
   - at session level: a drag ends in one command, a return to the start in none, a cancel leaves the bytes of the document unchanged, and an undo under the gesture is survived;
   - at widget level, 1280×800 with a mouse and 400×800 by touch: the point stays within a pixel of the pointer over the sphere; off the sphere it is on the outline; a point grabbed on the far side stays there; the sphere itself does not move; a drag across each pole covers the same distance on screen as one across the equator.
7. **The picture and the names.** The faint far side, the kind label, the tree, the image under each transform of space. New golden `point_on_sphere_light`; no other golden moves.
8. **Stage A closes.** Fixture `test/space_fixtures/point_on_sphere.rgl`, dragged at session level; the invariant in CLAUDE.md; DECISIONS §"A point on a sphere is glued by one complex number"; README; the look; the gate; merge.

**Stage B**

9. **The rung for tools of space.** Tests: Segment, Line, Ray, Plane through three points and Sphere through four, each by taps on a sphere, each in one undo; a tool of the plane still makes its point in the plane and not on the sphere; the Sphere tool's second tap on another sphere makes a point of that sphere.
10. **Stage B closes.** README, DECISIONS, the look, the gate, merge; the status row and the candidates in `intent/README.md`.

One commit a step, or two where a step has a domain and a presentation half.

## Risks

| Risk | What is done about it |
|---|---|
| A switch over point kinds misses the new one in silence | Step 1's list; the round-trip sweep; one test that runs the point through every transform of space |
| The general drag takes the point first and moves the sphere | The slide is tried before it, and step 6 asserts the sphere's centre is bitwise where it was |
| The point jumps as the finger crosses the outline | `pointUnder` is tested for continuity there from both sides, at the kernel and on screen |
| The Point tool's new rung changes a planar document | The rung is asked only when the scope reports a sphere seen through; goldens, and the existing tool suites unedited |
| Stage B changes what a tap means for tools people already use | It is a separate stage with its own approval, and the plane's tools are not touched |
| A faint point is not seen at all on a phone in sunlight | The opacity is chosen at the look, at phone size, in both themes, and written here |

## Proof

- **The gate** at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**, release build, headless Chrome, 1280 with a mouse and 400×800 with touch: a point placed on a sphere and dragged over a pole, to the outline, off it and back; the view turned and the point taken from the far side; the sphere grown and moved under it; a tangent plane at it; a plane through the centre and two such points, and its section; undo of each. What was not seen is written down.

## Progress and gotchas

- **Before the plan**: the harness, 2,000,000 directions, worst round trip 5.8e-16. The view is orthographic, so the pointer is a line along one direction and `surfacePointUnder` already gives the near point for a tap.
- **Found while reading**: points behind a solid are drawn as if in front today; only a tool that takes one says so. The faint far side is new drawing, and is decided by the point's own direction and not by the hiders.
- **Baseline** (2027-01-01, before any code): analyze clean, 6,182 VM tests.
- **Step 1, done.** The readers are few, because a point of space with no sheet already exists (`LineSphereIntersectionPoint`) and is read by `spacePosition` everywhere:
  - need an arm: the codec (its kinds with no sheet, its list of space types, write and read), `onSphere`, `MutableRoots`, the kind label, the canvas's pointer-down ahead of the general drag;
  - by `spacePosition`, so nothing to change: the painter's dot and name, the hit test, Fit, the transforms' images (a point's image is built from the point, whatever its kind), Hide, Delete, Name points, texts.
- **Steps 2 to 6, done, in one commit**: the kernel, the kind, the file, the Point tool and the drag lean on each other's tests. `SphereParameter`, `Sphere3.pointUnder`, `PointOnSphere`, `Construction.setPointOnSphere`, `SetPointOnSphereCommand`, `SphereSlideSession`, the codec, and the canvas.
  - **`|u| ≤ 1` holds to rounding, not exactly**: on the level circle a read `u` can have a squared size of 1 + 2e-16. Nothing rests on the exact bound.
  - **A `u` outside the unit disc is read through its reciprocal.** The spec said "evaluated as written"; squared as it stands, 1e200 overflows and the point would be nowhere. It is still kept as written in the file. The spec is corrected.
  - **How the Point tool is handed a sphere departs from the spec's words.** The spec read the sphere off `ToolInput.seenThrough`. That is only the best-ranked thing under the tap, and it cannot tell a sphere in front of the ground from one behind it. So `PlaneScope` hands the Point tool the sphere among its hits, and the rung compares depths: the sphere takes the point when its surface under the tap is nearer the viewer than the active plane's ground there. With a face of a cube active and a sphere inside the cube, a tap on the face is still the face's.
  - **A sphere whose centre is on the active plane is tapped on its upper half only.** On the lower half of its picture the view line meets the plane before the surface, and the tap is the plane's. That is the rule above and it is what is seen.
  - **An existing point of a sphere under the Point tool's tap is refused as "not in the plane"**, like every point of space. Nothing is doubled.
  - **The coincidence probe does not ask points with no sheet at all** (`coincidentExistingPoint` returns at a null `position`), so the plan's test of a line's second meet is not one it can run. The new root is tested on `MutableRoots` itself, and it matters to planar points built on such points and to the prover's filter.
  - Two tests of intent 026 used the Point tool as "any tool of the plane" to ask what the scope passes over. They use a tool that does nothing now, and one canvas test that tapped through a sphere with the Point tool uses the Circle tool.
  - **In a widget test the first move of a drag only makes it a drag**; the preview starts at the next. A mouse needs about 18 pixels too. The new tests begin each drag with a move of 30.
  - The fixture `test/space_fixtures/point_on_sphere.rgl` came with the codec, ahead of step 8.
- **Step 7, done.** A point on the far side of its sphere is painted at `farSideAlpha`, 0.4, dot and name, by `isOnFarSideOfItsSphere`: asked of the point's own direction, and not while its sphere is hidden. The kind label is "Point on a sphere". The image under each transform of space needed no arm and is tested: it lies on the image of the sphere wherever the point is dragged. Golden `point_on_sphere_light`; the other 50 did not move.
  - The figure's first two points faced the viewer so squarely that every great circle through the near one was seen edge-on. They were moved for the picture.
- **Step 8, done: stage A is closed (2027-01-01).** `test/space_fixtures/point_on_sphere.rgl` is what `buildPointOnSphere` builds, and is dragged at session level, the sphere and the points on it.
  - **Looked at** in a release build in headless Chrome. At 1280×800 with a mouse: the fixture loaded; P dragged over the sphere, off it onto the outline (its tangent plane seen edge-on there) and back in; Q dragged on the far side, faint throughout; the Point tool by its key, a tap on each sphere and one beside, giving two points on spheres and a free point. At 400×800 with touch events: P and Q dragged the same way, and the Point tool from the menu, a tap on the large sphere and one on bare ground. Light theme.
  - **Not looked at**: a finger on a phone; the dark theme; undo in the browser (the shifted and the modified keys do not reach the app from the script; widget tests cover it); the view turned by hand to bring a far point to the front; a tangent plane made by the tool at a new point (domain tests).
  - At phone size a tap on the small sphere 11 pixels from its centre took the centre, which is a point of space and was refused. A finger's reach finds a point before a surface, as everywhere.
- **After the merge of stage A**, CI, the benchmarks and the deploy were green (runs 53121477361, 53121477372, 53121477412).
- **Step 9, done.** `MultiPointTool.pointsOnSpheres` is true of a tool of space, and `collectVertex` passes it to the ladder; `pointOnSphereUnder` is public for the Plane tool, which is not a `MultiPointTool` and makes its own points.
  - **The Plane tool used to ignore a tap on a sphere**, not to put a point behind it as the spec said of every such tool. It makes a point of the sphere now, and still ignores a sphere that stands behind the ground.
  - **Midpoint and Distance are tools of space too, so they got the rung** without being named in the spec. A first tap on a sphere with Midpoint is still its centre; with a point held, a tap on a sphere is a point of it.
  - Perpendicular to a plane, Parallel plane and the other tools that take "a point and a plane" or "a point and a line" make their own free point by hand and ignore a solid under the tap. They were left as they are.
  - The stage A test that held Segment to the plane behind the sphere is the stage B test of the opposite.
- **Step 10, done: stage B is closed, and the intent (2027-01-01).**
  - **Looked at** in a release build in headless Chrome. At 1280×800 with a mouse: Segment by its key, two taps on the large sphere (a chord, dashed inside it), then a tap on the small sphere and one on bare ground. At 400×800 with touch events: Segment from the menu, two taps on the large sphere. Light theme.
  - **Not looked at**: a finger on a phone; the dark theme; Line, Ray, Plane and the Sphere tools on a sphere in a browser (domain tests, and Segment's widget test with mouse and touch).
  - A second script run against a page left at phone size finds it drawn at scale 1 and its taps land elsewhere, as the memory note says. The phone look was redone as one run from a fresh load.

## What this left

- Points on the side of a cone or a cylinder, arcs of great circles and spherical triangles, and a locus driven by such a point: the intent left them out.
- The tools that take "a point and a plane" or "a point and a line" (Perpendicular to a plane, Parallel plane, and the like) still ignore a tap on a sphere.
- The image of a point on a sphere is a point's image. It lies on the image of the sphere and is not known to by construction, so a tangent plane cannot be asked for at it.
- A point behind any other solid is still drawn as if in front. Only a point on the far side of its own sphere is faint.


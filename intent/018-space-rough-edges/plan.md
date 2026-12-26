# Plan: the rough edges of working in 3D

Written 2026-12-26 from [spec](spec.md) · Status: done 2026-12-26, both stages merged · Branch: `intent-018-space-rough-edges`

Two stages. Each is merged to `main` when complete, which deploys it.

## Files that change

| File | Change |
|---|---|
| **Stage 1** | |
| `lib/presentation/panels/delete_selection.dart` | the list without a solid's own parts |
| `lib/presentation/canvas/space_hit_tester.dart` | `objectsWithin` a screen rectangle |
| `lib/application/providers/box_select_provider.dart`, new (and generated) | the flag, off with 3D, with a tool and with a new document |
| `lib/presentation/canvas/view_controls.dart` | the Select button |
| `lib/presentation/canvas/geometry_canvas.dart` | the box while the flag is on; which containment test is asked |
| `lib/main.dart` | the button's press; `Esc` and `V` |
| `lib/domain/tools/tool.dart` | the reason on `ToolIgnored`; the new reasons |
| `lib/domain/tools/intersection_tool.dart`, `section_tool.dart`, `area_tool.dart`, `volume_tool.dart`, `distance_tool.dart`, `line_distance_tool.dart`, `angle_tool.dart` | their reasons |
| `lib/application/providers/tool_provider.dart` | which reason is kept, and when |
| `lib/presentation/canvas/active_plane_chip.dart` | the messages |
| **Stage 2** | |
| `lib/presentation/canvas/hiders.dart`, new; `geometry_painter.dart` | the painter's hiders as a function both use |
| `lib/domain/tools/tool.dart`, `lib/application/providers/tool_provider.dart` | the hidden hit, and whether the tool took it |
| `lib/presentation/canvas/geometry_canvas.dart`, `active_plane_chip.dart` | the ring and the message |
| `lib/domain/tools/round_solid_tool.dart` | adapters for the centre and the rim |
| **Both** | |
| `docs/DECISIONS.md`, `README.md`, `intent/README.md` | the rules; the features; status |

## Order of work

**Stage 1**

1. **Baseline**: analyze, VM suite, browser suite. Counts recorded here.
2. **The delete dialog.** Tests: a fresh cylinder, by the Delete tool and by the key, goes without a dialog and one undo restores it; with a point on the far circle the dialog names that point alone; a pyramid whose face was worked in and emptied; a circle under a cylinder names the cylinder alone.
3. **What a box takes.** Tests of `objectsWithin` per kind, tilted and not, each just inside and just outside: a pyramid with its apex and edges, a sphere, a cone, a plane, a circle in a turned plane, an ellipse partly off the canvas, a section, a line, a hidden object, a face's plane. Then the canvas with 3D off: a box round a whole pyramid takes all of it. The existing band tests stay as they are.
4. **The Select button.** Widget tests at 1280 and 400 px wide, by mouse and touch: a box over empty canvas and one that starts on a solid, on a patch and on the lift handle; the next drag orbits; every way to switch it off; two fingers; a slow start; `ViewControls` still covers nothing. DECISIONS: the orbit bullet of §"The space view is a camera over one document".
5. **Taps that do nothing.** A table test through the tool provider: each row of the spec's table, in 3D and silent in 2D, the edge-on order, the undo stack unchanged, and the message gone after the next good tap. DECISIONS: §"The active plane".
6. **Gate, then a look** in headless Chrome at desktop size with a mouse and phone size with touch. Merge, check the runs.

**Stage 2**

7. **The hiders move out of the painter**, in a commit that changes nothing else. Every golden and the hidden-line tests as they were.
8. **The hidden point.** Tests: a back corner of a cube behind a face, taken by Segment first and last and by a planar tool through an adapter; the same corner from the other side says nothing; Area over a hidden point says nothing; straight down says nothing; ring and message gone after the next tap.
9. **The round solids' base.** Tests: a cone and a cylinder on a pyramid's apex and base corner, in the plane through them; an existing adapter reused; the preview rings the tapped points; the same point as centre and rim is still passed over; a drag of each; undo; a round trip through the codec and a link; a point merely in the plane refused. DECISIONS: the last bullet of §"Cones and cylinders" is replaced.
10. **Gate, then a look** as in step 6. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| The flag stays on after `Esc` with no tool active: deactivating nothing changes no state, so nobody is told | `Esc` and `V` switch it off by name. Tested in step 4 |
| The box while the camera glides | A press already ends the glide, and the box reads the camera it ended at |
| An existing test expects silence where a reason now appears | `ToolIgnored` keeps its type, so tests of a tool's answer stand. A test that reads `lastRefusal` in 3D is changed only if its claim is one the spec reverses, and that is recorded here |
| Asking for the hiders on each tap is slow | Only for a tool's tap in 3D whose first hit is a point |
| Moving the painter's hiders changes a picture | Step 7 is its own commit, with goldens before and after |

## Progress

**Baseline** (2026-12-26, at `533e3fbd`): analyze clean, 4866 VM tests, 47 browser tests.

**Step 2, the delete dialog**, done 2026-12-26. The tests are a file of their own, `test/presentation/delete_dialog_space_test.dart`; all five failed before the change.

**Step 3, what a box takes**, done 2026-12-26. Per kind under five cameras in `test/presentation/canvas/box_contents_test.dart`; the canvas with 3D off in `test/presentation/box_select_flow_test.dart`, which without the change takes the base and leaves the rest, as the intent says. In plan, base-plane objects are handed to the planar test and not only held equal to it.

**Step 4, the Select button**, done 2026-12-26. Gate: analyze clean, 4893 VM tests, 47 browser tests.

- The hint on turning the figure is not shown while Select is on: the next drag would not turn it.
- **A bug that was there before, in 2D too, fixed in a commit of its own.** When the last finger of a pinch lifted without moving, the canvas went on navigating, and the next one-finger drag panned. It broke requirement 7. A first pointer now always starts a new gesture.

**Step 5, taps that do nothing**, done 2026-12-26. Gate: analyze clean, 4920 VM tests, 47 browser tests. No existing test had to change. Three departures, all now in the spec:

- "Built, but there is nothing to show in this position", and not "until the two meet": an angle between parallel planes is built and unseen too, and those two never meet.
- The skew message is for two lines only. `liesIn` does not know which planes hold a circle, so of a circle and a line it could deny a plane that is there. Those two are told that Intersection cannot combine them.
- Area gives its own message for any object it cannot measure, not only for round solids.

**Step 6, the look**, done 2026-12-26 on the release build, in headless Chrome at 1280 × 800 with a mouse and 400 × 800 with touch, on a pyramid, a cylinder and two spheres:

- Select tints, draws one box, takes the whole pyramid, and the next drag turns the figure. The camera does not move under the box.
- With the mouse the cylinder went without a dialog, with its far circle. By touch the same tap took the far circle alone, which a finger's wider reach finds first.
- "Intersection cannot combine those two" with the mouse. By touch the small spheres gave way to their points, and the general message showed; the widget test covers the other at 400 px.
- No console errors. Not looked at on a real phone.

**Stage 1 is complete** and merged to `main`. Next: step 7.

**Step 7, the hiders move out of the painter**, done 2026-12-26: `hidersOf` in `lib/presentation/canvas/hiders.dart`. The goldens, the painter's tests and the hidden-line tests (235) pass before and after, unedited.

**Step 8, the hidden point**, done 2026-12-26. Tests in `test/presentation/hidden_point_test.dart`, wide with a mouse and at 400 px with touch.

- Hidden includes *inside* a solid, because an edge there is dashed: the centre of a sphere, and the base centre of a cylinder seen from above, are announced too.
- Hide, Delete, Name Points and Copy Style say nothing, as in step 5.
- When the tap also built something that cannot be seen yet, both messages show, one under the other.
- **Found on the way and fixed:** a point used a second time through an adapter was not ringed, because only an adapter still waiting for its first commit was traced back to the point the user sees.

**Step 9, the round solids' base**, done 2026-12-26. Tests in `test/application/providers/round_solid_base_test.dart`, for a cone and a cylinder each, through the tool notifier. The tool's own tests pass unedited.

- A *new* point on an edge that lies in the plane can be the centre or the rim too. The rule is the same one, and the planar Circle tool takes such a tap.

**Step 10, gate and look**, done 2026-12-26. Gate: analyze clean, 4944 VM tests, 47 browser tests. Looked at on the release build in headless Chrome, 1280 × 800 with a mouse and 400 × 800 with touch, on a square pyramid with one corner behind it:

- Segment from the hidden corner C, and one ending at it: named and ringed each time, and gone after the next tap.
- With a side face active, a cone about the apex O through the base corner A: both ringed, the base circle in the face's plane, its far point handed over with its lift handle.
- On a phone a small figure is a hazard of its own: a finger's reach finds a hidden edge before the face, so the face does not become active. That is how taps have worked since intent 004, and nothing here changed it.
- No console errors. Not looked at on a real phone.

**The intent is complete.**

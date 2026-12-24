# Plan: Hide, Delete and Name Points work on objects of space

Written 2026-12-24 from [spec](spec.md) · Status: done 2026-12-24 · Branch: `intent-010-space-hide-delete`

One stage, merged to `main` when complete, which deploys it.

## Files that change

| File | Change |
|---|---|
| `lib/domain/tools/tool.dart` | `ToolScope.tapped` |
| `lib/domain/tools/plane_scope.dart` | passes a `tapped` tool's input through |
| `lib/application/providers/tool_provider.dart` | no edge-on message for a `tapped` tool |
| `lib/domain/tools/visibility_tool.dart`, `delete_tool.dart`, `name_points_tool.dart`, `copy_style_tool.dart` | declare the scope |
| `test/application/providers/tool_provider_test.dart` | the reproduced cases, per tool |
| `test/domain/tools/` (the four tools' tests, and the scope's) | the declared scope; pass-through |
| `test/presentation/hide_tool_flow_test.dart`, `delete_tool_flow_test.dart`, `name_points_flow_test.dart` | taps on the canvas in the space view |
| `docs/DECISIONS.md` | the `PlaneScope` entry gains the fourth scope |
| `intent/README.md` | status; the scaffolding in the delete dialog as a candidate |

## Order of work

1. **Baseline**: analyze, VM suite, browser suite. Counts recorded here.
2. **Failing tests at the tool provider**, for each tool where it applies: a sphere; a plane; a segment to a lifted point; an object in the active plane by construction only; a flat object with the plane edge-on; a lifted polygon in front of a flat one; an empty tap edge-on. Each checks what changed, the undo stack and the message.
3. **The scope**, its two readers and the four tools, until step 2 passes. DECISIONS in the same commit.
4. **Canvas tests**: hide a solid and bring it back with Show/Hide; delete a plane with dependents, cancelled and confirmed, then undone; the lifted polygon in front of the flat one, where the dialog and the deletion agree; delete the active plane; name a pyramid's apex; hide an object in the Front view.
5. **Gate, then a look** in headless Chrome at desktop size with a mouse and phone size with touch. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| An existing test relies on one of these tools being refused | Step 3's full run finds it. It is changed only if its claim is one the intent reverses, and that is recorded here |
| A `switch` over `ToolScope` elsewhere | None today: the two readers compare values, and both are edited |

## Progress

**Baseline** (2026-12-24, at `087098c5`): analyze clean, 4559 VM tests, 20 browser tests.

**Steps 2 to 4** done 2026-12-24: 4604 VM tests, 20 browser tests. No existing test had to change.

- The new tests are two files of their own, not additions to seven: `test/application/providers/tapped_scope_test.dart` puts every tool through one table of taps, and `test/presentation/tapped_tools_space_test.dart` does the canvas at 1280 and 400 px wide. All of them failed before the change.
- From the front, a corner behind an edge is over it on screen, and a point wins the tap. Hide then takes the point. That is the hit test's order, which the intent leaves alone.

**Step 5, the look**, done 2026-12-24 on the release build:

- In Chrome with a mouse: a ball, a pyramid, a plane and an edge to a lifted point hidden and brought back; a lifted polygon deleted in front of a flat one, which stayed; the dialog naming the wall that a corner carries, cancelled; two points named while that wall was the active plane; an edge and the ball hidden in the Front view; no message on an empty tap there; no console errors.
- In headless Chrome at 400 × 800 with touch: the ball and the pyramid hidden, and an empty tap.
- A plane tapped to work in is also selected, so switching Hide on hides it at once, as it does any selection. Unchanged by this intent.
- Not looked at on a real phone.

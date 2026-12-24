# Plan: Hide, Delete and Name Points work on objects of space

Written 2026-12-24 from [spec](spec.md) · Status: drafted, awaiting approval · Branch: `intent-010-space-hide-delete`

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

Nothing built yet.

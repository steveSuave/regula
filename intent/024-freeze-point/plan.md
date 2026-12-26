# Plan: a point can be frozen

Written 2026-12-26 from [spec](spec.md) · Status: waiting for approval · Branch: `intent-024-freeze-point`

One stage, merged to `main` when complete, which deploys it.

## Files that change

| File | Change |
|---|---|
| `lib/domain/construction/object_attributes.dart` (and generated) | `frozen`, omitted from JSON when false |
| `lib/domain/construction/frozen_points.dart`, new | `canFreeze`; the frozen points a drag of an object would write |
| `lib/domain/tools/drag_session.dart`, `space_slide_session.dart` | no session when something holds the target |
| `lib/application/providers/tool_provider.dart` | no lift of a frozen point |
| `lib/presentation/canvas/lift_handle.dart` | no handle for a frozen point |
| `lib/presentation/canvas/geometry_canvas.dart` | requirement 5's choice of target; which points refused |
| `lib/presentation/canvas/geometry_painter.dart` | the padlock |
| `lib/presentation/panels/attributes_inspector.dart`, `object_tree_panel.dart` | the switch; the row's padlock |
| `lib/presentation/shortcuts/shortcut_table.dart`, `lib/main.dart` | `K` |
| `docs/DECISIONS.md`, `README.md`, `intent/README.md` | the rule; the feature; status |

## Order of work

1. **Baseline**: analyze, VM suite, browser suite, run side by side. Counts recorded here.
2. **The attribute and the codec.** Tests: absent when false, every file in `test/fixtures/` re-encodes to the same bytes as before the change, a round trip keeps it, a link and a stored document keep it.
3. **The rule in the domain.** Tests for each acceptance fixture of the intent, and for: a raised point, a slide on a space edge, a point in a plane that moves, a text that refers to a frozen point (it still drags), a glued point through a conic's frame switch, a locus with a frozen driver, a coincidence probe over frozen points. DECISIONS in the same commit.
4. **The canvas**: target choice, refusal, padlock, lift handle. Widget tests at 1280 and 400 px wide, by mouse and touch, in 2D and 3D. These go through the command stack, not only the session.
5. **The panel, the tree and `K`.** Tests: mixed selection, one undo step, midpoints offering nothing, `K` with nothing to freeze doing nothing.
6. **Gate, then a look** in headless Chrome at desktop size with a mouse and phone size with touch. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| A way to move a point that asks nobody | The three session kinds are the only callers outside commands and tracing today. Step 3 has a test that drags every kind in the kitchen-sink document with all points frozen, and nothing moves |
| The drag's target choice changes for documents with nothing frozen | The new branch is entered only when the first hit is frozen |
| The generated JSON writes `frozen: false` | Step 2's byte comparison |

## Progress

Nothing built yet.

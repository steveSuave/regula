# Plan: styling is continuous, and the colour is anyone's choice

Written 2026-12-23 from [spec](spec.md) · Status: done 2026-12-23, all four stages · Branch: `intent-008-continuous-styling`

Four stages. Each ends green on the full gate with a look in the browser at desktop and phone size, and merges to `main`.

- **Stage A**: the session, the sliders, fill opacity.
- **Stage B**: shades, picker, recent colours.
- **Stage C**: the marker handle.
- **Stage D**: copy style.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/tools/attribute_session.dart` | new: preview, end, cancel | A |
| `lib/domain/construction/style_traits.dart` | new: which kinds have which style, and the fill they show | A |
| `lib/application/providers/attribute_session_provider.dart` | new: the one live session | A |
| `lib/application/providers/command_stack_provider.dart` | execute, undo, redo cancel a live session first | A |
| `lib/presentation/panels/style_slider.dart` | new: the slider row | A |
| `lib/presentation/panels/attributes_inspector.dart` | sliders for presets; the colour section; the Copy style button | A, B, D |
| `lib/main.dart` | the drawer's scrim and fade; starting the brush; its hint | A, D |
| `lib/presentation/panels/color_section.dart`, `color_picker.dart` | new | B |
| `lib/application/providers/recent_colors_provider.dart` | new | B |
| `lib/presentation/canvas/marker_handle.dart` | new, after `lift_handle.dart` | C |
| `geometry_canvas.dart`, `geometry_painter.dart` | grab, drag, draw | C |
| `lib/domain/tools/copy_style_tool.dart` | new, after the visibility tool | D |
| `docs/DECISIONS.md` | §"A style gesture previews on the figure" (A); the handle and the invariant (C) | A, C |
| `README.md`, `CLAUDE.md` if the carve-out's wording needs it, `intent/README.md` | | A–D |

## Order of work

**Stage A**

1. **Baseline**: analyze, VM suite with goldens, browser suite. Counts recorded here.
2. **`AttributeSession`.** Tests: one command holding start → end; none for a return to the start; cancel restores; an object deleted meanwhile is skipped; a text's decimals re-render under preview.
3. **The provider and the command stack.** Tests: undo mid-session leaves the figure as undo alone would; the same for execute, redo and `replace`; clearing the selection cancels.
4. **`style_traits.dart`**, moved out of the inspector with no behaviour change. The existing inspector tests pass unedited. Its own commit.
5. **The slider row.** Tests: many frames, one command; mixed; a value off the range is shown and not rewritten; far left is Solid or None; a vertical drag from the slider scrolls and changes nothing; a horizontal one inside the drawer does not close it; an arrow key is one command.
6. **The inspector on sliders; fill for planes and solids.** The tests of the preset rows and the Fill checkbox are rewritten to the new controls, each keeping its claim (which kinds, one command, undo). A section at 35 % moved and undone is 35 %.
7. **The drawer's fade**; DECISIONS; gate, look, merge.

**Stage B**

8. **Shades.** Tests: the six old values are present and unchanged; Auto; the ring.
9. **Picker.** Tests: ARGB → HSV → ARGB is exact over a sweep of colours; the hue survives grey and black; one drag is one command; bad hex is refused; three-digit hex is refused.
10. **Recent colours.** Tests: order, no repeats, the cap, one entry per opening, a restart, a corrupt stored value read as empty. Gate, look, merge.

**Stage C**

11. **`MarkerHandle`.** Tests: position on the rim for a plain, a right and a space angle; the grip stays under the pointer at several tilts; first arm when the second is end-on; none when both are; the vertex wins when nearer; the range.
12. **Canvas and painter.** Tests through the canvas with touch: one drag, one command, undo; pan cancel restores; a tap on the grip keeps the selection; a drag of the marker off the grip still moves the angle's points; no handle under a tool or a multi-selection; label drag still works. One new golden; no other golden moves. DECISIONS; gate, look, merge.

**Stage D**

13. **`CopyStyleTool`.** Tests: each copied attribute over kind pairs; each excluded one stays; tapping the source or an object already in that style emits nothing; plane to polygon fill; the source deleted.
14. **The button, the drawer closing, the hint.** Tests at phone size with touch: select, copy, tap two objects, two undo steps. README; gate, look, merge; the intent closed.

## Risks

| Risk | Answer |
|---|---|
| Flutter's `Slider` reacts to touch-down before a scroll is decided | Step 5 tests it first. If `slideOnly` interaction does not hold, the row gets its own horizontal drag recognizer |
| A panel rebuild mid-slide (every preview bumps the revision) resets the thumb or drops the gesture | The row is keyed by selection, not by value; step 5's many-frame test runs inside the real inspector |
| Fading the drawer also disposes the slider being dragged | Fade by opacity, never by removing widgets |

## Progress

**Baseline** (2026-12-23, at `322f8818`): analyze clean, 4460 VM tests, 20 browser tests.

**Stage A**, 2026-12-23. 4490 VM tests, 20 browser tests; no golden moved.

- Steps 4 to 6 landed together: the traits moved out of the inspector and gained planes and solids in the same change, so "no behaviour change" was held by the inspector tests for the other kinds and not by a commit of its own.
- `Slider` drops a report equal to the last one, so "the first report is the start value" is false, and a fast flick to the end was taken for an arrow key and moved one step. Whether a pointer is down is what tells the two apart.
- The arrow-key increment is the framework's, a twentieth of the track; the row replaces it with one step.

**Stage B**, 2026-12-23.

- The palette makes the panel about 180 px taller, so the lower rows are now built only when scrolled to. An open picker is kept alive when scrolled out of view, and scrolls itself into view when opened.

**Stage C**, 2026-12-23.

- A long press on the grip is ignored too, or resting a finger there before dragging would deselect the angle and take the grip away.
- Two fingers cancel a resize through the canvas's existing path; nothing new was needed.

**Stage D**, 2026-12-23.

- The tool carries the style it was started with, where the spec had it follow its source and deactivate when that was deleted. Simpler, and nothing can pull the style out from under it; the spec's requirement 21 says so now.
- Noticed and left alone: `VisibilityTool` and `DeleteTool` declare no scope, so `PlaneScope` does not hand them objects of space. Reproduced at the tool provider with a sphere (ignored) and a segment to a lifted point (refused); a candidate, not part of this intent.

**Close**: 4535 VM tests and 20 browser tests, from 4460 and 20; one new golden, no other moved. Each stage was looked at in a release build in headless Chrome with touch at 400×800, stage A at desktop size too. That is not a phone in a hand.

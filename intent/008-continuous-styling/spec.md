# Spec: styling is continuous, and the colour is anyone's choice

Written 2026-12-23 from [intent](intent.md) · Status: approved 2026-12-23

## Requirements

### Preview and undo

1. **An attribute session.** A style gesture previews by writing the attributes on the construction directly, the carve-out drags already have, and ends by restoring the originals and executing one `ChangeAttributesCommand`. A gesture that ends where it began emits nothing. A cancelled one restores.
2. **At most one session, and nothing else runs under it.** Executing any command, undo, redo, opening a document, deselecting, or closing the panel while a session is live cancels it first. The figure is never left with a previewed style that no command holds.

### Sliders

3. Each size is one slider showing its number:

| Row | Range | Step | Far left | Applies to |
|---|---|---|---|---|
| Stroke width | 0.5–12 px | 0.1 | | strokes, as today |
| Line style (dash length) | 4–32 px | 0.5 | Solid (stored 0) | dashables, as today |
| Point size | 1–16 px | 0.1 | | points |
| Label size | 6–48 px | 0.5 | | everything |
| Marker size | 8–120 px | 0.5 | | angles |
| Fill | 1–100 % | 1 % | None | fillables as today, plus planes and polyhedra |

4. The steps are finer than the eye reads, and exist so that two objects can be given the same value. A stored value outside the range or between steps is shown as it is, with the thumb at the nearest place, and is not rewritten until the user moves the slider.
5. **Fill has no separate checkbox.** Far left is None. For today's fillables None is null. For planes and polyhedra null means their own default (12 % and 10 %), so the row shows that default and None is stored as 0. The painter already reads `fillAlpha` for both; only the control was missing. Spheres, cones and cylinders are included the same way, with their default read from the painter's constant.
6. **Mixed values** show "Mixed" for the number, with the thumb at the first object's value; moving it sets all.
7. **Touch.** A vertical scroll that starts on a slider scrolls the panel and changes nothing. A horizontal drag on a slider moves it and never closes the drawer. A tap on the track does nothing, for the first reason. Arrow keys move a focused slider one step, one command each.
8. **On a phone the panel is a drawer over the figure.** While a slider or the colour picker is being dragged there, the scrim and the rest of the panel fade out, so the figure can be seen changing; they return on release. A docked panel does not fade.
9. Decimals, equal marks and extent stay as buttons.

### Colour

10. **Auto, then six hues in five shades**: today's six swatches as the middle row, two lighter and two darker of each, 30 in all. Today's six values are unchanged. The one in use is ringed.
11. **Custom** opens a picker inside the panel: a saturation–brightness square, a hue bar, and a hex field (`RRGGBB`, with or without `#`; anything else is refused with a message and changes nothing). Dragging previews; each drag, and each accepted hex, is one command. Colours are opaque.
12. The hue is kept while the colour is grey or black, so dragging through a corner of the square does not reset the hue bar to red.
13. **Recent colours**: the last eight custom colours, newest first, no repeats, kept across restarts in `shared_preferences`. One opening of the picker contributes one entry, the last colour it committed, so trying shades does not flush the list. Hidden while empty.

### The marker handle

14. **Offered** when no tool is active and exactly one object is selected, a visible, defined angle, planar or of space, in 2D and 3D. It is selection chrome in the selection colour.
15. **Where.** On the marker's rim where it meets the second arm: the bisector is where the label sits. For a right angle that is the square's corner on the arm. The grip is drawn at 7 px with a 24 px grab radius, and a pointer nearer the vertex than the grip does not grab it, so a vertex point stays reachable under a small marker.
16. **The drag** changes the radius by the pointer's travel along the arm as the screen shows it, so the grip stays under the finger at any tilt and the size does not jump on contact. Range and step as the slider's. If the second arm is seen at under 0.2 of its length the first is used; if both are, there is no handle.
17. The grip is tried before labels and geometry, as the lift handle is, and a tap on it does not change the selection. Dragging the marker elsewhere does what it does today.

### Copy style

18. **A tool, started from the panel** ("Copy style", shown with one object selected). It takes the selected object as its source, closes the phone's drawer, and each object then tapped gets the style, one command per tap. It stays on until deactivated like any tool (Esc, V), and a hint names it while it is on, with a Done button, since a phone has no Esc.
19. **What is copied**: colour (Auto included), label size, and whichever of stroke width, dash length, point size, marker size and fill both objects have. **What is not**: name, visibility, label and value display, decimals, label position, equal marks and extent. Those say something about one object rather than how it looks.
20. Fill crosses kinds by what is seen: a plane at its default 12 % gives a polygon 12 %.
21. The tool carries the style as it was when "Copy style" was pressed. A source since restyled, deleted or undone changes nothing. (Changed while building; it said the tool deactivates when its source is deleted.)

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| One gesture, one undo step | 1, 2, 11, 16, 18 |
| Existing documents look the same; values open in older builds | No attribute, default or painter constant changes, and the format version does not move. Old builds decode the same doubles |
| Phone first | 7, 8, 15, 18; every flow is tested at phone size with touch |
| Mixed selections | 6; mixed colours ring no swatch, as today |
| Auto stays the default; a picked colour is kept as picked | 10, 11 |
| Defaults unchanged | Nothing in `ObjectAttributes` changes |

## Decisions

- **No new package.** The picker is two gradients and a text field.
- **The invariant on stored numbers is about geometry.** The handle sets a style, as dragging a label does, through a command. DECISIONS says so.
- **The panel and the brush ask the same question** ("does this kind have a stroke, a dash, a fill?"), so the predicates leave the inspector for `lib/domain/construction/style_traits.dart`.

## Areas of concern

- **Contrast.** A custom colour can vanish against the canvas, or be fine in light and vanish in dark. It is kept as picked; Auto is the one that adapts. No warning is planned.
- **A preview frame costs a repaint of the whole figure**, as a drag frame does, without the recompute. Label declutter runs only on demand and is not affected.
- **Label size 48 and marker 120 are larger than anything tested so far.** Label placement and hit tests read the real values, so no change is expected; the look covers it.

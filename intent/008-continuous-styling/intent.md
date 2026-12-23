# Intent: styling is continuous, and the colour is anyone's choice

Author: SLevantis, drafted with Claude · Status: done 2026-12-23, accepted the same day with items 4, 6 and 8 in and 5 and 7 out

## Problem

The attributes inspector offers three to five fixed steps for every size, and six colours plus Auto. The steps were a choice about undo, not about drawing: each tap is one command, where "a live slider would emit one per frame". The document format already stores every one of these sizes as a real number, and the colour as any ARGB value.

| Attribute | Offered today |
|---|---|
| Stroke width | 1, 2, 4, 6 |
| Line style | solid, or a dash period of 4, 8, 16 |
| Point size | 3, 4, 6, 8 |
| Label size | 9, 12, 16, 22 |
| Angle marker size | 12, 20, 28, 36 |
| Fill | on (25 %) or off |
| Colour | Auto and six swatches |

Two more things follow from the same steps. An angle's marker can be resized only from the panel, never on the figure. And the Fill checkbox loses information: a cross-section is created at 35 %, and turning its fill off and on again brings it back at 25 %.

## Proposed outcome

**Asked for**

1. **Sliders for sizes.** Stroke width, dash length, point size, label size and marker size are each set on a continuous slider that shows its number. The figure follows while the slider moves, and one slide is one undo step.
2. **Any colour.** The swatches stay, Auto first. Beside them are lighter and darker shades of each, and a full picker (hue, saturation, brightness, and a hex field).
3. **An angle's marker is resized on the figure.** A selected angle shows a handle on its marker; dragging it changes the radius continuously, and the arc's length with it. One drag is one undo step. It works for a right angle's square and for an angle in space.

**Same kind, accepted with it** (numbered as proposed)

4. **Fill opacity** on a slider, in place of on/off at a fixed 25 %.
6. **Recent colours**, so a colour picked once can be given to the next object.
8. **Copy style** from one object to others.

**Not in this intent**

- 5, line pattern (dotted, dash-dot), and 7, a style for new objects: proposed, and not taken.
- Separate colours for an object's outline, fill and label (one colour serves all three today).
- Equal marks: their size (fixed at 5 px), and marks on angles (segments only today).
- Point shapes (hollow, cross, square).
- The size of a plane's patch, already a candidate left by intent 004.

Number of equal marks, decimals and line extent stay as buttons: they are counts and modes, not sizes.

## Affected users and systems

- Everyone who styles a figure, on a phone as well as a desktop.
- The attributes inspector; the canvas's gestures, painter and hit tests; a tool for copying a style; preferences for recent colours. `ObjectAttributes` and the save format do not change.

## Constraints

- **One gesture, one undo step.** A slider or handle previews while it moves and ends in exactly one command, or none if cancelled.
- **Existing documents look the same**, and a value between the old steps opens in older builds.
- **Phone first.** The handle and the sliders work with a finger, and a slider does not fight the panel's scrolling.
- **Mixed selections** still say that the values differ, and setting one sets all.
- **Auto stays the default colour**, since it is the one that adapts to light and dark themes. A picked colour is kept exactly as picked.
- Defaults for new objects do not change.

## Answered at acceptance (2026-12-23)

- **The marker is resized by a handle that appears on a selected angle.** Dragging the marker itself keeps its meaning: it moves the free points the angle is built on.
- **Of the proposed additions, 4, 6 and 8 are in.**

# Spec: the style sliders' ranges, and counts on sliders

Written 2026-12-25 from [intent](intent.md) · Status: approved with the intent (express)

## Requirements

1. **Stroke width 0.5–8 px**, step 0.1. It does not go down to 0.2: under a device pixel a line gets fainter and not thinner. Measured on a drawn line, ink at the darkest pixel: 0.2 px is 15 % on a 1x screen and 30 % on a 2x one, 0.5 px is 37 % and 75 %.
2. **Line style 4–64 px**, step 0.5, Solid at the far left. The top was 32.
3. **Equal marks: None, 1, 2, 3, 4**, a stop on the track for each.
4. **Decimals 0–10**, a stop for each. Eleven buttons do not fit the 280 px panel. The row still shows the kind's own count (2, and 1 for an angle) until one is chosen.
5. A stored value outside a range is shown as it is and not rewritten until the slider moves (008, requirement 4). So a 12 px stroke stays 12 px.
6. Older builds read 4 marks and 10 decimals correctly: the painter loops over the count and the formatter takes the number. No version bump.

## Changes to spec 008

Its table's stroke and dash rows, and requirement 9: only extent stays as buttons.

## Areas of concern

- **A count now takes a slide where it took a tap.** A tap on a track does nothing, because a scroll of the panel may begin there. Arrow keys step a focused slider.
- **Equal marks run together on thick strokes.** They stand 5 px apart whatever the width, so from about 5 px up they are one block. It was so with three marks. Not changed here, since it would move marks in existing documents.

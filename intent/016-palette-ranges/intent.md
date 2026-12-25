# Intent: the style sliders' ranges, and counts on sliders

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-25 (express)

## Problem

The stroke slider runs to 12 px, so the widths in use share a small part of it. The dash slider stops too early. Equal marks stop at three and decimals at five, and both are rows of buttons among sliders.

## Proposed outcome

1. Stroke width goes up to 8 px. Whether it should start at 0.2 px is a question for the spec.
2. Line style reaches longer dashes.
3. Equal marks is a slider with a stop per value, 0 to 4.
4. Decimals offers more values, on a slider too if that suits it.

## Constraints

- Existing documents look the same and keep their values; the format version does not move.
- One slide is one undo step, as for the other sliders (intent 008).

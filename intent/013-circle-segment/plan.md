# Plan: a circle segment tool

Written 2026-12-25 from [spec](spec.md) · Status: done 2026-12-25 (express) · Branch: `intent-013-circle-segment`

## Order of work

1. The kind, with codec, transforms, length and tests.
2. Painter, hit test, ink, obstacles, label; tool, menu row, shortcut; tests, one of them in the browser gate; README and DECISIONS.
3. Look at it in a real render, full gate, merge to `main`, workflows green.

## Progress and gotchas

**Done 2026-12-25.** VM suite, browser gate (42) and goldens green, analyze clean; no golden moved.

- Steps 1 and 2 are one commit: once the kind exists, a painter that does not know it draws an open arc, so half of it is not a state worth keeping.
- The fill is checked by pixels against the definition (in the disc, on `via`'s side of the chord), at small and large radii and in a turned view. `test/circle_segment_pixels.dart` holds the cases, and the VM suite and the browser gate both run them.
- Looked at as a render of the painter: the logo's figure, a dashed one, and a selected larger piece. The tool is driven through the real menu by a widget test. Nobody has yet used it by hand in a browser or on a phone.
- Gotcha: `test/kitchen_sink.dart` must match the frozen v1 fixture object for object, so a new kind does not go in it.
- Gotcha: the Circles menu is now longer than the 600 px test window. It scrolls; a test that taps a row near its end has to scroll to it first.

# Plan: a picture behind the construction

Written 2026-12-26 from [spec](spec.md) · Status: waiting for approval · Branches: `intent-023-stage-1`, `intent-023-stage-2`

Two stages, each merged to `main` when complete, which deploys it. Stage 1 is steps 1 to 8.

## Files that change

| File | Change |
|---|---|
| `lib/domain/construction/background_picture.dart`, `lib/domain/commands/set_picture_command.dart`, new | the value and its command |
| `lib/domain/construction/construction.dart` | holds the picture, notifies |
| `lib/application/persistence/construction_codec.dart` | `pictures`; encoding without it, for a link |
| `lib/application/persistence/document_keeper.dart` | the second try without the picture |
| `lib/application/pictures/`, new | re-encoding (browser and `dart:io` arms), the decoded image's provider, the adjusting state |
| `lib/application/persistence/file_io.dart` | the image dialog |
| `lib/presentation/canvas/geometry_painter.dart`, `fit_viewport.dart` | drawing; Fit |
| `lib/presentation/canvas/geometry_canvas.dart`, `picture_adjust_bar.dart`, new | gestures and corners; the bar |
| `lib/application/export/png_exporter.dart`, `lib/main.dart` | export; the menu entry; New, links and messages |
| `docs/DECISIONS.md`, `README.md`, `intent/README.md` | the design; the feature; status |

## Order of work

**Stage 1**

1. **Baseline and two measurements.** Analyze, VM suite and browser suite, side by side. Then, on the wasm build: the time to encode and store a document with a 2-million-character picture, and a JPEG with an orientation flag through the browser's decoder. If the encoding is over 8 ms, the picture's text is spliced into the encoded document instead of passing through the JSON encoder.
2. **The value, the command and the construction.** Tests: undo of add, replace and remove; nothing recomputes; dependents and the prover see no object.
3. **The codec, the link and the tab's slot.** Tests: a round trip; every fixture unchanged byte for byte; damaged entries of each sort; a link without the picture; a store that refuses with it and accepts without.
4. **Re-encoding.** Browser tests: a phone photo with each orientation flag comes out upright; no EXIF in the output; a transparent PNG stays transparent; a noisy photo lands under the cap; a text file is refused.
5. **Drawing**, with Fit and export. Browser tests on pixels: a picture's corner stays under a point through pan, zoom, rotation and tilt; order below the grid; fade in both themes; documents with no picture paint the same, goldens included.
6. **Adjusting**: gestures, corners and the bar. Widget tests at 1280 and 400 px wide, by mouse and touch, including that the construction cannot be hit, and that Esc in mid-drag rolls back.
7. **The menu entry and messages** of requirements 1, 4, 6, 14, 15, 16 and 17.
8. **Gate, then a look** in headless Chrome, desktop and phone, with the intent's three fixtures, and in Firefox for the store and the decoder. Merge, check the runs, update the README.

**Stage 2**

9. **Paste and drop**, web only, behind a conditional import. Paste leaves text fields alone. Tests in the browser suite, then a look, merge, and the intent closes.

## Risks

| Risk | Answer |
|---|---|
| Writing the tab's slot becomes slow enough to feel | Measured in step 1, before anything is built on it |
| The picture decodes after the first frame, so a refresh shows the figure without it for a moment | Accepted. The construction does not wait for it |
| Moving the picture marks the prover's facts as out of date, since any change of the construction does | Checked in step 2. If so it is left as it is for colours today, and noted |
| A corner to grab lies off screen when the picture is larger than the view | A pinch works anywhere, and Fit brings the corners back |
| Safari's decoder or canvas limits differ | 2048 px is far below its canvas limit as documented. Safari is not tested here; a person looks at it, as for intent 012 |

## Progress

Nothing built yet.

# Spec: a picture behind the construction

Written 2026-12-26 from [intent](intent.md) · Status: waiting for approval, with the plan

## What was measured (2026-12-26, headless Chrome on this machine)

- A tab's store takes **5.23 million characters**. A picture is stored as base64, 4 characters for 3 bytes.
- Re-encoded sizes, by the longer side:

| Source | 1600 px | 2048 px | 2560 px |
|---|---|---|---|
| Photo, 6016 × 6016, 11.4 MB, as JPEG at 85 % | 139 KB | 237 KB | 374 KB |
| The same as PNG | 3.9 MB | 6.7 MB | 10.2 MB |
| A drawn page of text with a figure, 2880 × 1800, as PNG | 335 KB | 449 KB | 624 KB |

- Turning a document with a picture of 2 million characters into text and storing it took 4 ms in JavaScript. Dart's encoder is not measured yet; the plan's step 1 does that.

The photo is a smooth one. A detailed photo is several times larger, which is why there is a cap as well as a size.

## Requirements

**Adding**

1. **File > Add picture…** opens the platform's file dialog for images. PNG and JPEG always work; anything else the platform can decode does too.
2. **The picture is re-encoded when it is added**, never kept as it came: upright, at most 2048 px on the longer side, and at most 1.5 MB. A PNG stays a PNG if that fits, so line drawings stay sharp and transparency survives; otherwise it is JPEG on white. Re-encoding also drops the hidden data, place and time included.
3. **It appears in the middle of the view, over 80 % of it**, behind everything, and the app goes straight to adjusting it.
4. **A file that is not a readable picture is refused with a message**, and nothing changes.
5. **There is one picture.** Adding another replaces it.

**Adjusting**

6. **File > Adjust picture…** takes the place of Add while there is a picture. A bar at the bottom says what is going on and has the fade slider, Replace, Remove and Done. Esc, choosing a tool, and Done all end it.
7. **While adjusting, a drag moves the picture, a pinch or a corner resizes it** about the opposite corner or the fingers, with its proportions kept. The mouse wheel and the view buttons still change the view. Nothing of the construction can be hit.
8. **Otherwise the picture cannot be hit at all**, by a tap, a drag, a box or a tool.
9. **Every change is one undoable step**: add, replace, remove, and each drag, pinch or slide.
10. **Fade starts at 50 %** and goes from 10 to 100 % in steps of 5. **In the dark theme it is drawn at half of that.** On a white picture at 50 % the default ink has a contrast of 1.9 to 1 there, and at 25 % it has 4.5.

**In the document**

11. **It is drawn under the grid**, in the base plane: it pans, zooms, rotates and, in 3D, tilts with it. Seen edge-on it is not drawn.
12. **Fit takes it in** with the figure, and so does a PNG export of the whole construction. Every export draws it, as faded as on screen.
13. **File > Save writes it into the `.rgl`**, and Open brings it back. An older build opens the construction without it.
14. **A file whose picture is damaged opens without it**, and says so.
15. **Copy link leaves it out and says so**: "Link copied, without the picture."
16. **A refresh brings it back.** If the store still refuses the document, which can only happen with a picture from a file made elsewhere, the construction is stored without the picture and the user is told once.
17. **New, and a link that arrives, ask first** when there is only a picture, as they do for a construction.

**Stage 2, in the browser**: paste from the clipboard and drop a file on the canvas, both through requirements 2 to 5.

## Design

**`BackgroundPicture` is an immutable value of the document, held by `Construction` beside the kernel**: type, base64 text, bytes, pixel size, centre, width in world units, fade. It is not a `GeoObject`: it has no id, no parents and no dependents, so no tool, hit test, prover or recompute can meet it. `SetPictureCommand` replaces it and undo puts the previous one back. This answers the intent's question about undo: commands act on a `Construction`, and the axes and grid are not undoable because they are held elsewhere.

**Previews while adjusting set it directly and end in one command**, as drags do. Its place is no fourth stored number of the invariant, since nothing is computed from it; a text's anchor has the same standing.

**The file** gains one key, after `objects`: `pictures`, a list with one entry, so that a later build can hold several. The version does not move (DECISIONS §"The version field is a requirement, not a build number").

**The painter gets a decoded image** from a provider that decodes when the picture's bytes change, not when it is moved. It is drawn through one affine map from pixels to screen, which covers pan, zoom, rotation and tilt.

**Re-encoding is a conditional import**, like `deflate.dart`. The browser has a JPEG encoder; `dart:ui` has only PNG.

*Rejected: keeping the picture in IndexedDB beside the tab's slot.* It would need an id, cleaning up, and an answer to duplicated tabs, which DECISIONS §"One slot per tab" avoids. Under the cap there is room in the slot.

*Rejected: a `GeoObject` that hit tests skip.* Every list of kinds, from the object tree to the prover, would need to know to leave it out, and an older build would refuse the file.

## Changed from the intent's proposed answers

- "A picture too large for the store is kept in the file and a refresh loses it" no longer arises for a picture added in the app: the cap is under half of the store. Requirement 16 covers the rest.

## Areas of concern

- **The cap costs detail.** 2048 px is about 175 dpi across an A4 page's long side. Small print stays readable; fine print in a photo of a whole page may not.
- **The Android and iOS builds can only write PNG** without another package, so a photo there makes a file of several megabytes, and the 1.5 MB cap would shrink it hard. There the cap does not apply, since there is no tab store. Neither build is run today (see Parked).
- **A view that is turned when the picture is added shows it turned**: the picture is level with the plane's axes, not with the screen. Turning the picture itself is not offered.
- **Undo keeps every replaced picture in memory** until the document is closed.
- **Memory**: a decoded picture of 2048 × 2048 takes 16 MB.

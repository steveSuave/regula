# Intent: a picture behind the construction

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-26, with the proposed answer on each open question

## Problem

A geometry problem often arrives as a picture: a screenshot, a scan, a photo of a page or a blackboard. To work on it in regula the user looks from one window to the other and redraws the figure by eye. The app reads one kind of file, a construction, and draws nothing that is not an object of it.

| Wanted | What happens today |
|---|---|
| The problem's figure under the construction, to draw over it | Not possible |
| The statement of the problem next to the figure | Retype it in a text |
| A photo, a map or a floor plan, to find the geometry in it | Not possible |

## Proposed outcome

1. **A picture from a file is placed behind the construction**, in the middle of the view and at a size that fits it. PNG and JPEG at least, and any picture, not only of geometry.
2. **It belongs to the plane**: it pans, zooms and rotates with the figure, so a point put on a corner in the picture stays on that corner.
3. **It can be moved, resized, faded and removed**, by finger or by mouse. It keeps its proportions.
4. **The rest of the time it is out of the way.** Taps, drags, selection and every tool work as if it were not there.
5. **It is part of the document**: File > Save and File > Open keep it, and a PNG export shows it.

**Not in this intent**

- Recognising the figure in the picture, or snapping to its lines.
- Cropping, straightening a photo taken at an angle, or any other editing.
- Pictures in front of the construction, attached to points, or on a plane of space other than the base plane.
- PDF and SVG files.

## Affected users and systems

- Students and teachers who start from a printed problem, and anyone who draws over an image.
- The painter, below the grid and the objects; the file dialogs; the save format; PNG export; Fit; a menu entry and controls for the placement.
- What intent 012 built: the copy a tab keeps, and Copy link.

## Constraints

- **Phone first.** A picture is picked, placed and faded with taps and fingers.
- **The construction does not depend on the picture.** No object is computed from it, and removing it changes nothing else.
- **Placing, moving, fading and removing are undoable**, one step per gesture.
- **The file is whole.** A picture is stored inside the `.rgl`, not as a path or an address that stops working.
- **A refresh still brings the construction back.** The browser gives a tab about 5 MB, and a store that refuses a write is cleared and not tried again (DECISIONS §"One slot per tab"). One photo from a phone could fill it, and a picture must never be the reason the construction is lost.
- **Keeping the document stays cheap.** The whole document is written 300 ms after every change, and a picture must not make that felt.
- **A link says what it leaves out.** A link holds 8,000 characters, which no useful picture fits.
- **A photo's hidden data does not travel**: where and when it was taken is not in the saved file.
- **A picture that cannot be read is refused with a message**, and a file with a damaged picture still opens its construction.
- **Documents without a picture are written and painted as now**, and the standing project rules hold. What the painter does with a picture is tested in a browser.

## Acceptance fixtures

- A PNG of a triangle with its circumcircle: three points on its corners and a Circle through them cover the picture's circle, and still do after a pan, a zoom, a rotation, a save and an open.
- A phone photo of several megabytes, taken upright: it appears upright, and a refresh brings back the construction and the picture.
- A white picture in the dark theme: the construction over it can be read.

## Open questions, to answer at acceptance

- **One picture or several?** Proposed: one, and adding another replaces it, undoably. The format should leave room for more.
- **How is it moved, if taps pass through it?** Proposed: an "Adjust picture" mode, entered by itself when the picture is added and from the menu later. While it is on, drags and pinches act on the picture; Done ends it.
- **How large a picture is kept?** Proposed: a large one is scaled down when it is added, to a size that fits the tab's store with room to spare. The spec measures which size that is. A picture still too large for the store is kept in the file, and the app says that a refresh will lose it.
- **What does Copy link do?** Proposed: it makes the link without the picture and says so. The alternative is to refuse.
- **What does an older build do with such a file?** Proposed: it opens the construction without the picture, since the geometry is right and nothing is misread. Saving there would drop the picture. The alternative is to have it refuse the file.
- **Where is it in the 3D view?** Proposed: on the base plane, tilting with it, like the grid.
- **Is it an object in the tree?** Proposed: no. It is part of the document beside the construction, so no tool can take it as input. The spec has to say how undo reaches it there: axes and grid, the nearest thing today, are not undoable.
- **Paste and drag-and-drop from the desktop?** A screenshot is usually on the clipboard. Proposed: a second stage, in the browser, after the file picker ships.

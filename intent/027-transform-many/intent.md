# Intent: a whole figure is transformed at once

Author: SLevantis, drafted with Claude · Status: done 2026-12-31, both stages; accepted the same day with the six proposals as written

## Problem

A transform takes one point or one curve. A figure of several parts is transformed part by part, with the mirror, centre or vector tapped again each time. Each row was run against the tool, or read in its code, on 2026-12-28:

| Wanted | What happens today |
|---|---|
| The image of a polygon | Ignored. A `Polygon` is one object over its corners, and the tool does not take it |
| The image of a square, a rhombus or a regular polygon made by its tool | One side at a time. These tools build points and segments, and **no object that is the square** |
| The image of a triangle with its altitudes and its circumcircle | One object at a time, and not all: a parallel, a perpendicular or a tangent is ignored |
| A side turned about its own end | Works, and puts a second point exactly on top of that end |

## Proposed outcome

1. **A polygon is transformed by one tap on it**, like a segment.
2. **A selection is transformed as a whole.** Select the parts, pick the transform, tap the mirror, centre or vector once.
3. **One undo removes the whole image.**
4. **What the parts share, the images share.** A corner of two sides has one image, and the image of a closed figure is closed.
5. **A point the transform keeps in place because it is the centre is its own image.** Nothing is stacked on it.
6. **What has no image is left out, and the app says how many**: measurements, texts, loci.
7. **The image follows every drag** of the source, as a single image does now.

**Not in this intent**

- Transforming objects of space (intent 026). What is built here takes them once 026 does.
- Groups as objects: naming, saving or nesting a set of parts.
- Moving or scaling the selection itself. A transform makes an image.
- Repeating a transform *n* times, for rosettes and friezes.

## Affected users and systems

- Everyone who draws symmetric or similar figures.
- The transform tool and its search for an existing image, the tool notifier, which would hand it the selection, `Polygon`, the Transform menu's texts and the preview halo. No new kind for polygons, so the save format does not change for them.

## Constraints

- **Phone first.** No keyboard: a selection is made by long presses, or by a box.
- **A forgotten selection must not surprise.** What is about to be transformed is marked before the first tap, and there is an obvious way to drop it.
- **With nothing selected, every tap means what it means today**, except on a polygon.
- **An image is exact and stays the image.** An intersection's image is the image of that point, never a new intersection that could pick the other branch.
- **The standing project rules hold**: `lib/domain/` free of Flutter, one undoable command per action, no new domain API without a test.

## Acceptance fixtures

- A polygon of five corners reflected in a line: one tap on it, one on the line; five points and one polygon, one undo.
- A square from the Square tool, selected by a box and turned 45° about a corner: four sides, three new corners, and the fourth is the corner itself.
- The same transform again: nothing is added.
- A triangle, its circumcircle and its incentre, dilated by −2 together: the image's circle goes through the image's corners, through a drag.

## Open questions, to answer at acceptance

- **By selection or by object?** Proposed: both, by one rule. If something is selected when the transform is picked, that is what is transformed, and the first tap is already the mirror, centre or vector. If nothing is, the first tap picks the object, as today. By object alone cannot work, since a square is no object. By selection alone would take away the quick way for one segment. Hide already acts on the selection in this way.
- **Does a selected side bring its ends?** Proposed: yes. The image needs them, and they are made visible today. A selected point does not bring the sides that use it.
- **What about parallels, perpendiculars, tangents and circles of a fixed radius?** Either each is built again over the images of what it rests on, or there is one new kind, "the image of this curve". The first keeps the figure readable and needs a rule per kind, and may need objects nobody selected; the second takes everything and changes the save format. Proposed: the first where the parents' images are already being made, and otherwise left out and counted.
- **Does the image take the source's style?** Today it takes the default, but for a circle segment's fill. Proposed: the fill always, since a polygon without one looks like something else, and the rest as today.
- **Does the selection stay after the transform?** Proposed: the image becomes the selection, so it can be coloured, hidden or transformed again.
- **Before or after intent 026?** Proposed: before. It is smaller, useful in 2D by itself, and a solid is a composite too: its corners and edges are objects of their own, which its image should bring along.

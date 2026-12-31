# Spec: a whole figure is transformed at once

Written 2026-12-31 from [intent](intent.md), accepted the same day with its six proposals as written · Status: approved 2026-12-31 with the plan, including requirement 7's mirror and requirement 11's stepping aside

## The rule

**The image of a figure is built from the images of its points.** Every point of the figure gets one transform point (`ReflectedPoint`, `RotatedPoint` and the others, as today), or is its own image when the transform holds it in place by construction. Every curve is then built again, as the same kind, over the images of what it rests on. A curve that cannot be built that way is left out and counted. No new object kind, so the save format does not change.

## Requirements

1. **A tap on a polygon picks it**, as a tap on a segment does. Its image is one `Polygon` over the images of its corners, with the source's fill.
2. **With a selection, the transform acts on it.** If the selection holds anything that has an image when the transform is picked, the tool starts with that as its figure, and the first tap is already the mirror, the centre or the vector's tail. With nothing selected, or nothing in it that has an image, every tap means what it means today.
3. **The figure about to be transformed is said before the first tap**: a chip at the top left of the canvas, "Reflecting 7 objects", with a ✕. The ✕ or `Esc` drops the figure and clears the selection; the tool stays, taking one object by a tap as today.
4. **A selected curve brings the points it rests on.** A selected point brings nothing.
5. **One command, one undo**, for the whole image.
6. **Shared points have one image.** Each point is imaged once per gesture, and an image that already exists in the construction is used and not made again (`equivalentExisting`, as today).
7. **A point the transform holds in place is its own image.** That is the centre of a rotation, a point reflection or a dilation; and, for a reflection in a line, a point on the mirror by construction (`structurallyIncident`). This holds for one tapped object too: a side turned about its own end no longer puts a second point on that end.
8. **Curves that are built again**, beside the fifteen kinds of today:

   | Kind | Built again when | Note |
   |---|---|---|
   | `Polygon` | always | corners in the same order |
   | `PerpendicularBisectorLine`, `AngleBisectorLine` | always | they rest on points only |
   | `ParallelLine`, `PerpendicularLine` | the line it refers to is in the figure | through the image of its point |
   | `TangentLine` | its circle is in the figure | a reflection in a line changes which side is "left", so the branch is swapped there |
   | `FixedRadiusCircle` | always | radius times the ratio's size under a dilation |
   | `StatedRadiusCircle` | always | the same under an isometry; under a dilation a `FixedRadiusCircle`, since a decimal ratio cannot state an exact length |
   | `Sector` | not under a reflection in a line | as today |

9. **What has no image is left out, and the chip says how many**: "Reflecting 7 objects · 2 have no image". These are measurements, texts, loci, every curve kind not in requirement 8, a parallel, perpendicular or tangent whose line or circle is not in the figure, and anything that is not on the sheet of the active plane (objects of space wait for intent 026).
10. **The same transform of the same figure again adds nothing**, and the tap is refused with "That is already in the figure".
11. **After a figure is transformed, its image is the selection and the tool steps aside.** Picking a transform again acts on the image. After one tapped object the tool stays and the selection is untouched, as today.
12. **The image takes the source's fill** and the default for everything else.
13. **The image follows every drag**, because every part of it is an ordinary derived object.
14. **The Transform menu's texts say "object or selection".**

Unchanged: transforming a point by a tap, reflect's point and line in either order, the dialogs, shortcuts, auto-naming, the save format and every fixture.

## Design

**`TransformImages`, a domain function, does the building**; the tool keeps collecting taps. Given the transform, its mirror or parameter points, the figure and the construction's objects, it returns the objects to add in dependency order, the image of each source, and nothing else. The tool's two commit paths for a curve and for a figure become one call: a tapped curve is a figure of one. Requirement 7 lives here, so it holds on both paths.

**The figure is taken in the construction's order**, so a parallel comes after the line it refers to and finds that line's image already made.

**The tool is handed the selection by the notifier.** A capability, `TakesSelection`, beside `HandsOverSelection` in `tool.dart`: `ToolNotifier.activate` offers the selected objects that sit on the active plane's sheet, and the tool keeps those that have an image and counts the rest. Ten call sites pick a transform (menu and shortcuts); none of them changes. The tool snapshots the figure: the selection cannot change under a tool from the canvas, and a source deleted meanwhile is dropped at commit.

**`HandsOverSelection.takeSelection` returns a set**, and the notifier selects it. The solid tool hands over a set of one.

**The chip reads the tool**, not the selection: `figureSize` and `leftOut` on the tool. It sits where the active plane's chip puts its messages.

**`hasPartialInput` is true while the tool holds a figure**, so `Esc` and undo's two-stage cancel drop the figure first and leave the tool second (Phase 59's rule).

*Rejected: one new kind, "the image of this curve".* It takes every curve at once, and it changes the save format and gives objects whose parents cannot be read off the figure. Decided at acceptance.

*Rejected: the tool stays active after a figure, holding the image.* A second tap on the same mirror would then stack points on the originals, and the selection's halo would look like a figure still pending.

*Rejected: reading the selection in the menu and shortcut handlers*, as Hide does. Ten places, and the dialogs of rotate and dilate would read it before the user has finished with it.

## Intent constraints

| Constraint | How it is met |
|---|---|
| Phone first | Selection by long press or box, as today; the transform from the menu; the chip's ✕ needs no keyboard |
| A forgotten selection must not surprise | The chip names the count before the first tap; ✕ and `Esc` drop it; the tool steps aside after the commit |
| Nothing selected: every tap as today, except on a polygon | Requirement 2. One more exception, from the intent's own table: requirement 7 on a tapped curve |
| An image is exact and stays the image | Points are never built again, only imaged: an intersection's image is a transform point over it |
| Project rules | `TransformImages` is domain code with tests; one `MacroCommand`; no Flutter import in `lib/domain/` |

## Acceptance fixtures

The intent's four, as tests through the notifier and the command stack, each with a drag of a source point and one undo:

1. A five-corner polygon reflected by two taps: five points and one polygon.
2. A square from the Square tool, its sides and corners selected, turned 45° about a corner: three points and four segments, and the fourth corner is the centre.
3. The same again: nothing added.
4. A triangle, its circumcircle and its incentre dilated by −2: the image circle passes through the image corners at every sampled frame of a drag.

## Open questions carried

- **Requirement 7 goes one step past the intent**, which names the centre only: a point on the mirror by construction is also its own image. Without it, a triangle reflected in its own side stacks two points. Say so if it should stay with the centre.
- **Requirement 11's stepping aside** is this spec's reading of "the image becomes the selection". The other reading keeps the tool active.

## Areas of concern

- **The tangent's branch under a reflection** is the one rule that is not a plain rebuild. It is proved by a property test that compares the rebuilt tangent with the reflection of the source's line, through a drag that moves the point round the circle.
- **In a non-Euclidean document a dilation is not a similarity.** That is true of today's tool as well, and is not changed here.
- **A figure with a hidden source** gives a visible image, as today's tool does for hidden defining points.
- **The chip and the active plane's chip** share a corner in the 3D view at phone width.

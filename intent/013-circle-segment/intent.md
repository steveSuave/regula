# Intent: a circle segment tool

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-25 (express)

## Problem

The app's icon is the tangent-chord theorem, and its yellow piece is a circle segment: the region between a chord and its arc. The app cannot draw one. The nearest kinds each miss it:

- **Arc** has the right curve but no chord, and cannot be filled. Area on an arc already gives the area of its circle segment, a region the figure does not show.
- **Sector** can be filled, but it is closed by two radii, not a chord.

## Proposed outcome

1. **A "Circle segment" tool in the Circles menu**, beside Arc and Sector, with a shortcut of its own.
2. **Three taps, as for Arc: one end of the chord, a point the arc passes through, the other end.** The middle point picks the side, so the small and the large piece are both one gesture. It works on an empty canvas, and tapping three times on a circle that is already there cuts the segment from that circle.
3. **One object, a region**: drawn as its arc and its chord, selected by a tap on either, with fill, colour, width and dash like a sector's.
4. **It is lightly filled when created**, as a polygon is. On a circle that is already drawn, an unfilled one would look like a chord and nothing more.
5. **Area gives the region's area. Length gives its perimeter**, arc plus chord, as it gives a sector's perimeter with both radii.
6. **It does what an arc does elsewhere**: intersections, points glued to its arc, transforms, a sheet in space, save and load, Copy link.

**Not in this intent**

- A fill for arcs, or any change to Arc and Sector.
- The rest of the icon as a ready-made figure.
- Gluing a point to the chord or intersecting with it. The chord is an edge of the region, as a sector's radii are; a Segment on the same two points gives a line to work with.

## Affected users and systems

- Everyone who draws circles, in the plane and in a plane of space.
- A new object kind, so every place that names `Arc` or `Sector`: codec, painter, hit test, hidden ink, labels, measurements, incidence, transforms, prover facts, the toolbar and the shortcut table.

## Constraints

- **Existing documents open and draw as they do now.** An older build refuses a file holding the new kind, as it does for any kind it does not know, and does not misread it.
- **Euclidean only**, as Arc and Sector are.
- **The figure never lies**: when the three points fall on a line there is no segment, and it comes back when they leave it.
- **Named so it is not mistaken for Segment**, the piece of a line, in the menu, the object tree and the code.

## Answered at acceptance (2026-12-25)

- **The gesture is three taps**, not a circle and two points on it.
- **It is filled when created, at a polygon's 25%.** The draft said polygons start unfilled; they start filled, and only sectors do not.
- **The straight edges of regions stay as they are**: no intersecting with or gluing to a chord, a sector's radii or a polygon's sides. An intent for that was proposed and dropped for now.

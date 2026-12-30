# Intent: a section is something to build on

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-30, with the three proposed answers; done 2026-12-30; [spec](spec.md), [plan](plan.md)

## Problem

A section is a region: it is drawn, filled, and has an area. The next line of the problem is usually about its *sides*, and there the app stops.

| Wanted | What happens today |
|---|---|
| A straight side of a cone's or a cylinder's section as a line: a point on it, its length, its angle with something | Not possible. A tap there places a free point in the plane (intent 015 left this out) |
| A corner of a section | Build it by hand: the plane with each edge of the solid it crosses, one Intersection at a time, for edges that are objects |
| The perimeter of a section | A polygon's by a text, `perimeter(...)`. A cone's or a cylinder's not at all |
| The section of a solid that is not convex, cut in two pieces | Nothing is drawn. A prism over a U, cut across both arms, gives an undefined section |

## Proposed outcome

1. **The corners of a section can be tapped as points**, and its straight sides as segments, for flat solids and round ones. From there every tool works on them.
2. **The perimeter of any section**, as a measurement of its own.
3. **A section in several pieces is drawn whole**, each piece filled, and its area is the sum.

**Not in this intent**

- Cutting a solid in two and measuring a part (intent 021).
- The whole conic that a round section's curved edge belongs to. Points already go on the edge.
- Straight sides of other regions: a sector's radii, a circle segment's chord.

## Affected users and systems

- Anyone working a cross-section problem.
- `SectionPolygon` and `RoundSection`, new kinds for a corner and a side, the hit test, point resolution, Distance and texts, the painter for several loops, the object tree and the save format's list of types.

## Constraints

- **Phone first.** A corner is a finger's target, and does not steal the tap from a point already there.
- **The figure never lies.** A corner that is gone leaves what was built on it undefined. It does not jump to another corner.
- **An area or a perimeter is of every piece, or is not given.** That is why a section in two pieces is undefined today.
- **Existing sections look, measure and save as now.** An older build refuses a file with the new kinds.
- **2D costs nothing**, and the standing project rules hold.

## Acceptance fixtures

- A cube of side a cut through the midpoints of six edges: a regular hexagon, each side a√2⁄2, perimeter 3a√2.
- A cone cut through its axis: a triangle whose sides can each be measured; the two equal ones are the slant height.
- The U-shaped prism cut across both arms: two rectangles, one section, one area. Dragging the plane down past the arms joins them into one.

## Open questions, to answer at acceptance

- **Which corner is which, while the count changes?** A section goes from three sides to six under one drag. Proposed: a corner is named by the edge of the solid it lies on, and a side by the face, never by its place in the list. The spec has to show that this survives a plane passing through a corner of the solid.
- **Do sections get their corners as objects at once, or on a tap?** Proposed: on a tap, so existing documents and the object tree stay as they are.
- **A perimeter with an ellipse in it has no closed form.** Proposed: computed to the last digits shown.

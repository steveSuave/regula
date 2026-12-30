# Intent: the measurements a solid geometry problem still asks for

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-30, with the four proposals below as drafted; done 2026-12-30; [spec](spec.md), [plan](plan.md)

## Problem

Intent 004 promised that someone can "read off the angles, distances, areas and volumes the problem asks for". Three groups are missing. Each row was tried at the tool, or read in its code, on 2026-12-25:

| Wanted | What happens today |
|---|---|
| Surface area of a sphere, a cone or a cylinder | Area ignores the tap, with no message. The base circle's area is all there is |
| Surface area of a pyramid, a prism or a cube | Area reads one face per tap. The total is a text that adds the readings by hand |
| Distance from a point to a line | Distance puts a new point on the line where it was tapped and measures to *that*. The number is right for the point and is not the distance to the line |
| Distance between two parallel planes | Distance takes the first tap as a new point in the active plane, and measures from it. For planes that are parallel the number is right; for others it is one point's distance, and nothing says so |
| Distance between a line and a plane parallel to it | Distance between lines takes the line and ignores the plane |
| Any reading of space in a text: `dist(B, O)` with O lifted, a segment to O by its name | Blank. The text functions read a point's place in its plane, which a lifted point does not have. There is no `volume` or `surface` function |

## Proposed outcome

1. **The surface area of any solid**, total and lateral, for the five kinds there are. The lateral area leaves out the base, and for a prism and a cylinder both ends.
2. **The distance from a point to a line**, in a plane or in space, with the perpendicular drawn as the other distances of space draw theirs.
3. **The distance between two parallel planes, and between a line and a plane parallel to it.**
4. **Texts read space**: `dist`, `angle` and a segment's name work for points anywhere, and there is a function for volume and one for surface area.
5. **Readings follow every drag**, and are undefined where the thing measured is not there.

**Not in this intent**

- The perimeter of a section (intent 020).
- The area of part of a curved surface, such as a cap.
- Measuring in hyperbolic or elliptic geometry. Space is Euclidean.
- Changing what a tap on a line means to Distance in existing habits, unless the first question below says so.

## Affected users and systems

- Anyone solving a problem about a solid; and in 2D, anyone who wants a point's distance to a line.
- The Area, Distance and Distance-between-lines tools, new measurement kinds, the text functions, labels, the object tree, the cheat sheet and the save format's list of types.

## Constraints

- **Phone first.** Taps only.
- **The figure never lies.** Planes that are not parallel have no distance between them but 0. Whether two are parallel is decided as the kernel decides it today, with no tolerance the reader does not see.
- **Oblique solids read as truly as right ones**, or say that they do not.
- **2D costs nothing**, and texts in existing documents read what they read now.
- **Existing files open unchanged.** An older build refuses a file with the new kinds and does not misread it.
- **Standing project rules hold**: `lib/domain/` free of Flutter, one undoable command per action, no new domain API without a test.

## Acceptance fixtures

- Intent 004's pyramid, square base of side 2 and equilateral faces: lateral 4√3, total 4 + 4√3.
- A right cone of radius 3 and height 4: lateral 15π, total 24π.
- A sphere of radius r: 4πr². A right cylinder: lateral 2πrh, total 2πr(r + h).
- A cube of side a: a corner to a space diagonal not through it, a√6⁄3; opposite faces, a; an edge to the face opposite and parallel to it, a.
- Each stays right while a base vertex or a height is dragged.

## Open questions, answered at acceptance (2026-12-30): each proposal stands

- **How is the distance to a line asked for?** A tap on a line with Distance already means "a point on this line", in every document there is. Proposed: the Distance-between-lines tool becomes "distance between lines and planes" and takes a point too, so nothing learned changes.
- **How is total or lateral chosen?** Proposed: a tap on a solid with Area reads one face, as now, and a separate Surface area tool gives the total, with a switch to lateral in the inspector. For a sphere the two are one.
- **Oblique cones and cylinders.** Their side has no closed form in elementary functions, only an integral. Proposed: computed to the last digits shown, not refused.
- **Is outcome 4 in?** It is the one part that also changes texts, and could be an intent of its own. *Answered: in, as the last stage.*

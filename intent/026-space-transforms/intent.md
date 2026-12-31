# Intent: objects of space can be moved, mirrored and turned

Author: SLevantis, drafted with Claude · Status: done 2026-12-31, all five stages; accepted the same day with the five proposals below as written, and with a selection of objects of space as a figure (see the [spec](spec.md))

## Problem

Reflect, rotate, translate and dilate are one planar tool. It works inside the active plane, a tilted plane or a solid's face included, and reaches nothing outside it. Each row was run against the tool, or read in its code, on 2026-12-28:

| Wanted | What happens today |
|---|---|
| The image of a point lifted off the active plane, or of an edge to one | Refused: not in this plane |
| The image of a sphere, a solid or a plane | The tool looks through it, and starts a **new free point** on the active plane behind it. It looks as if the solid was taken |
| A mirror image in a plane | Not possible. The only mirrors are a line and a point |
| A turn about a line of space | Not possible. A turn is about a point of the active plane |

Of the five kinds of image point, `TranslatedPoint` has a value in space, because prisms needed it. The other four are undefined for a lifted point.

## Proposed outcome

1. **Translate, reflect in a point and dilate work in space**, on a point, a line or segment, a plane, a sphere and a solid.
2. **Reflect in a plane**: the object, then the plane. A solid's face will do as the plane.
3. **Rotate about a line of space**, by a stated angle.
4. **The image is the same kind of object as the source.** An image of a pyramid is a pyramid: it has a volume, its faces can be worked in, a plane cuts it.
5. **A tap on something the tool cannot take says so**, and never starts a point behind it.
6. **The image follows every drag** of the source, the mirror, the axis, the centre and the vector.

**Not in this intent**

- Several objects in one go: intent 027, done since. Its selection takes objects of space with this intent (added at acceptance).
- Reflecting in a line of space as a tool of its own: it is a half turn about that line.
- Inversion in a sphere, and screw motions.
- Moving an object itself. As in 2D, a transform makes an image and leaves the source.

## Affected users and systems

- Teachers and students of solid geometry: symmetry planes, a tetrahedron and its mirror image, a solid of revolution's axis, similar solids and the ratio of their volumes.
- The transform tool and the active plane's scope, the image points, two new kinds of image point (mirrored in a plane, turned about a line), `liesIn`, the space kernel, the Transform and Space menus, the object tree and the save format's list of types.

## Constraints

- **Phone first.** Taps only; an angle or a ratio is typed as now.
- **2D does not change.** The same taps in a planar document build the same objects, and save the same bytes.
- **The figure never lies.** A base of four or more corners must lie in a plane *by construction*, or its solid is undefined. The image of such a base is flat for the same reason the base is, and the app has to know it.
- **Existing files open unchanged**, and an older build refuses a file with the new kinds.
- **The standing project rules hold**: `lib/domain/` free of Flutter, one undoable command per action, no new domain API without a test.

## Acceptance fixtures

- A cube mirrored in one of its faces: a cube of the same volume, sharing that face.
- A square pyramid mirrored in its base: with the source, an octahedron's eight faces.
- A regular tetrahedron turned 120° about an altitude: each corner lands on a corner.
- A solid dilated by k: volume times |k|³, also for a negative k.
- Mirrored twice in one plane, or turned by an angle and back: every corner where it began, to rounding.
- Each holds while a base corner is dragged, and while the mirror or the axis is.

## Open questions, to answer at acceptance

- **One set of tools, or a second set in the Space menu?** Proposed: the same five entries, which take objects of space while the 3D view is on, and two new entries in the Space menu for the plane and the axis.
- **Which way is a positive turn about a line?** A line has no direction a user can see. Proposed: anticlockwise as seen by the viewer when the turn is made, then fixed in the construction, so turning the camera never changes it.
- **Do cones and cylinders come at once?** They stand on a circle in a plane, not on points alone, so the image needs that plane's image too. Proposed: a second stage.
- **Is the misleading tap fixed first?** Proposed: yes, outcome 5 is a small step that ships by itself.
- **Stages.** Proposed: 5; then 1 and 4 for points, lines, planes, spheres and flat solids; then 2; then 3; then the round solids.

# Intent: more ways to a sphere, and more that meets one

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-31, with the proposed entries and stages; the first open question is answered in the [spec](spec.md)

## Problem

The Sphere tool takes a centre and a point on it, and nothing else. Textbook problems rarely give that: they give a sphere *around* a pyramid, *inside* a cube, of radius 5, or through four points.

| Wanted | What happens today |
|---|---|
| A sphere through four points, or around a solid | Build the centre from perpendicular planes by hand, then the sphere |
| A sphere inside a solid | Build the centre from planes that halve dihedral angles. There is no tool for such a plane |
| A sphere on a diameter | The midpoint first, then the sphere |
| A sphere of a stated radius | Not possible. A circle of stated radius is |
| The plane touching a sphere at a point | The radius as a segment, then the plane perpendicular to it. Two steps nobody would guess |
| Two spheres, with Intersection | Ignored, with no message |
| A circle and a sphere, or a circle and a plane, with Intersection | Ignored, with no message |

## Proposed outcome

1. **A sphere by four points, by its diameter, and by a centre and a stated radius.**
2. **The sphere around a solid and the sphere inside it**, by one tap on the solid. A solid that has none, such as a box that is not a cube for the inner one, has none, and the app says so.
3. **The tangent plane at a point of a sphere**, by two taps.
4. **Two spheres meet in a circle**, a circle like any other: points go on it, planar tools take it, and it has a plane that can be worked in.
5. **A circle meets a sphere, or a plane, in two points.**
6. **All of it follows every drag.** What stops existing disappears, and comes back as the same object.

**Not in this intent**

- A point that slides on a sphere's surface (intent 022).
- Spheres around or inside a cone or a cylinder; the sphere touching the edges of a polyhedron.
- Tangent planes through a line or a point outside the sphere; planes touching several spheres.
- A sphere meeting a cone or a cylinder: the curve is no conic, and intent 004 rules out quadric ∩ quadric.

## Affected users and systems

- Teachers and students of solid geometry: "the sphere around it" is among the most common problems there are.
- The Sphere, Plane and Intersection tools, new object kinds in `lib/domain/construction/objects/`, the space kernel, hidden ink, the Space menu, labels, the object tree and the save format's list of types.

## Constraints

- **Phone first.** Taps only; a stated radius is typed as the circle's is.
- **The figure never lies.** Five or more corners are on one sphere only if they are, and an inner sphere touches every face or is not drawn. Four points nearly in a plane give a very large sphere, not none.
- **The meet of two spheres is total**, as a plane's cut of a sphere is: spheres that move apart lose the circle and find the same one again.
- **The two points of a circle's meet keep their names through a drag**, by the rules that hold in the circle's plane.
- **2D costs nothing. Existing files open unchanged**, and an older build refuses a file with the new kinds.
- **Standing project rules hold**: `lib/domain/` free of Flutter, one undoable command per action, no new domain API without a test, rasterizer-dependent behaviour tested in a browser.

## Acceptance fixtures

- A cube of side a: outer radius a√3⁄2, inner a⁄2.
- A regular tetrahedron of edge a: outer a√6⁄4, inner a√6⁄12, with one centre.
- Two spheres of radius r with centres r apart: a circle of radius r√3⁄2, in the plane halfway.
- Any tetrahedron has both spheres, and keeps them while a corner is dragged.

## Open questions, to answer at acceptance

- **When does a polyhedron with more than four corners have an outer sphere?** A cube built by the app has one exactly on paper and only to rounding in the machine. Either it is decided by construction, or by a tolerance that a figure can fall just outside of. This is the hard question here, and the spec starts with it.
- **One Sphere tool that reads the taps, or several?** Proposed: several entries in the Space menu, as circles have.
- **Stages.** Proposed: 1, 3 and 4 first; then 5; then 2, which waits for the first question.

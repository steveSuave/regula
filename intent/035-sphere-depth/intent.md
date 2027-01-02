# Intent: a sphere looks like a sphere

Author: SLevantis, drafted with Claude · Status: done 2027-01-02; accepted 2027-01-02, the six open questions answered as proposed

## Problem

**A sphere alone reads as a disc.** A sphere is drawn as its outline and a flat tint (`_roundRegionPath` and `_roundOutlinePath` in `geometry_painter.dart`). The outline of a sphere is a circle from every direction, and a flat tint says nothing about which part is near. So a sphere with nothing on it is the picture of a circle in the plane of the screen, and turning the camera changes nothing in it. The user asked for this on 2027-01-02 while looking at intent 034.

A cone and a cylinder do not have the problem: their end circles are objects, drawn as ellipses, dashed round the back. A sphere gets the same help only after the user has drawn a circle on it. Textbooks draw a sphere with an equator for this reason.

Intent 034 made what is inside a sphere readable. The sphere itself still is not.

## Proposed outcome

1. **A sphere is drawn with an equator**: the great circle in the plane through its centre parallel to the base plane. The near half is a whole line, the far half is dashed, by the answer every other circle on a sphere gets from the hiders (DECISIONS §"Hidden ink is asked of the occluder").
2. **The equator is part of the sphere's picture, not an object.** It is thinner than the outline and in the sphere's colour. It is hidden with its sphere and fades with it. It has no name, is not tapped, is not glued to, and is met by nothing. A user who wants a circle to build on draws one, as today.
3. **The equator turns with the camera.** Seen from the side it is a flat ellipse, seen from above it opens, and looking straight down it is the outline and adds nothing. That is right: from above a sphere is a circle.
4. **A part of a sphere keeps what it has of the equator.** A cap that the equator does not reach shows none; its cut circle already gives it depth.

**Not in this intent**

- A tint that is not flat (a shaded sphere). It is the other way to give depth, and is put as an open question below.
- Meridians, or a grid of parallels.
- A sphere's equator as an object: a small or great circle to intersect, glue to or measure. Intent 031's leftovers carry the small circle.
- A switch per sphere, unless the open question below is answered that way.
- The other leftovers of intent 034 (a solid's corner on the far half of its sphere, the flat ends seen from inside, names behind a solid).

## Affected users and systems

- Anyone who draws a sphere: it is the first thing seen after the Sphere tool.
- The painter's round-solid pass in `geometry_painter.dart`, `round_outline.dart`, and the hidden-curve path a circle on a sphere already takes (`curveInkOf`, `SphereHider`).
- Every golden with a sphere in a tilted view moves. Which ones is for the spec to list.

## Constraints

- **The figure never lies.** The equator is the true great circle under the true camera, and its dashed half is the hiders' answer, not a drawing habit. A cube in front of the sphere dashes the equator where it covers it.
- **No file changes.** This is drawing. No kind, no attribute, no version, unless the switch is wanted.
- **Presentation only.** Nothing in `lib/domain/` changes.
- **The planar view is untouched.** With the camera flat there are no spheres to draw differently.
- **The browser gate.** Dashing is computed, so VM tests carry it; goldens are regenerated on macOS.

## Open questions, to answer at acceptance

- **An equator, a shaded tint, or both?** Proposed: the equator alone. It is what a textbook draws, it is exact, and it costs no rasterizer step. A radial tint would rest on the renderer (a gradient, and how it blends with what is behind), would need the browser gate, and sets a light direction the rest of the figure does not have.
- **Which great circle?** Proposed: parallel to the base plane, for every sphere, so that several spheres agree and the equator says where "level" is. The alternative is the plane the sphere was made in (a sphere on a diameter in a tilted plane), which is a rule by kind.
- **Does a sphere that already carries a great circle as an object still get its equator?** Proposed: yes. One rule, and two great circles read better than one. If the drawn circle is the equator itself, the object's stroke lies over it.
- **Can it be turned off?** Proposed: no, not in this intent. A sphere full of construction might want it off; that would be an attribute in the file, and is better asked for once it is missed.
- **How strong?** Proposed: the outline's colour at about half its width, the far half at the hidden ink's dash and opacity. To be settled by looking, in both themes.
- **One stage or two?** Proposed: one. It is one drawing, looked at once in the browser.

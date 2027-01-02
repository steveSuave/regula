# Intent: arcs of great circles, and triangles on a sphere

Author: SLevantis, drafted with Claude · Status: done, merged 2027-01-02 in two stages; accepted 2027-01-02, with the five questions answered as proposed

## Problem

Two points of a sphere can be joined by a segment, which goes through the ball. The path on the surface between them, the arc of the great circle, cannot be drawn. It takes a plane through the centre and both points, a section by it, and then there is a whole circle and no arc.

So a spherical triangle, the figure the subject is named for, has no direct form, and nothing reads its sides, its angles or its area.

## Proposed outcome

1. **Two taps on points of a sphere draw the arc of the great circle between them**, the shorter one.
2. **The arc is a curve like any other**: a point glues to it and slides along it, it is met by lines and planes, it is dashed behind the sphere.
3. **Its length is read** by the Distance tool, as an angle at the centre times the radius.
4. **Three points of a sphere make a spherical triangle**: three arcs and the region between them, with a fill.
5. **The triangle's angles and its area are read**: an angle between two arcs at a corner, and the area from the angle excess.

**Not in this intent**

- Small circles as objects of the sphere: a plane's section is one already.
- Polygons on a sphere with more than three corners.
- Spherical trigonometry as a prover's subject.
- Geodesics on cones and cylinders.

## Affected users and systems

- Anyone working with spheres; teachers of spherical geometry and of astronomy or navigation.
- New kinds for the arc and the triangle, the painter and the hidden-ink rule for a curve that lies on its own occluder, the hit test, measurement, texts, the codec, the Space menu.

## Constraints

- **Phone first.** Taps only.
- **The figure never lies.** Two points that are nearly opposite have a real arc, far round; only exactly opposite points have none.
- **A drag has no jump**: as an end is dragged through the point opposite the other, the arc must not flip sides without the figure saying so.
- **The ends are points of the sphere by construction** (`onSphere`), or the arc is refused with that reason.
- **2D costs nothing, and existing files open unchanged.**

## Open questions, to answer at acceptance

- **Which arc, when the ends pass opposite each other?** The shorter one changes sides there. Proposed: the arc stays on the side it was on until released, as a traced intersection keeps its branch, and a third tap or a style can ask for the longer one.
- **Is the arc its own kind or a plane, a section and an arc of it made hidden in one command?** The second reuses everything; the first is one object in the tree. Proposed: the spec tries the second first.
- **How is the triangle's inside drawn?** A region of a sphere has no flat fill. Proposed: a tint over the part of the sphere's picture it covers, front and back told apart as hidden ink is.
- **Are angles in degrees and the area in square units, or the area as excess?** Proposed: square units, with the excess available in a text.
- **Stages.** Proposed: the arc and its length; then the triangle, its angles and area.

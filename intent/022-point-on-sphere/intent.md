# Intent: a point that slides on a sphere

Author: SLevantis, drafted with Claude · Status: done 2027-01-01; accepted 2027-01-01, its three questions answered as proposed: one complex number in homogeneous form; the finger moves the point on the side it is on; worth doing now

## Problem

A point can be put on a line, a circle, a conic, an edge or the curved side of a section, and dragged along it. On a sphere it cannot. With the Point tool, a tap on a sphere looks through it to the active plane.

Today a point reaches a sphere in two ways, and neither is "any point P of the sphere":

- as a line's meet with it, which is moved by moving something else;
- on a section circle, so on one circle only.

So "let P be a point of the sphere", the start of most problems about spheres, tangent planes and spherical triangles, has no direct form.

**Why it was left out.** CLAUDE.md names three stored numbers that a gesture sets directly: a free point's coordinates, a glued point's parameter, and a height. A glued point's parameter is one real number, because every host so far is a curve. A surface needs two.

## Proposed outcome

1. **A tap on a sphere with the Point tool puts a point on it**, where the finger is, on the side that faces the viewer.
2. **It is dragged over the surface**, and stays on the sphere through every change of the sphere: moved, or grown.
3. **Any tool takes it as a point**, and it is known to be on the sphere: a tangent plane there needs no check, and a plane through the centre and two such points cuts a great circle through both.
4. **The invariant is changed in writing**, in CLAUDE.md and DECISIONS, in the commit that makes it true.

**Not in this intent**

- Points on the side of a cone or a cylinder. The answer should not rule them out.
- Points on a face or a plane: a free point of that plane is one already.
- Arcs of great circles, and spherical triangles as objects.
- A locus or a trace driven by such a point. A locus follows one number.

## Affected users and systems

- Anyone working with spheres.
- The Point tool and point resolution, a drag session, commands and undo, the hit test, incidence, the probe that asks whether two points are always the same (`MutableRoots`), the save format's list of types, and the invariant.

## Constraints

- **Phone first.** One finger places it and moves it.
- **A drag has no bad spot.** With latitude and longitude a point near a pole spins under the finger. No position on the sphere may behave differently from another.
- **The picture is the truth**: the point is under the finger while the finger is on the sphere, and on its outline when the finger leaves it.
- **One undoable command per drag**, and undo restores the position to the bit.
- **2D costs nothing. Existing files open unchanged**, an older build refuses a file with the new kind, and `lib/domain/` stays free of Flutter.

## Open questions, to answer at acceptance

- **What is stored?** This is the decision to take first. Three candidates:
  - *A direction from the centre*, a unit vector. No bad spot; three numbers for two freedoms.
  - *One complex number*, the sphere seen as the complex line with infinity. It is the kernel's own language and has no bad spot in homogeneous form, and it makes this a glued point whose parameter is complex. Proposed for the spec to try first.
  - *Two angles.* Simplest to read in a file, and has the bad spots.
- **Can a drag take the point round to the back?** Proposed: the finger moves it on the side it is on, and turning the view reaches the rest. A point on the far side is dashed or dimmed as hidden ink is.
- **Is it worth it now?** It is the one intent here that changes an invariant, and a line's meet with a sphere stands in for it, awkwardly.

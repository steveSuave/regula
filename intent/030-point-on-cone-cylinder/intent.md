# Intent: a point that slides on a cone or a cylinder

Author: SLevantis, drafted with Claude · Status: done, merged 2027-01-01 in two stages; accepted 2027-01-01, the five questions as proposed

## Problem

Since intent 022 a point can be put on a sphere and dragged over it. On the curved side of a cone or a cylinder it cannot. With the Point tool, a tap there looks through the solid to the active plane.

Today a point reaches that side as a line's meet with it, or on a section's curve. Neither is "let P be a point of the cone", which is how problems about generators, shortest paths and unrolled surfaces begin.

## Proposed outcome

1. **A tap on the side of a cone or a cylinder with the Point tool puts a point on it**, under the finger, on the side that faces the viewer.
2. **It is dragged over the side**, and stays on it through every change of the solid: moved, turned, made taller or wider.
3. **Any tool takes it as a point**, and the tools of space that make their own points make them there too, as on a sphere.
4. **It is known to be on the solid**, so the generator through it can be asked for.

**Not in this intent**

- A point on a flat end: a free point of that plane is one already.
- A point on a cut part (a frustum, a wedge).
- Geodesics and the unrolled surface.
- A locus driven by such a point.

## Affected users and systems

- Anyone working with cones and cylinders.
- A new kind beside `PointOnSphere` with a value type of its own, the Point tool's ladder, a drag session and a command, the pointer read on the solid, `MutableRoots`, the codec, and the invariant's words in CLAUDE.md.

## Constraints

- **Phone first.** One finger places it and moves it.
- **The picture is the truth**: under the finger while the finger is over the side, on the outline when it leaves.
- **One undoable command per drag**, to the bit.
- **2D costs nothing, and existing files open unchanged**; an older build refuses the new kind.
- **The sphere's rules hold where they apply**: the side the point was grabbed on, faint on the far side, the depth rule for which taps the solid takes.

## Open questions, answered at acceptance as proposed

- **What is stored?** Proposed: an angle round the axis and a place along it, the place as a share of the height. A cylinder has no bad spot in that pair; a cone has one, its apex, where every angle is the same point.
- **What happens at a cone's apex?** Proposed: the point can be dragged to it and away along any generator, and keeps the angle it arrived with.
- **Does the point stop at the ends**, or ride the whole surface past them? Proposed: it stops, as a point on a segment does.
- **What is the angle measured from?** The base circle already has a parameter (intent 015). Proposed: that one, so a point on the side and a point on the base circle at the same angle share a generator.
- **A double cone**: does the point pass through the apex to the other nappe? Proposed: no, the solid is what is drawn.

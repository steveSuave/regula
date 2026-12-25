# Intent: a plane cuts a cone and a cylinder

Author: SLevantis, drafted with Claude · Status: **draft 2026-12-25, not accepted**

## Problem

Intent 004 promised that someone can build a textbook solid, "cut it with a plane", and read off what the problem asks for. For two of the five solids the app cannot do it:

| Try today | What happens |
|---|---|
| Section, then a cone or a cylinder | Refused: "A plane cannot cut a cone or a cylinder yet: only a solid with flat faces, or a sphere" |
| Intersection, with a plane and a cone or a cylinder | Nothing, and no message |
| Intersection, with a line and a cone or a cylinder | Nothing, and no message |

The conic sections are the best-known cuts there are, and the app already draws conics. Milestone 5 left this out because the cut of a *solid* is not a whole conic: it is the piece inside the solid, closed by a straight edge wherever the plane leaves through a flat end. No kind of object holds that shape. Drawing the whole conic would put ink outside the solid.

## Proposed outcome

1. **The Section tool cuts a cone and a cylinder**, by the same two taps in either order as for the other solids, and the refusal goes away.
2. **The section is one object, a region on the cutting plane**: its curved and its straight edges, lightly filled, selected, styled, hidden and deleted as one. It has the true shape for every position of the plane:

   | Solid | The plane | The section |
   |---|---|---|
   | Either | parallel to the base | a circle |
   | Either | meets only the side, at a slant | an ellipse |
   | Cone | also cuts the base | a piece of an ellipse, a parabola or a hyperbola, closed by a chord |
   | Cone | through the apex, into the solid | a triangle |
   | Cylinder | also cuts one end, or both | an ellipse with one side cut straight, or two |
   | Cylinder | along the axis direction | a parallelogram, a rectangle when the cylinder is right |

3. **It follows every drag** through all of these, and is gone while the plane misses the solid or only touches it.
4. **The object tree and the inspector say what it is now**: "ellipse", "parabola, cut by the base", "triangle".
5. **Area reads it**, exactly.
6. **Points can be put on its curved edge**, and that edge meets lines of its plane, as other conics do.
7. **A line meets a cone or a cylinder in two points** through the Intersection tool, as it meets a sphere. A meet can be on the side or on a flat end: they are where the line enters and leaves the solid.
8. **The far part is dashed** where the solid hides it, as a sphere's equator is.

**Not in this intent**

- The perimeter of a section. An ellipse's has no closed form, and no polygon section has a perimeter reading today.
- Gluing to a section's straight edges, or intersecting with them. They are edges of a region, as a circle segment's chord is (intent 013).
- The other half of a double cone: a plane that would cut both halves gives the one branch inside the solid.
- Cutting a solid in two, or hiding one of the parts.
- Two solids meeting each other; surface area; the other sphere constructions. They stay candidates.

## Affected users and systems

- Teachers and students of solid geometry, and anyone showing where the conics come from.
- The Section and Intersection tools, new object kinds, the space kernel, Area, the painter, hit test, hidden ink, labels, the object tree and the save format's list of types.

## Constraints

- **Phone first.** Taps only, and nothing that needs a mouse or a keyboard.
- **The figure never lies.** No ink outside the solid. Between two shapes in the table there is no tolerance band: a plane a hair off parallel to a cone's side gives a long ellipse, not a parabola. Only an exact case is named as one.
- **Oblique cones and cylinders are cut as truly as right ones.**
- **2D costs nothing.** Planar documents paint, hit-test, drag and save as they do now, and so do documents whose solids are polyhedra and spheres.
- **Existing files open unchanged.** An older build refuses a file holding the new kinds and does not misread it.
- **Standing project rules hold**: `lib/domain/` free of Flutter, one undoable command per action, no new domain API without a test, rasterizer-dependent behaviour tested in a browser.

## Acceptance fixtures

- **Cylinder**, radius r, cut at 45° through the middle of its axis and clear of both ends: an ellipse with semi-axes r and r√2, area π r² √2.
- **Cone**, radius r and height r, cut by the plane parallel to one side line through the base's centre: a parabola closed by a diameter of the base, area (2√2⁄3) r².
- **Cone**, the same, cut through its axis: a triangle of area r².
- Each stays right while a point of the plane is dragged, and the ellipse of the cylinder passes through "one side cut straight" and back.

## Questions for acceptance

1. **Is the line's meet (outcome 7) in?** It is a separate piece of work that shares the tool and the solids. Suggested: yes, as a second stage that can ship after the sections.
2. **Can points go on the curved edge from the start (outcome 6)?** Without it the section can be looked at and measured but not built on. It is the part with the most risk, since a point must stay on the piece of curve that is there. Suggested: yes.

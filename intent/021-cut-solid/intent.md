# Intent: a plane cuts a solid in two

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-31 with the answers below; [spec](spec.md) and [plan](plan.md) written, plan waiting for approval

## Problem

"In what ratio does the plane divide the volume?" is as common a question about a section as its area, and the app cannot answer it. It draws the cut and leaves the solid whole.

- **Neither part has a volume.** For a pyramid cut parallel to its base, the small one can be built again on the section's corners; for most cuts no tool builds the part.
- **The inside cannot be seen.** The section is seen through the faces in front of it. A textbook removes the near part.
- **There is no frustum**, of a pyramid or of a cone, and no spherical cap. Each is a solid a plane has cut.

## Proposed outcome

1. **A solid and a plane give a part of the solid**, on the side that is tapped, and the other side by a second tap. It is a solid: Volume, colour, Hide and Delete work on it.
2. **It works for the five solids**, so a frustum, a truncated prism and a spherical cap are each one cut.
3. **The near part can be put away** to look at the section, and brought back, with the original solid.
4. **It follows every drag** of the plane and of the solid. When the plane misses, one part is the whole and the other is nothing.
5. **The drawing is a solid's**: dashed where hidden, and hiding what is behind it.

**Not in this intent**

- Joining two solids, or taking one from another.
- Two solids meeting each other.
- Surface area of the parts, unless intent 017 is done first.
- Moving the parts away from each other.

## Affected users and systems

- Teachers and students of solid geometry, and anyone who wants to show a section from inside.
- A new solid kind, or one for flat and one for round solids; the space kernel, Volume, faces as active planes, hidden ink and outlines, the hit test, a tool, the object tree and the save format's list of types.

## Constraints

- **Phone first.** Taps only.
- **The two volumes add up to the whole**, to rounding, at every position of the plane.
- **The figure never lies.** No sliver is drawn that is not there, and nothing vanishes before the plane has really left it.
- **A part's faces can be worked in** as any solid's can. What was built on a face stays on that face, and is undefined while the face is cut away.
- **2D costs nothing**, and documents with solids that nothing cuts paint as now.
- **Existing files open unchanged**, an older build refuses a file with the new kinds, and the standing project rules hold.

## Acceptance fixtures

- A cone cut parallel to its base at half its height: volumes 1 : 7. The same for a pyramid.
- A cube cut through the three corners next to one corner: 1 : 5.
- A sphere of radius r and a cap of height h: πh²(3r − h)⁄3. Half the sphere at h = r.
- Each holds while the plane is dragged from one end of the solid to the other and out.

## Answers at acceptance (2026-12-31)

- **A part can be cut again** when it is flat. A round part cannot, and the app says so.
- **The original is hidden when a part is made**, in the same undoable step.
- **Two stages**: flat solids, then round ones. The first ships by itself.
- **After intent 020**, which is done: a part's new corners are named as a section's are (`SectionCornerName`).
- **Surface area of the parts is in**, since intent 017 is done: each in the stage of its solid.
- **A part of a solid that is not convex is one part in several pieces**, as a section is since intent 020.
- **Transforms**: flat parts are imaged. Round parts were to be refused; the spec proposes to image them too (its decision 6).

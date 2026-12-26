# Intent: the rough edges of working in 3D

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-26, outcomes 1 to 6; [spec](spec.md), [plan](plan.md)

## Problem

Small things that the milestones of intent 004 left for later. None stops anybody, and together they make 3D feel less finished than 2D. The first four were reproduced or read in the code on 2026-12-25; the others are as the milestone plans recorded them.

| What | Today |
|---|---|
| **Deleting a cylinder always warns** | A fresh cylinder brings the plane of its far end and the circle drawn there, so the dialog says that objects depend on it, one of which the user never made and cannot find in the object tree. Any solid does this once one of its faces has been worked in |
| **The rubber band cannot select in the 3D view** | A drag on empty canvas orbits, by decision. Long-press and shift-tap add one object at a time |
| **With 3D off, the band skips objects of space** | Around a whole pyramid it takes the base points and the base edges, and leaves the solid, its apex and the edges to it. Moving or deleting "everything in the box" then takes part of the figure |
| **A tap that a tool ignores gives no sign** | Two spheres, or a circle and a plane, with Intersection; a sphere with Area; a Section tap that finds nothing. The app looks broken where it only has no answer |
| **A tap can take a hidden corner for the face in front of it** | The tool builds on a point the user did not see, with no hint |
| **A cone or a cylinder refuses some good base points** | A centre or rim point that lies in the active plane by construction, but was not built in it, is refused as "not in the plane" |
| **A dihedral angle's marker can stand far from both planes** | Its place comes from the planes' own anchors, so patches far from their common line put it off to one side |
| **Values print on top of each other** | A volume on a centre's name, two readings at one place |
| **A plane's patch cannot be sized** | It grows with what is in it and never shrinks below a minimum |

## Proposed outcome

1. **The delete dialog names only what the user made or can find in the object tree**, and does not appear when all that goes is what came with the solid: a cylinder's far circle, with nothing built on it, is part of the cylinder.
2. **Several objects can be selected at once in the 3D view**, by finger and by mouse, without taking the orbit away from one finger on empty canvas.
3. **A selection by box takes what is drawn inside it**, objects of space included, in every view.
4. **A tool that cannot use a tap says so**, briefly and in place, as the refusals for the active plane do now.
5. **Taking a point that something hides is visible** before the next tap.
6. **A round solid's base can be drawn through any point that lies in the active plane by construction.**
7. **A dihedral marker stands where both planes can be seen to meet**, when there is such a place.
8. **Values that share a place are moved apart.**
9. **A plane's patch can be made larger or smaller**, on a phone as well.

**Not in this intent**

- New constructions: spheres, sections and measurements have intents of their own.
- What the orbit, pan, zoom and twist gestures do.
- The hit test's order, except where outcome 5 needs it to say more.

## Affected users and systems

- Everyone who draws in space. Outcome 3 also in 2D, and only for documents with objects of space.
- The delete dialog, the canvas's gestures and band, the hit testers, the refusal hint, the round solid tools, the dihedral angle, label layout, the plane patch and its attributes.

## Constraints

- **Phone first.** No gesture exists only with a mouse or a keyboard.
- **One finger on empty canvas still orbits** (DECISIONS §"The space view is a camera over one document").
- **Nothing the user made is deleted unannounced**, and neither is anything built on a part that came with a solid.
- **A hint never blocks a tap**, and a tool that already explains itself does not explain twice.
- **2D costs nothing**: planar documents select, delete, label and paint as now.
- **The save format changes only if the patch's size is stored**, and then as an attribute an older reader ignores or refuses, never misreads.

## Decided at acceptance, 2026-12-26

- **Outcomes 1 to 6, in two stages.** 1 to 4 are built and merged first, then 5 and 6. Outcomes 7 to 9 (the dihedral marker's place, values that share a place, the size of a plane's patch) are left out and listed as candidates in [the index](../README.md).
- **A box in 3D is drawn after pressing a Select button** among the view controls. It makes the next drag a box and then switches itself off. A long-press that turns into a box was rejected: nothing on the screen shows it, and a long-press already adds one object to the selection.

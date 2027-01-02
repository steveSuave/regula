# Intent: what is inside a round solid keeps its depth, and a point behind a solid is drawn behind it

Author: SLevantis, drafted with Claude · Status: done 2027-01-02; accepted 2027-01-02, the five open questions answered as proposed

## Problem

Two things in a tilted view say less about depth than the figure knows.

**A solid inside its sphere is all dashes.** A round solid hides whole: ink inside a sphere is hidden by the part of the sphere in front of it (DECISIONS §"Hidden ink is asked of the occluder"). So a cube in the sphere around it, which intent 019 builds, has its near edges and its far edges dashed alike, and the cube cannot be read. The same holds for a prism in a cylinder and a pyramid in a cone. Intent 019 kept the rule and recorded the cost (its plan, stage C).

**A point behind a solid is drawn as if in front.** Strokes are dashed behind a solid; a point's dot and name are not touched. Only a point glued to a sphere, a cone or a cylinder is drawn faint, and only on the far side of its own surface, by a test of its own (`isOnFarSideOfItsSurface`, intents 022 and 030). A free point in the base plane behind a cylinder, the end of a generator on the part of the side that faces away, a corner of one solid behind another: each is painted at full strength. The canvas already knows better. Since intent 018 a tapped point is asked the hiders' question and ringed when it was hidden; the painter does not ask.

## Proposed outcome

1. **A round solid does not hide what is inside it.** Ink strictly inside a sphere, a cone or a cylinder is decided by every other hider and not by that solid. A cube in its sphere shows its near edges whole and its far edges dashed, as the cube alone does.
2. **What is on a round solid's surface, and what is behind it, is hidden as today.** The far half of a circle of a sphere, the far part of a great-circle arc, the far rim of a cone's base, a line once it has passed out through the far surface: all stay dashed.
3. **A point behind a solid is drawn faint**, dot and name, by the factor a point on the far side of its sphere has today (`farSideAlpha`). "Behind" is the hiders' answer, so a point is faint exactly when an edge through it would be dashed there, and exactly when a tap on it is ringed as hidden.
4. **A point glued to a surface keeps its own test** where the two could disagree: on the outline the hiders' margin must not make it flicker.

**Not in this intent**

- A polyhedron hiding what is inside it. A pyramid's height stays dashed, as in every textbook.
- A style on a solid that makes it hide nothing, or hide everything. Hiding a solid is still how the wireframe is asked for.
- Hidden ink drawn in two strengths (inside a solid and behind one).
- Names and values of strokes behind a solid. Only a point's own name follows its dot.
- The tap at phone size that a stroke behind a side takes before the side does (intent 030's leftover). That is the hit test, not the drawing.

## Affected users and systems

- Anyone who draws a solid in or around a sphere, a cone or a cylinder: the school figures of inscribed and circumscribed solids.
- `SphereHider`, `RoundHider` and the margin in `hidden_line.dart` and `hiders.dart`; the painter's dimming of a point in `geometry_painter.dart`; the canvas's `hitBehindSolid`, which must go on giving the painter's answer.
- Any golden with a stroke inside a round solid moves: a sphere's radius, a cone's height, a cylinder's axis become whole lines. Which goldens those are is for the spec to list.

## Constraints

- **One question, asked of the occluder.** The painter's ink, the painter's points and the canvas's tapped point get the same answer from the same `Hider`s. No second rule beside them.
- **The figure never lies.** Ink on a surface must not change between whole and dashed by rounding: the change at a round solid's surface needs a margin as the change at its outline has one.
- **No file changes.** This is drawing. No kind, no attribute, no version.
- **Presentation only.** Nothing in `lib/domain/` changes.
- **The browser gate.** Dashing is computed, not rasterized, so VM tests carry it; goldens are regenerated on macOS.

## Open questions, to answer at acceptance

- **All round solids, or the sphere alone?** Proposed: all three, and a part of one (a cap, a frustum) with them. The cost is that a cone's height and a cylinder's axis are drawn whole where a textbook often dashes them. The sphere alone would leave a prism in a cylinder unreadable.
- **Is a line through a sphere whole while inside it?** Under outcome 1 it is: dashed behind the sphere, whole from the far surface on. Proposed: yes, as the consequence of one rule. The alternative is outcome 1 for solids' edges only, which is a rule by kind.
- **Does the centre of a sphere stop being ringed as hidden when tapped?** Intent 018 says a sphere's own centre counts as hidden. Under outcome 1 it no longer is, on the canvas and in the painter alike. Proposed: yes, they stay one answer.
- **Is a point inside a polyhedron faint?** The foot of a pyramid's height is behind a face. Proposed: yes, it is what outcome 3 says, and it matches the dashed height that ends on it.
- **One stage or two?** Proposed: two, outcomes 1 and 2 first, then 3 and 4. Each is looked at in the browser on its own.

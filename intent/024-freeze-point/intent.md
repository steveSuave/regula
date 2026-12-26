# Intent: a point can be frozen

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-26, with the proposed answer on each open question

## Problem

Every free point moves when it is dragged, and nothing can stop it. Once a point is where it belongs, the only protection is not to touch it.

| What the user does | What happens today |
|---|---|
| Reaches for one of two points close together, with a finger | The other one may move |
| Drags a side or a circle by accident | The whole figure moves, given points included |
| Sets up "A and B are given, C varies" and hands the figure to a class | A and B can be dragged like C |
| Places points over a picture (intent 023), or at exact coordinates on the grid | One slip and they are off, with only undo to bring them back |

## Proposed outcome

1. **A point can be frozen, and unfrozen**, one at a time or several together. Each is one undoable step.
2. **A frozen point cannot be dragged**, by itself or as part of something larger.
3. **It is an ordinary point otherwise**: it can be selected, styled, named, hidden and deleted, every tool takes it, and its label can be moved.
4. **The user can tell that it is frozen**, so a point that does not follow the finger does not look like a fault.
5. **It stays frozen** through save and open, a refresh, and a link.

**Not in this intent**

- Freezing other objects as such: a segment is held by freezing its ends.
- Freezing styles or labels, or protecting an object from deletion.
- Locking a whole document, or a password.
- Typing a point's coordinates.
- Partial freedom, such as "only horizontally". A point on a line does that.

## Affected users and systems

- Teachers preparing a figure, students exploring one, and everyone on a phone.
- `ObjectAttributes` or a field beside it, the drag, slide and lift sessions, the lift handle, the attributes panel, the painter, and the save format.

## Constraints

- **Phone first.** Freezing takes no keyboard and no right click.
- **Freezing stops the user's hand, not the geometry.** A frozen point on a line still moves when the line does, and a frozen point in a plane of space goes with its plane.
- **It is not a hypothesis.** The prover, and the check that asks whether two points are always the same, move frozen points as they do free ones. Otherwise a coincidence of the current figure would be reported as a theorem.
- **A locus is still drawn** when the point that drives it is frozen.
- **One rule covers every way to move a point**: a drag, a slide along a curve or an edge, a lift, and dragging an object that would carry the point along.
- **A file without frozen points is the file it is today.** An older build opens one with them and draws the same figure; there the points can be dragged. That is no misreading, so the version does not move (DECISIONS §"The version field is a requirement, not a build number").
- **The standing project rules hold**: `lib/domain/` free of Flutter, no new domain API without a test.

## Acceptance fixtures

- A triangle with A and B frozen: C drags; A, B and the side AB do not. Undoing the freeze makes them drag again.
- A compass circle whose radius is measured between two frozen points: it still drags by its centre, since that drag moves neither of them.
- A frozen point on a circle: a drag on it does nothing, and it goes along when the circle grows.
- A frozen free point in the 3D view: no drag and no lift.

## Open questions, to answer at acceptance

- **What does dragging a side do when one end is frozen?** Proposed: nothing. Moving the other end alone would turn or stretch the side, which no drag of a side does today.
- **Which points can be frozen?** Proposed: every point a gesture can move, which is free points, points on an object, and points raised over another. Midpoints and intersections do not offer it, since they are not dragged today either.
- **How does it show?** Proposed: a small mark on the point while it is selected or a drag on it is refused, and in the object tree. A mark that is always there would clutter a figure and its export.
- **Where is it switched?** Proposed: a "Frozen" switch in the attributes panel, which already works on several selected objects. A keyboard shortcut can come with it.
- **What if a frozen point lies over one that can move?** Proposed: the drag takes the one that can move. A tap still takes the topmost.
- **Does Copy style copy it?** Proposed: no. It says something about one point, as its name does.

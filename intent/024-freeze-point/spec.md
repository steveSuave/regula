# Spec: a point can be frozen

Written 2026-12-26 from [intent](intent.md) · Status: waiting for approval, with the plan

## The rule

**A gesture never writes the stored number of a frozen point, and a gesture that would have to does not start.** The stored numbers are the three of CLAUDE.md: a free point's coordinates, a glued point's parameter, a height. Everything below follows from this.

## Requirements

1. **Free points, points on an object and raised points can be frozen**, and no other object. A `frozen` found on another kind in a file is ignored.
2. **A frozen point does not drag, slide or lift**, and its lift handle is not offered.
3. **An object does not drag when its drag would move a frozen point.** What counts is the points the drag would move: a compass circle asks only its centre's.
4. **A frozen point is carried by what it stands on.** A frozen point on a circle goes along when the circle is moved or grown; one in a plane of space goes with the plane; a frozen raised point goes with its foot.
5. **A drag that starts on a frozen point takes a point under it that can move**, if there is one within reach, and otherwise nothing. It never takes a line or a circle through the point: a drag on a frozen point of a circle must not move the circle.
6. **A refused drag does nothing else**: no rubber band, and no orbit in 3D.
7. **A small padlock marks a frozen point** while it is selected, and when it has just refused a drag, until the next touch. When a side refuses, the padlock is on the end that holds it. It is not in a PNG export.
8. **The object tree shows a padlock** in a frozen point's row.
9. **"Frozen" is a switch in the attributes panel**, for the points of the selection that can be frozen, with the mixed state of the switches beside it. **`K`** does the same from the keyboard: it freezes them all, or unfreezes them when all are frozen.
10. **One undo step** per switch, whatever the number of points.
11. **Save, open, a refresh and a link keep it.** A document with no frozen point is written byte for byte as today.

Unchanged: selecting, styling, naming, hiding and deleting; the label's drag; every tool; loci; the prover and the coincidence probe.

## Design

**`ObjectAttributes.frozen`**, false by default and left out of the JSON when false. Undo, multi-select, save, refresh and links then work without new code, and `ObjectStyle` copies fields by name, so Copy style leaves it alone. `MutableRoots` does not read attributes, so nothing becomes a theorem by being frozen.

**One domain function answers "what holds this?"**: the frozen points whose numbers a drag of a given object would write. `DragSession.start` and `SpaceSlideSession.start` return null when it is not empty; a lift asks the same of its one point. The canvas uses the answer to place the padlocks.

**The format version does not move.** An older build skips the key and draws the same figure with points that can be dragged (DECISIONS §"The version field is a requirement, not a build number").

*Rejected: a field on `FreePoint`, `PointOnObject` and `RaisedPoint`.* It needs a command, codec code and an inspector path three times over. That it is not a look is no obstacle: `visible` and `name` are attributes too.

*Rejected: refusing in `Construction.moveFreePoint` or in the commands.* Undo, redo, the prover's probe and a locus's sweep all go through there and must move frozen points.

## Areas of concern

- **The drag tracker still rewrites a frozen glued point's parameter** when its conic's frame of reference switches. That is what keeps the point where it is (DECISIONS §"Parameterization"), so it is not an exception to the rule's purpose, only to its letter.
- **"Frozen" can surprise on a glued point**, which stays on its host and may still travel. The panel's switch says "Frozen: not moved by dragging" in its tooltip.
- **The padlock can meet the label.** It is drawn below left of the point, away from the default label place, and does not avoid a label dragged there.

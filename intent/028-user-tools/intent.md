# Intent: a user can make a tool of their own from a figure

Author: SLevantis, drafted with Claude · Status: draft 2026-12-28, waiting for acceptance

## Problem

The app has the composite tools somebody wrote for it: Square, Kite, Regular polygon and others. A user who needs another one draws it step by step, every time. An excircle takes bisectors, perpendiculars and a circle; a Miquel point takes three circles and an intersection. The app has neither, and a teacher repeats the steps for every figure.

Nothing carries a construction over to new givens: there is no tool made by a user, and no copy and paste of part of a figure.

## Proposed outcome

The user chose, on 2026-12-28, a tool defined **from an example**, whose use leaves **ordinary objects**.

1. **A tool is made from a figure already drawn.** The user marks what is given and what is the result, and names it. How the figure was drawn, in what order and with what slips, does not matter.
2. **The app finds the steps between.** A result that does not follow from the givens is refused, and the app shows what else it depends on.
3. **It is used like any other tool**: one tap per given, in the order shown, on existing objects or empty canvas as the built-in tools allow.
4. **A use leaves ordinary objects**, as Square and Kite do: the results visible, the steps between hidden, all in one undo. They drag, save, measure and prove as if drawn by hand.
5. **Givens can be points, lines and circles.** A Miquel point is asked for by four lines as often as by points.
6. **The tool builds the figure it was made from, wherever it is used.** Where two circles cross twice and one crossing is a known point of the figure, the tool means *the other one*.
7. **A tool can be renamed and deleted.** Figures made with it stay as they are.
8. **A tool travels with the document** through save, open, refresh and link, and can be kept on the device for other documents.

**Not in this intent**

- A composite object: one entry in the tree for the whole result, which would change when its tool does.
- Recording, a written definition, and repetition ("do this *n* times").
- Editing a tool's steps. Make it again from a figure.
- A gallery, or sharing a tool other than in a document.
- Replacing the built-in tools.

## Affected users and systems

- Teachers who prepare figures, and anyone who draws the same thing twice.
- A new kind of tool in `lib/domain/tools/`, a replay of part of a construction over new givens, the crossing's identity (`IntersectionPoint`), the codec's reading and writing of single objects, the Tools menu, a screen for marking givens and results, the document format and the device's preferences.

## Constraints

- **Phone first.** Made and used by taps; only the name is typed.
- **The figure never lies.** A crossing's stored number does not say which crossing it is. Tested 2026-12-28 on 1,000 random triangles with a point on each side: the Miquel point was crossing 0 of two of its circles in 467 and crossing 1 in 533. A replay that copied the number would often give the shared corner. Where the tool cannot tell two crossings apart, making it says so.
- **Adding tools to a file is not a misreading.** An older build draws the same figure and drops the tools, so the version does not move (DECISIONS §"The version field is a requirement, not a build number"). A document with no tools is the file it is today.
- **A link has 8,000 characters**, and tools count towards them.
- **A tool that arrives in a file is data from someone else.** A malformed one is refused as a malformed file is, and one with very many steps cannot hang the app.
- **The standing project rules hold**: `lib/domain/` free of Flutter, one undoable command per action, no new domain API without a test.

## Acceptance fixtures

- **Excircle**: made on an acute triangle, three given corners, and used on an obtuse one. On random triangles, and through a drag, it touches the three side lines, and its radius is the triangle's area divided by (s − a), with s half the perimeter and a the side it touches.
- **Miquel point**, from a triangle's corners and a point on each side, and from four lines. On 1,000 random givens it lies on all the circles, and is never the shared corner.
- A result that hangs on a free point not marked as given: refused, with that point shown.
- A tool used twice on the same givens adds nothing the second time.
- A document with a tool, saved, opened and sent as a link: the tool is there and works.

## Open questions, to answer at acceptance

- **Must every free point behind the result be marked as given?** Proposed: yes, and the app offers the missing ones with one tap. A silent fixed point would tie each use to a place on the canvas.
- **What of a given that lies on something**, such as D on side BC? Proposed: if the side is made from other givens, D is asked for as a point of that side: the tap slides onto it. If a point off the side were allowed, the figure would no longer be the one that was drawn.
- **What of numbers in the figure**, such as a radius of 5 or an angle of 40°? Proposed: they are part of the tool, as drawn. Asking for them at each use can come later.
- **How are two crossings told apart when neither is a known point?** For a line and a circle, or two circles, the stored order is a rule that depends on the givens' directions. Proposed: the tool follows that rule, as the built-in ones do, and the spec tests on real figures where that surprises.
- **Do styles and labels come along?** Proposed: colours, widths and fills do; names do not, since a new object gets the next free name.
- **Do tools work in 3D?** Proposed: in the first version a tool is made of planar steps, and can be used in any active plane. Solids and planes as givens or results wait.
- **Where are tools kept?** Proposed: in the document that has them, with "Keep on this device" for a list of one's own.
- **Stages.** Proposed: points as givens, kept in the document; then lines and circles as givens; then the list on the device.

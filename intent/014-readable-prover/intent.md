# Intent: a proof you can follow on the figure

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-25

## Problem

The prover finds real results, but the panel buries them and the canvas does not show what they say.

**The list is full of things nobody needs told.** The panel already folds away relations of a line to itself (the Trivial group). Much of what is left is still obvious or repeated: "A, D, B are collinear" and "AD and DB are equal in length" when D was built as the midpoint of AB, and the same parallel or perpendicular pair of lines again under other points' names. Run on seven of the test fixtures (2026-12-25):

| Fixture | Derived | In Trivial today | Restates a midpoint | Same lines, other names | Left |
|---|---|---|---|---|---|
| `locus3` | 16 | 5 | 2 | 3 | 6 |
| `apatitos-topos` | 21 | 1 | 2 | 0 | 18 |
| `perp-true-unproved` | 45 | 20 | 4 | 16 | 5 |
| `provoleas2` | 91 | 47 | 2 | 11 | 31 |
| `tangent-chase` | 40 | 0 | 0 | 0 | 40 |
| `tangent-chord` | 4 | 0 | 0 | 0 | 4 |
| `tangent-feet` | 0 | 0 | 0 | 0 | 0 |
| All | 217 | 73 | 10 | 30 | 104 |

So on `perp-true-unproved` the reader is offered 25 results outside Trivial, and 5 of them say something new. Of the 104 left, 71 are a single rule applied to the givens (base angles of an isosceles triangle, one inscribed angle), and nothing sets them apart from the results that took work.

**The canvas highlights points, not statements.** Reading a fact puts a halo on each point it names and nothing else. "Angles ABC and DEF are equal" lights up to six dots: no angle is drawn, and nothing says which dots make which angle. Equal lengths, parallels, similar triangles and circles have the same gap. A point the figure lacks, because the prover invented it, or that is hidden, gets no halo at all.

**The proof is hard to walk through.** Steps are a flat numbered list. A step cites `[3], [7]`, but nothing shows those on the figure or in the list; moving on means finding and tapping the next row; and a reason reads as the rule's code name ("midp coll", "isosceles base").

## Proposed outcome

1. **The list opens on what is worth reading.** Restatements of what the tools were told, a midpoint's or any other's, are folded away with today's trivial facts, and one relation between the same lines is listed once, whatever points name them. Results that took more steps come before one-step ones.
2. **Reading a statement draws the statement.** Each kind has its mark on the figure, in the notation of a geometry book:
   - equal angles: an arc in each angle, with its two arms, even where no line is drawn there;
   - equal lengths: both segments with matching ticks;
   - parallel and perpendicular: both lines, with arrows or a right-angle mark;
   - collinear and concyclic: the line or the circle through the points;
   - midpoint: the segment, its two halves ticked;
   - equal ratios, similar and congruent triangles: the segments or triangles, with the matching parts told apart.
3. **The two sides of an equality are told apart**, by colour and by mark, and the sentence in the panel uses the same colours.
4. **A proof can be walked.** Next and previous move through the steps, by button and by key. The current step is drawn strongly and the steps it cites faintly, on the figure and in the list. Tapping a citation goes to that step.
5. **Reasons read as reasons**: "base angles of an isosceles triangle", not "isosceles base".
6. **A proof leaves out what the reader does not need.** Steps that only say a line is itself, or restate a midpoint, are folded into the step that uses them, and can be opened.
7. **A point the proof needs is visible while it is read**: an invented or hidden point is drawn as a temporary ghost.
8. **It works on a phone and in a narrow window**: the figure stays visible while a proof is walked, and the sheet can be resized with a mouse.

**Not in this intent**

- Proving more: no new rules, no change to search or budget.
- Turning the prover on by default. It stays experimental; this is a step towards deciding that.
- Saving a proof, exporting it, or keeping its marks on the figure.
- The prover in space or in non-Euclidean geometry.

## Affected users and systems

- Anyone who turns the prover on. Nobody else sees a change.
- The proof panel and the phone's sheet (`proof_panel.dart`), the highlight provider, which carries only object ids today, and the canvas painter.
- `fact_naming.dart` for wording, and `CarrierIndex.isTrivial` or a neighbour of it for what counts as obvious.
- Two parked items from `intent/README.md` moved in here: a listed equal-angles fact that reads false by magnitude, and the sheet that a mouse cannot resize.

## Constraints

- **The figure never lies.** The prover compares angles as lines, mod π, so two "equal" angles can look supplementary on the figure. Two matching arcs there would be a visible falsehood. The arcs and the sentence must pick a pair that really is equal, or say what does hold.
- **Folding is display, not derivation.** Proofs cite trivial facts (DECISIONS §"Nondegeneracy the numeric screen cannot carry"), so the engine keeps deriving them, nothing becomes unreachable, and the certificate `Proof.verify()` checks is unchanged.
- **The marks are view state**: not objects, not saved, not undoable, and never confused with the selection.
- **They follow the figure during a drag** and add no measurable cost to a frame when nothing is being read.
- **Colour is never the only signal**, and the marks read in light and dark themes and over user-coloured figures.
- DECISIONS argues against a table of rule names because it can drift from the rules. Item 5 reverses that, so a test must fail when a rule has no wording.

## Answered at acceptance (2026-12-25)

- **One-step results stay listed**, below the results that took more steps. On `tangent-chase` they are 38 of the 40 found, so hiding them would empty the list.
- **Obvious is not only midpoints** (asked and settled the same day). Every collinearity derived on the fixtures is obvious, and a given comes back through other points of its lines. With the wider rule in the spec, 90 facts are left where the table above says 104. Base angles of isosceles triangles stay listed.
- **The panel opens on a short list** of the results that took the most steps, with the groups by kind below it.
- **One intent, three stages**: the marks on the figure (2, 3, 7), the list (1), then the walk (4, 5, 6, 8). The walk depends on the marks.

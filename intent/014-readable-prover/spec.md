# Spec: a proof you can follow on the figure

Written 2026-12-25 from [intent](intent.md) · Status: written, amended the same day (what counts as obvious); the [plan](plan.md) was written 2026-12-30 and waits for approval; no code exists

## What was measured first

The prover was run on the fixtures at the provider's budget of 30 000 applications. The scripts are in [`harness/`](harness/); copy one out as `.dart` and run it from the repo root with `dart run --packages=.dart_tool/package_config.json <script> <fixtures>`.

| Question | Answer |
|---|---|
| Derived facts on seven fixtures, and how many are obvious or repeated | 217; 127 folded by requirements 6 and 7, 90 left |
| What the 127 are | 73 trivial today; 33 a given said through other points of the same lines; 14 collinear by the givens; 5 equal lengths one tool states; 2 repeats of another derived fact |
| Derived collinearities that say something new | 0 of 14, and only 5 of them restate a midpoint |
| Listed equal-angles facts whose three-point sentence is false by size today | 13 of 69 |
| Of those, how many have another spelling of the same fact that is true by size | 7 |
| The other 6 | every spelling names two angles that add up to 180° |
| Steps before the goal, in the proofs of the 90, that say nothing new by the same rule | 48 of 83 |

So the falsehood the intent warns about, two "equal" angles of different size, is there now, in words, and drawing arcs would make it plain. It has an exact cure: see "Angles" below.

Figures of one tool each, 27 of them, show where the obvious facts come from. A midpoint, a central reflection and a ratio of exactly ½ give equal halves, and the first two a collinearity. A harmonic conjugate gives two collinearities, and a circumcenter its third pair of equal radii. Equal radii or distances of any tool give base angles. The others tried give nothing alone: what they state is given, and givens are not listed. More appear when tools share lines.

## Requirements

### Stage 1: the marks

1. **Reading a statement draws it**, from the list or from a proof, by this table. A mark needs no object under it: a segment, line or circle the figure does not have is drawn as part of the mark.

   | Statement | Mark |
   |---|---|
   | Equal angles | an arc in each angle, and both its arms |
   | Angles that add up to 180° | one arc in the first, a double arc in the second, and the arms |
   | Equal lengths | both segments, one tick each |
   | Parallel | both lines, an arrowhead on each |
   | Perpendicular | both lines, a right-angle square where they cross |
   | Collinear | the line through the points, run a little past the outer ones |
   | Concyclic | the circle through the points |
   | Midpoint | the segment, one tick on each half |
   | Equal ratios | four segments: one tick on the first pair, two on the second. Within a pair, the first segment is solid and the second dashed |
   | Similar triangles | both outlines, with one, two and three arcs at matching corners |
   | Congruent triangles | the same outlines, with one, two and three ticks on matching sides |
   | Stated angle, ratio, length | the angle, the two segments, or the segment |

   The points named keep their halo, as now.
2. **Two sides, two colours, and the sentence matches.** The first and second side of a relation are drawn in two colours, and their names in the panel's sentence carry the same colours. A statement with one side uses the first. The shapes above already say which parts match, so colour is never the only signal.
3. **An angle statement is true by size in the figure as it stands**, in words and in arcs, under the rule in "Angles".
4. **Hidden, invented and scaffolding points are drawn while a statement names them**, as ghosts: hollow, dashed, with their name. An invented point follows its parents during a drag. It is not added to the document, and "Add it" works as now.
5. **The marks follow a drag**, and a part that is undefined in a frame is not drawn in that frame. The camera never moves by itself.

### Stage 2: the list

6. **Obvious facts are folded.** A fact is obvious when it only restates what the tools were told, with no theorem used:
   - **trivial**: `CarrierIndex.isTrivial` says so today;
   - **collinear or concyclic**: the points are already on one line, or one circle, by the givens, counting each given midpoint as on its segment;
   - **parallel, perpendicular or equal angles**: the lines are those of a given of the same kind, named by other points. Which points share a line is read from the givens, as above, and never from what the run derived: a collinearity that took a theorem must not hide what follows from it;
   - **equal lengths**: it follows from the equal lengths that *one* object states, by "both equal to the same length", a given midpoint stating its two halves. An equality that needs two objects stays listed: that is how two circles prove a triangle equilateral.

   This is decided by what the fact says, not by which rule reached it first, and it names no tool, so a new tool needs no entry.
7. **A relation between the same lines is listed once.** Of the facts left, two `para`, `perp` or `eqangle` facts whose lines are the same, by the run's carriers, are repeats. The row shown is the one whose proof has the fewest steps, the earlier on a tie.
8. **Both go in one folded group at the end, "Obvious and repeated"**, with its count and one line saying what is in it. It replaces "Trivial". Every row in it still opens its proof.
9. **The selection filters first, repeats are found second**, so selecting the points of a hidden spelling shows that spelling.
10. **The panel opens on "Took the most steps"**: up to five results whose proofs have at least two steps, most steps first. The groups by kind follow, folded as today and ordered inside the same way, and hold every result, the top five included. With no such result the section is absent.
11. A proof's length counts derived steps, without the ones requirement 14 folds.

### Stage 3: walking a proof

12. **Next and previous** move through the visible steps, by two buttons that stay in place while the list scrolls, and by the keys `.` and `,`. The keys work only while a proof is open, and are in the shortcut table and the cheat sheet. The arrow keys keep moving the view. A proof opens on its first step that is not given.
13. **The step being read is drawn in full; the steps it cites are drawn faintly** in one neutral colour, and their rows are tinted. Tapping a citation goes to that step.
14. **Steps that say nothing new are folded** into the step that uses them: the obvious ones of requirement 6, never the goal. The step cites what the folded step rested on, and a "small steps" line under it opens them in place. A chase line that cites a folded step shows it opened.
15. **Step numbers are the certificate's.** Folding leaves a gap in the numbers and does not renumber.
16. **Reasons are sentences**, from the table in "Reasons".
17. **On a phone the figure stays in view and in reach.** The proof sheet no longer dims or blocks the canvas. While a proof is walked it can shrink to a strip with the sentence, the reason, previous, next and expand; the figure above pans, zooms and drags as usual.
18. **The sheet can be resized with a mouse**, by dragging its handle, in any window narrow enough to use it.

Unchanged: the rules, the search, the budgets, what `Proof.steps`, `Proof.render()` and `Proof.verify()` return, the question chips and builder, the save format, and the prover being off by default.

## Design

### Angles

`eqangle` says that turning from line 1 to line 2 is the same turn as from line 3 to line 4, mod π. Three cases follow, and one always applies:

1. **Some spelling names two three-point angles of equal size.** Use it: "angles ABC and DEF are equal". 63 of the 69.
2. **Some spelling names two three-point angles, and they add up to 180°.** Say that: "angles ABC and DEF add up to 180°". The other 6. This is what the fact means there, and for four points on a circle it is the theorem a reader knows.
3. **No spelling is three-point on both sides.** At each crossing, the sector swept anticlockwise from the first line to the second has the same size on both sides, so two honest arcs exist. The arms are extended with a dash where the sector lies beyond the named points. The sentence stays "the angle from AB to CD equals…". Two lines that do not cross, or cross out of view, are drawn without an arc.

The spelling is chosen when the statement is shown and kept while it is read, so names do not jump during a drag. Whether it says "equal" or "add up to 180°" is read from the figure each frame, because a drag can carry a point across a line and turn one into the other. A question the user asked keeps its own spelling (Phase 162) and gets the same check.

This replaces the note about mod π at the foot of the list for angles; the half about mirror images stays.

*Rejected: always drawing the anticlockwise sector.* It is always true, but it often lands in the angle next to the one the sentence names.

*Rejected: hiding the 6.* They are real results.

### Where things live

- **What is said** is pure Dart in `lib/domain/prover/`, with tests: the obvious and repeated tests beside `isTrivial`, the choice of spelling beside `readFact`, the reasons, and the folded view of a proof. The folded view is computed from a `Proof` and does not change it. The choice of spelling moves out of `questions.dart` (`_bestOrientation`, `_sameMagnitude`) so that chips and list share one.
- **What is being read** is `proofHighlightProvider`, which carries the statement as spelled, the cited statements and the ghosts, in place of a set of ids. It stays view state: apart from the selection, never saved, never undoable.
- **What is drawn** is a pure function from a statement and its positions to marks, in a file of its own under `lib/presentation/canvas/`, painted above the figure in screen space. The painter calls it only when something is being read. It gives its ticks, arcs and squares the shapes the painter already uses for equal marks and angles.
- **The second colour** joins `CanvasColors`, for light and dark.

### Reasons

An exhaustive table from rule name to words. DECISIONS and `stepReason` refuse one because rule names are open strings and a table can fall behind. A test that walks `ddCoreRules` and the two arithmetic rules, and fails on a missing entry, removes that objection; DECISIONS is changed in the same commit. The rule's own name stays in the tooltip.

| Rule | Words |
|---|---|
| `coll_transitive` | two lines through the same two points are one line |
| `perp_coll` | perpendicular to a line, so to every pair of points on it |
| `orthocentre` | the three altitudes meet in a point |
| `perp_perp_para` | both perpendicular to the same line |
| `para_perp_perp` | perpendicular to one of two parallel lines |
| `cong_transitive`, `eqratio_transitive` | both equal to the same length; to the same ratio |
| `cyclic_fifth_point` | two circles through the same three points are one circle |
| `equidistant_cyclic` | all the same distance from one point |
| `inscribed_angle`, `inscribed_converse` | angles on the same chord of a circle; and the converse |
| `midp_coll`, `midp_cong`, `coll_cong_midp` | what a midpoint is |
| `midline_para` | the line through two midpoints of a triangle |
| `perp_bisector` | both points are equally far from the two ends |
| `isosceles_base`, `isosceles_converse` | base angles of an isosceles triangle; and the converse |
| `intercept_eqratio` | parallel lines cut proportional segments |
| `sas_simtri`, `aa_simtri`, `sss_simtri` | two sides in proportion and the angle between; two equal angles; three sides in proportion |
| `simtri_eqratio`, `contri_cong` | matching sides of similar triangles; of congruent triangles |
| `simtri_cong_contri` | similar, with one pair of matching sides equal |
| `tangent_lengths` | the two tangents from a point |
| `tangent_chord` | the angle between a tangent and a chord |
| `perp_from_inclination` | the same angle as between two perpendicular lines |
| `angle_arithmetic`, `length_arithmetic` | adding up angles; multiplying lengths. The chase stays under the step |

If `ddCoreRules` holds a rule missing here, the test finds it.

### The phone's sheet

It stops being a modal route and becomes a panel over the bottom of the editor's canvas area, so no scrim stands between the reader and the figure. The rules of intent 007 hold: closing it turns the prover off, and it steps aside for the question builder and comes back.

*Rejected: keeping the modal and clearing its scrim.* A modal route still swallows every touch on the canvas.

## How each constraint is met

| Constraint | Met by |
|---|---|
| The figure never lies | Requirement 3; the three cases above; undefined parts are not drawn |
| Folding is display, not derivation | Requirements 8, 14, 15; the engine and `Proof` are untouched |
| The marks are view state | They live in `proofHighlightProvider` and the painter only |
| They follow a drag, at no cost when nothing is read | Requirement 5; the painter skips them when nothing is read |
| Colour is never the only signal | Requirement 2; ticks, arcs and dashes |
| A rule without wording fails a test | "Reasons" |

## Acceptance

- **Counts:** the list on `perp-true-unproved` shows 2 results outside the folded group (45 derived), and on `provoleas2` 24 (91 derived). The seven fixtures together show 90. A test builds each one-tool figure of the harness and pins what it lists.
- **Angles:** on every fixture, each equal-angles fact outside the folded group reads true by size or as adding up to 180°, and its two arcs agree with its sentence. The same holds at sampled positions along a drag that carries a point across a line.
- **Marks:** a unit test per statement kind for what is drawn, one test in `test/web/`, and goldens in light and dark.
- **Certificates:** existing tests of `Proof`, `render()` and `verify()` pass unchanged.
- **Cost:** `drag_budget_bench.dart` before and after with nothing being read; no frame over its budget that was under it. The list's ranking is worked out once per run, not per build.
- **Looks:** in Chrome, a proof of `provoleas2` walked from first step to goal by keys, in both themes; at phone width with touch; and in a narrow desktop window with a mouse.

## Decided at acceptance (2026-12-25)

- One-step results stay listed, below longer ones. Base angles of an isosceles triangle are among them, 29 of the 90: a theorem, not a restatement.
- The panel opens on a short list, with the groups below it.
- One intent in three stages: marks, list, walk. Each ships by itself.

## Areas of concern

- **Most steps is a stand-in for most interesting.** It is cheap and explainable, and may rank badly on some figures. The top section is the only thing that rests on it.
- **Not everything dull is caught.** Base angles stay by decision, and a circle through five points, when that is a result, is listed as five foursomes. Merging those needs a list row that is not one fact, and is left out.
- **A figure may have no result of two steps.** Once the obvious steps are not counted, that is so on `perp-true-unproved`, and the panel then opens on folded groups only (requirement 10). The plan should say whether a short list opens unfolded.
- **Clutter.** A step in full, two or three cited steps faintly, and the figure's own marks can crowd a small screen. The browser look decides how faint is faint enough.
- **Removing the modal sheet touches `main.dart`'s phone layout**, which intents 003, 006 and 007 each pinned with tests. It is the riskiest part of stage 3.
- **The invented point** is built against the document's objects but is not one of them, so nothing recomputes it during a drag today. Stage 1 has to, or its ghost would sit still while the figure moves.

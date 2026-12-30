# Plan: a proof you can follow on the figure

Written 2026-12-30 from [spec](spec.md) · Status: approved 2026-12-30, in progress · Branch: `intent-014-readable-prover`

Three stages, as the intent decided: the marks, the list, the walk. Each is merged to `main` when complete, which deploys it. Nothing changes for a user who has not turned the prover on.

## Decisions the spec left to the plan

These are proposed here and approved with the plan.

1. **A short list opens unfolded.** When no result has a proof of two steps, the "Took the most steps" section is absent (requirement 10). Then, if at most eight results stand outside "Obvious and repeated", their groups by kind open unfolded; otherwise groups are folded as today. `perp-true-unproved` opens showing its 2 results.
2. **The marks lie in the sheet, not on the glass.** The spec says "screen space". A planar document can still be looked at with a tilted camera, where a circle through four points is an ellipse on screen. So a mark's geometry (segments, lines, circles, arc sectors) is in world coordinates and goes through the same viewport as the figure, and only its decorations (ticks, arrowheads, the right-angle square, arc radius, stroke) are sized in pixels.
3. **The two colours** are the amber the halo has today (`CanvasColors.absolute`) for the first side and a new `CanvasColors.proofSecond` for the second, a blue in light and dark chosen at the browser look for contrast against amber and against the default figure colour. Cited steps use `onSurfaceVariant`.
4. **Mark sizes start at the large end** of what the painter uses for equal marks and angle arcs.
5. **The folded view of a proof is built in stage 2**, though its rows are stage 3's: requirement 11 counts a proof's length without the steps requirement 14 folds, so the list needs it first.

## Files that change

### Stage 1: the marks

| File | Change |
|---|---|
| `lib/domain/prover/angle_reading.dart`, new | The choice of spelling for an `eqangle` (the three cases of the spec's "Angles"), and what holds now: equal, adding up to 180°, or directed. `_vertex`, `_bestOrientation` and `_sameMagnitude` move here from `questions.dart` |
| `lib/domain/prover/questions.dart` | Calls the above; chips unchanged in what they offer |
| `lib/domain/prover/fact_naming.dart` | `readParts`: the sentence as pieces, each tagged first side, second side or neither. `readFact` and `readPredicate` become its join. The "add up to 180°" wording. `factReadingConvention` loses its half about angles |
| `lib/domain/prover/read_statement.dart`, new | A statement as it is being read: the predicate as spelled, and the points it needs shown that the figure does not show (hidden, internal, invented) |
| `lib/application/providers/proof_highlight_provider.dart` (and generated) | Carries a reading (the statement, the cited statements, the ghosts) or null, in place of a set of ids |
| `lib/application/providers/experimental_prover_provider.dart` | Clears the new state |
| `lib/presentation/canvas/proof_marks.dart`, new | Pure: a statement and positions to a list of marks (sealed: segment, line, circle, angle arc, tick, arrowhead, square, outline, ghost point), each with its side |
| `lib/presentation/canvas/mark_shapes.dart`, new | The tick, arc and right-angle-square paths, moved out of `geometry_painter.dart` so the figure's own marks and the proof's are one shape |
| `lib/presentation/canvas/geometry_painter.dart` | Paints the marks above the figure when a reading is present; halo from the reading's points; `shouldRepaint` |
| `lib/presentation/canvas/geometry_canvas.dart` | Passes the reading and the colours; the pulse runs while a reading is present |
| `lib/presentation/theme/app_theme.dart` | `proofSecond`, light and dark |
| `lib/presentation/panels/proof_panel.dart` | Rows and steps show a reading; sentences are coloured from `readParts`; the foot note about mod π goes for angles |

### Stage 2: the list

| File | Change |
|---|---|
| `lib/domain/prover/obvious.dart`, new | Requirement 6: an index built from the givens (each given midpoint counted as on its segment) and from the equal lengths each single object states; `isObvious(fact)` |
| `lib/domain/prover/folded_proof.dart`, new | A view of a `Proof` with the obvious steps folded into the step that uses them: visible steps with the certificate's numbers, what each cites after folding, the small steps under it, and its length. Does not change the `Proof` |
| `lib/domain/prover/derived_listing.dart`, new | Requirements 7, 9, 10, 11: from a run and a selection, the listed results by kind ordered by length, the top five, and the obvious and repeated |
| `lib/domain/prover/carriers.dart` | A key for "the same lines" that two `para`, `perp` or `eqangle` facts share, beside `isTrivial` |
| `lib/application/providers/prover_provider.dart` | `ProverReady` keeps what the run's objects each state, and builds the obvious index and proof lengths once, on first use, as it does `carriers` |
| `lib/presentation/panels/proof_panel.dart` | `MostStepsGroup` and `ObviousGroup` in place of `TrivialGroup`; the group's note; decision 1 |

### Stage 3: the walk

| File | Change |
|---|---|
| `lib/domain/prover/rule_reasons.dart`, new | The table of the spec's "Reasons" |
| `lib/presentation/panels/proof_panel.dart` | Reasons as sentences with the rule's name in the tooltip; previous and next pinned under the steps; the current step and the tinted cited rows; citations that can be tapped; "small steps" lines; a proof opens on its first step that is not given; the strip |
| `lib/presentation/shortcuts/shortcut_table.dart`, the cheat sheet, `lib/main.dart` | `.` and `,`, live only while a proof is open |
| `lib/main.dart` | The phone's sheet becomes a panel over the bottom of the canvas area, with no route and no scrim, with a handle a mouse can drag and a strip state; it still turns the prover off when closed and steps aside for the question builder |
| `docs/DECISIONS.md` | Stage 1: statements are drawn, and the angle rule. Stage 2: obvious is display. Stage 3: the reasons table and why the objection to it no longer holds; the sheet is not a route |
| `README.md`, `intent/README.md` | The feature; status |

## Order of work

### Stage 1

1. **Baseline**: analyze, VM suite, browser suite, and `drag_budget_bench.dart` with nothing being read. Counts and timings recorded here.
2. **The angle rule in the domain.** Tests: the harness's `angle_spellings` script becomes a test over the seven fixtures (63 equal, 6 adding up to 180°, 0 false); a figure dragged across a line flips between equal and 180° while the names stay; a pair with no three-point spelling reads as directed; chips offer what they offered before.
3. **Sentences in pieces.** Tests: `readParts` joined equals `readFact` for every kind (existing `fact_naming_test.dart` expectations unchanged, except angles that now add up to 180°); each kind's sides.
4. **The reading and its provider.** Tests: show, replace, clear; cleared when the prover goes off; the three test files that read the old set are moved to the new state.
5. **Marks as data.** A unit test per row of the spec's table, plus: an undefined part is left out; a mark with no object under it; directed angles with extended arms; lines that do not cross get no arc.
6. **Painting.** `mark_shapes.dart` first, in its own commit, with the figure's goldens unchanged. Then the marks: goldens in light and dark, and one test in `test/web/`.
7. **Ghosts.** Hidden and internal points first. Then the invented point, recomputed from its parents each time the marks are built, and never entering the construction. Tests: a ghost for each of the three; the invented one follows a drag of its parents; "Add it" still adds one object with one undo.
8. **The panel**: coloured sentences, readings from rows and steps. Widget tests at 1280 and 400 px wide.
9. **Gate**, the benchmark again, **then a look** in headless Chrome, both themes, with a drag while a statement is read. Merge, check the runs.

### Stage 2

10. **Obvious.** Tests: each one-tool figure of the harness pins what it lists; the equilateral triangle from two circles stays listed; a collinearity that took a theorem does not hide what follows from it.
11. **The folded proof and the listing.** Tests: the counts of the spec's acceptance (2 on `perp-true-unproved`, 24 on `provoleas2`, 90 over the seven); the shown repeat is the shortest proof, the earlier on a tie; selection first, repeats second; `Proof`, `render()` and `verify()` tests unchanged.
12. **The panel**: the two new groups, the order inside groups, decision 1. Worked out once per run: a test counts.
13. **Gate, a look, merge.**

### Stage 3

14. **Reasons.** The test that walks `ddCoreRules` and the two arithmetic rules; DECISIONS in the same commit.
15. **Folded steps and citations in the panel**: gaps in the numbers, "small steps" opening in place, a chase line that cites a folded step showing it, the goal never folded.
16. **Next, previous, the keys, cited steps faint** on the figure and tinted in the list.
17. **The sheet.** The tests intents 003, 006 and 007 pinned are read first and kept or restated one by one, each change named in this plan. Then: no scrim, the canvas takes a drag while the sheet is open, the mouse handle, the strip.
18. **Gate, then the looks of the spec's acceptance**: `provoleas2` walked by keys in both themes; phone width with touch; a narrow desktop window with a mouse. Merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| The invented point is outside the construction, and since intent 025 an object's kernel values are written beside the construction's origin, which moves between gestures | Step 7 reads how objects receive the origin before writing anything. If an outsider cannot be kept in step, the ghost's position is computed from its parents' world positions by its own small formula per auxiliary kind (`auxiliary_points.dart` builds few kinds) |
| A frame costs more with nothing being read | The painter takes a null reading and returns before any work; step 1 and step 9 run the same benchmark |
| The listing is slow on a large run: it extracts a proof per derived fact | Measured in step 11 on `provoleas2` (91 derived) and on the largest corpus run; if over a frame, lengths are computed by one pass over the database's derivation edges and proofs only for rows shown |
| The spec's counts (90, 24, 2) do not reproduce | The harness scripts are the reference. A difference is settled before the panel is touched, and the spec is corrected if the harness was wrong |
| Moving `_bestOrientation` changes which chip is offered | Step 2 pins the chips on the fixtures before the move |
| The modal sheet's removal breaks what three intents pinned | Step 17 is last, alone, and ships only with the rest of stage 3 green. If it cannot keep intent 007's rules, the strip and the mouse handle are built inside the modal and the plan records that requirement 17 is not met |
| Marks crowd a phone | Faintness and sizes are settled at the looks; cited steps can drop to arms only |
| Goldens differ between machines | Tagged `golden` and excluded in CI as elsewhere; the browser test checks pixels at mark positions, not whole images |

## Proof

The spec's acceptance, item by item: counts (steps 10, 11), angles (step 2, and step 9's drag), marks (steps 5, 6), certificates (step 11), cost (steps 1, 9, 12), looks (steps 9, 13, 18).

## Progress and gotchas

**Step 1, baseline (2026-12-30, `main` at `8c8502ba`).** `flutter analyze` clean; VM suite 5384 passed; browser suite 49 passed. `drag_budget_bench.dart` on the VM, the gate rig (100 objects): 35.8 µs per trial, 4.36 ms for a starving frame at the derived budget of 128, 54% of the 8 ms gate.

**Stage 1 is complete and merged** (steps 2 to 9, 2026-12-30).

- Step 2: `angle_reading.dart`. The spec's numbers reproduce as a test over the seven fixtures: 13 of 69 listed equal-angles facts read false by size in canonical order; chosen, 63 read equal and 6 add up to 180°, and every sentence agrees with the sizes.
- Step 3: `readParts`, `spellFact`, `joinParts` in `fact_naming.dart`. `readFact` chooses the spelling, `readPredicate` reads as spelled, and both say "add up to 180°" when that is what holds.
- Step 4: `ProofReading` (`lib/domain/prover/proof_reading.dart`, where the plan said `read_statement.dart`) and the provider, whose state is a reading or null.
- Steps 5 and 6: `proof_marks.dart` (data) and `proof_marks_painter.dart` (ink).
- Step 7: ghosts for hidden and invented points.
- Step 8: the panel keeps one spelling per fact for the life of a run, and colours the names of the row being read.
- DECISIONS §"A statement being read is drawn on the figure".

**Departures from the plan**

- **No `mark_shapes.dart`.** The figure's tick and square helpers take a `GeoObject` and its attributes and are sized by them; the proof's marks have their own sizes (larger, decision 4). Sharing would have meant rewriting the figure's helpers to share six lines of geometry, with every figure golden at risk. The proof's shapes are in `proof_marks_painter.dart` and match the figure's in form.
- **Pixel tests in place of goldens.** `test/proof_marks_pixels.dart` paints through `GeometryPainter` and reads pixels, and runs in the VM suite and the browser gate (`test/web/proof_marks_web_test.dart`). Goldens are excluded in CI and differ by machine; these run everywhere. No golden was added.
- **The foot note** about angles compared mod π is gone, as the spec says; `conventionApplies` now answers for similar and congruent triangles only, and its three tests moved to `provoleas2.json`, which derives one of each.
- **The second colour is magenta, not blue** (`0xFFAD1457` light, `0xFFFF80AB` dark; decision 3 said blue). The figure's own default colour is the theme's blue, and at the look a blue second side could not be told from the figure.
- **A stroke both sides share is drawn in long alternating dashes** (`StrokeMark.shared`), found at the look: the common arm of two base angles showed the second colour only.
- **Step 8's widget test is at the wide layout only.** At 400 px the sheet is a modal route over the canvas until step 17, so there is nothing to see behind it yet; the narrow test belongs with that step.
- **Not tested by name:** a ghost for an internal (scaffolding) point. `ProofReading.ghosts` covers it in one condition with hidden points, which are tested.

**Step 9, the gate and the look (2026-12-30).** `flutter analyze` clean; VM suite 5419 passed; browser suite 52 passed. `drag_budget_bench.dart`, nothing being read, the gate rig: 34.2 µs per trial and 4.15 ms at budget 128 (baseline 35.8 µs and 4.36 ms), so no cost. Looked at in headless Chrome at 1280 px with a mouse, in both themes, on `tangent-chord.rgl` and `provoleas2.json`: equal angles (also with a shared arm), a perpendicular whose crossing is beyond one segment, equal ratios, similar triangles, and a drag of a point while a statement was read, which the marks followed. Not looked at: a tilted camera, a phone, and a figure with user-chosen colours.

**Stage 2 is complete and merged** (steps 10 to 13, 2026-12-30).

- Steps 10 and 11: `obvious.dart`, `folded_proof.dart`, `derived_listing.dart`, and `CarrierIndex.sameLinesKey`. The spec's counts reproduce as a test: 217 derived over the seven fixtures, 90 left listed (2 on `perp-true-unproved`, 24 on `provoleas2`), 48 of 83 proof steps folded. The 27 one-tool figures of the harness are pinned by what each lists.
- Step 12: `ProverReady.objects` and `ProverReady.listing` (built once, on first use); the panel's `MostStepsGroup` and `ObviousGroup`, `listedGroups`, `startsFolded`, `shortListLength = 8`. `TrivialGroup` and `trivialGroupNote` are gone.
- DECISIONS §"Obvious is display, and the list opens on what took the most steps".
- Step 13: `flutter analyze` clean; VM suite 5435 passed; browser suite 52 passed. Looked at in headless Chrome at 1280 px with a mouse: `provoleas2.json` in the dark theme opens on five rows under "Took the most steps" with the kinds folded below and "Obvious and repeated 67" last, its note showing when opened; `perp-true-unproved.rgl` in the light theme opens unfolded on its two results with "Obvious and repeated 43", and reading the perpendicular draws it. Not looked at: a phone, a selection narrowing the list.

**Departures and gotchas, stage 2**

- **`groupedGoals` is kept** as the grouping of a bare list of facts (it has unit tests and no listing to hand), with `ObviousGroup` where `TrivialGroup` was. The panel does not call it; it calls `listedGroups` over the run's listing.
- **The trivial test reads the run's closure; the rest read the givens'.** "AB ∥ BC" on points a theorem put on one line is still folded, as it was in Phase 158b. The collinearity itself, and a relation renamed along it, stay listed (`obvious_test.dart`).
- **A repeat of a *given* is obvious, a repeat of a *derived* fact is a repeat.** The first is decided over the givens' lines, the second over the run's, among what the selection leaves.
- **The diameter circle's centre** is listed with "angles BAO and OBA are equal", two zero angles: `hypotheses` does not say the centre is on the diameter, so nothing can call it trivial. Pinned as it is, noted in DECISIONS as a known gap, not cured here.
- **Three of the five top rows on `provoleas2` are ratio spellings of one pair of triangles** (AO : AN = ON : AO and two more). The spec folds repeats of relations between *lines* only; ratios and triangles have no such key. Seen at the look, left as the spec has it.
- **The panel tests' `expandGroup` folds the top section away first**, so a row a test looks for is on screen once; and it does nothing to a group that is already open (a short list). A leftover sanity check in the tooltip test (the hovered row is not the rig's goal) was dropped: longest-first puts the goal first, and the test never used the distinction.
- **`ProverReady.objects` is empty for a state made by hand**, and its listing then calls nothing obvious but the trivial.

**Next: stage 3, step 14** (`rule_reasons.dart`).

**Gotchas**

- **The invented point needs no origin of its own.** `GeoObject.baseOrigin` is read from a derived object's parents, so a detached point recomputed off the document's objects is written beside the document's origin. The risk the plan listed did not materialize.
- **`orbitArguments` starts at the points as given**, which is what lets `AngleReading.choose` keep a fact's own spelling when it already reads true. A change to that order would change sentences.
- **Sentences of a fact can differ from `readPredicate(fact.statement)`** now, for `eqangle` with positions. Tests that compare the two use points at `Vec2.zero`, where no spelling can be preferred.
- **The square of a perpendicular mark** opens towards the farther end of each segment from the crossing, and towards the first-named end on a tie.
- **On a phone the marks are behind the sheet's scrim** until stage 3 removes the modal route.
- Running `flutter test` while editing `lib/` reads the edited tree: the baseline's VM run overlapped the first edits to `fact_naming.dart`. It passed, and the count is the baseline's.

# Intent: the stated radius appears with the prover

Author: SLevantis, drafted with Claude · Status: draft 2026-12-30, **waiting for acceptance**

## Problem

The Circles menu has two rows that look like one tool twice: "Circle by radius…" and "Circle with stated radius…", each with the subtitle "tap the center". They draw the same circle. They differ in what the prover may know: the first keeps its radius as a floating-point number and tells the prover nothing about its size, the second keeps an exact fraction and states it as a hypothesis.

The prover is experimental and off by default (intent 003), but the second row is always there. With the prover off it offers nothing the first does not, and it does less:

| | Circle by radius… | Circle with stated radius… |
|---|---|---|
| Radius | any positive number, `sqrt(2)` included | an integer, a decimal or a fraction; `sqrt(2)` is taken as Cancel, with no message |
| Geometries | Euclidean, hyperbolic, elliptic | Euclidean only |

With the prover on both are needed, and nothing in the menu says which is which.

## Proposed outcome

1. **With the prover off, the app offers one circle of a typed radius**, "Circle by radius…". The stated one is not in the Circles menu, `G ⇧ R` does nothing, and the cheat sheet does not list it.
2. **With the prover on, both are offered, and the second says what it is for**: its subtitle becomes "exact value, usable in proofs; tap the center".
3. **The menu, the shortcut and the cheat sheet follow the setting at once**, with no restart.
4. **A document is never affected.** A circle with a stated radius opens, draws, drags and saves the same whether the prover is on or off.

**Not in this intent**

- Removing either tool, or merging them. DECISIONS §"The constants stack's verdict" keeps them two so that what a document states does not depend on how a number was typed, and that stands.
- The other three stated-value tools: line at a stated angle, compass scaled by a stated ratio, Apollonius circle with a stated ratio. None is a near-copy of another menu row, so each is of use without the prover.
- Turning an existing circle by radius into a stated one. A circle drawn before the prover was switched on still tells it nothing about its size, as today.
- Exact square roots as stated values.

## Affected users and systems

- Everyone who opens the Circles menu; those who use the prover gain only the subtitle.
- `lib/presentation/panels/toolbar.dart`, `lib/presentation/shortcuts/` (the table, its resolver's caller and the cheat sheet), and `lib/main.dart`, which runs the action.
- `experimentalProverProvider`, which is read and not changed, except as the first open question decides.
- The toolbar, shortcut and cheat sheet tests that expect the row with the prover off.
- `docs/DECISIONS.md`, §"The constants stack's verdict": the two tools still sit side by side, but only while the prover is on.

## Constraints

- `lib/domain/` and the save format are not changed.
- One setting decides all three places, so the menu, the shortcut and the cheat sheet cannot disagree.
- With the prover on, a hyperbolic or elliptic document still shows the row disabled, with its reason.
- Wide and phone layouts behave the same.

## Acceptance fixtures

- A fresh app: the Circles menu has "Circle by radius…" and no "Circle with stated radius…"; `G ⇧ R` opens no dialog; the cheat sheet has no such line.
- The prover switched on: the row is there with its new subtitle, and `G ⇧ R` asks for the radius. Switched off again: all of it is gone.
- A document holding a circle with stated radius 5/2, opened with the prover off: it draws, its centre drags, and saving it gives back the same file.

## Open questions, to answer at acceptance

- **What if the tool is in hand when the prover is switched off?** Proposed: it is put down, as intent 003 closes the question draft. Circles already drawn stay.
- **Does `G ⇧ R` say anything while the prover is off?** Proposed: no. Intent 003 wants a new user to see no trace of the prover, and an unassigned chord is silent today.

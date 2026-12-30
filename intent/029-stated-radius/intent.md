# Intent: the two circles of a typed radius say how they differ

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-30 (express, no spec or plan)

## Problem

The Circles menu has two rows that look like one tool twice: "Circle by radius…" and "Circle with stated radius…", each with the subtitle "tap the center". They draw the same circle. The first takes any positive number, `sqrt(2)` included, and tells the prover nothing about its size; the second takes an exact fraction and states it as a hypothesis. Nothing in the menu says so.

## Proposed outcome

- "Circle by radius…" reads "any size, e.g. sqrt(2); tap the center".
- "Circle with stated radius…" reads "exact value, usable in proofs; tap the center".
- Nothing else changes: both rows are always there, and so are `⇧ C` and `G ⇧ R`.

## Dropped: offering the stated radius only while the prover is on

The first draft said that, and was accepted. It does not work, because the prover is on exactly while its panel is open (intent 007). On a phone the panel is a sheet, and dismissing it to reach the Circles menu turns the prover off, so the tool could not be reached. On a wide screen the tool would come and go with the panel. Separating "enabled" from "open" would undo intent 007 for the sake of one menu row.

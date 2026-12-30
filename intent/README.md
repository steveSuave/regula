# Intents

One folder per change, following Anthropic's AI-native SDLC playbook: `intent.md` (what is asked for), then `spec.md` (what was decided), then `plan.md` (how it is built and proved, and how far it has got). The user accepts an intent before its spec is written, and approves a plan before code.

| # | Intent | Status | Depends on |
|---|---|---|---|
| 001 | [Docs follow the intent → spec → plan method](001-docs-method/intent.md) | done 2026-11-23; [spec](001-docs-method/spec.md), [plan](001-docs-method/plan.md) | — |
| 002 | [regula2 becomes regula again](002-fold-into-regula/intent.md) | done 2026-11-23; [spec](002-fold-into-regula/spec.md), [plan](002-fold-into-regula/plan.md) | 001 |
| 003 | [Prover is experimental, off by default](003-prover-flag/intent.md) | done 2026-11-23 (toggle moved by 006); [spec](003-prover-flag/spec.md), [plan](003-prover-flag/plan.md) | 002 (so it ships to the final URL) |
| 004 | [Stereometry](004-stereometry/intent.md) | done 2026-12-23; milestone 1 (3D view and camera) done 2026-11-24: [spec](004-stereometry/m1-camera/spec.md), [plan](004-stereometry/m1-camera/plan.md); milestone 2 (space kernel, points, lines, planes, the active plane) done 2026-11-24: [spec](004-stereometry/m2-space-kernel/spec.md), [plan](004-stereometry/m2-space-kernel/plan.md); milestone 3 (solids, cross-sections, dashed hidden edges) done 2026-11-25: [spec](004-stereometry/m3-solids/spec.md), [plan](004-stereometry/m3-solids/plan.md); milestone 4 (measurements: angles, distances, area and volume in space) done 2026-11-29: [spec](004-stereometry/m4-measurements/spec.md), [plan](004-stereometry/m4-measurements/plan.md); milestone 5 (spheres, cones, cylinders) done 2026-12-23: [spec](004-stereometry/m5-round-solids/spec.md), [plan](004-stereometry/m5-round-solids/plan.md) | 001; after 003 |
| 005 | [CI is green again on Flutter stable](005-toolchain-3-50/intent.md) | part 1 done (workflows pinned to Flutter 3.47.2); part 2 (upgrade to Flutter 3.50 and `material_ui`): done and merged 2026-11-23 (Flutter 3.50.1, `material_ui`); [spec](005-toolchain-3-50/spec.md), [plan](005-toolchain-3-50/plan.md) | — |
| 006 | [The prover toggle moves to the geometry menu](006-prover-toggle-geometry-menu/intent.md) | done 2026-11-24 (express); [spec](006-prover-toggle-geometry-menu/spec.md), [plan](006-prover-toggle-geometry-menu/plan.md) | 003 |
| 007 | [The geometry menu's Prover item opens the prover](007-prover-toggle-opens-panel/intent.md) | done 2026-11-24 (express); [spec](007-prover-toggle-opens-panel/spec.md), [plan](007-prover-toggle-opens-panel/plan.md) | 006 |
| 008 | [Styling is continuous, and the colour is anyone's choice](008-continuous-styling/intent.md) | done 2026-12-23; [spec](008-continuous-styling/spec.md), [plan](008-continuous-styling/plan.md) | — |
| 009 | [The 3D controls are where you look for them](009-3d-controls/intent.md) | done 2026-12-23; [spec](009-3d-controls/spec.md), [plan](009-3d-controls/plan.md) | 004 |
| 010 | [Hide, Delete and Name Points work on objects of space](010-space-hide-delete/intent.md) | done 2026-12-24; [spec](010-space-hide-delete/spec.md), [plan](010-space-hide-delete/plan.md) | 004 |
| 011 | [A drag carries the same identity with or without a locus](011-drag-identity/intent.md) | spec and plan drafted 2026-12-24, **plan not approved, no code**; [spec](011-drag-identity/spec.md), [plan](011-drag-identity/plan.md) | — |
| 012 | [A construction survives a refresh, and can be sent as a link](012-keep-and-share/intent.md) | built and merged 2026-12-24, both stages; a link through a mail and a chat client, and Safari, still to be looked at; [spec](012-keep-and-share/spec.md), [plan](012-keep-and-share/plan.md) | — |
| 013 | [A circle segment tool](013-circle-segment/intent.md) | done 2026-12-25 (express); [spec](013-circle-segment/spec.md), [plan](013-circle-segment/plan.md) | — |
| 014 | [A proof you can follow on the figure](014-readable-prover/intent.md) | accepted 2026-12-25; [spec](014-readable-prover/spec.md) written, **no plan, no code** | 003, 007 |
| 015 | [A plane cuts a cone and a cylinder](015-round-sections/intent.md) | done 2026-12-25, both stages; [spec](015-round-sections/spec.md), [plan](015-round-sections/plan.md) | 004 |
| 016 | [The style sliders' ranges, and counts on sliders](016-palette-ranges/intent.md) | done 2026-12-25 (express); [spec](016-palette-ranges/spec.md), [plan](016-palette-ranges/plan.md) | 008 |
| 017 | [The measurements a solid geometry problem still asks for](017-space-measurements/intent.md) | done 2026-12-30, three stages (distances, surface area, texts that read space); [spec](017-space-measurements/spec.md), [plan](017-space-measurements/plan.md) | 004 |
| 018 | [The rough edges of working in 3D](018-space-rough-edges/intent.md) | done 2026-12-26, outcomes 1 to 6 in two stages; [spec](018-space-rough-edges/spec.md), [plan](018-space-rough-edges/plan.md) | 004, 010 |
| 019 | [More ways to a sphere, and more that meets one](019-more-spheres/intent.md) | draft 2026-12-25, **waiting for acceptance** | 004 |
| 020 | [A section is something to build on](020-section-edges/intent.md) | done 2026-12-30, three stages (corners and sides by a tap, perimeter, sections in several pieces); [spec](020-section-edges/spec.md), [plan](020-section-edges/plan.md) | 015 |
| 021 | [A plane cuts a solid in two](021-cut-solid/intent.md) | draft 2026-12-25, **waiting for acceptance** | 015; shares a question with 020 |
| 022 | [A point that slides on a sphere](022-point-on-sphere/intent.md) | draft 2026-12-25, **waiting for acceptance**, and for a decision on an invariant | 004 |
| 023 | [A picture behind the construction](023-background-picture/intent.md) | accepted 2026-12-26; [spec](023-background-picture/spec.md) and [plan](023-background-picture/plan.md) written, **plan waiting for approval, no code** | 012 |
| 024 | [A point can be frozen](024-freeze-point/intent.md) | accepted 2026-12-26; [spec](024-freeze-point/spec.md) and [plan](024-freeze-point/plan.md) written, **plan waiting for approval, no code** | — |
| 025 | [A figure works the same wherever it is drawn, and a circle of radius 2 is not a dot](025-far-from-origin/intent.md) | plan approved 2026-12-30; stages 1 (the opening view, typed sizes) and 2 (the drag's measure) done and merged 2026-12-30, **stage 3 (the kernel origin) in progress, steps 8 to 13 of 14 done**; [spec](025-far-from-origin/spec.md), [plan](025-far-from-origin/plan.md) | touches the same traced pass as 011 |
| 026 | [Objects of space can be moved, mirrored and turned](026-space-transforms/intent.md) | draft 2026-12-28, **waiting for acceptance** | 004; proposed after 027 |
| 027 | [A whole figure is transformed at once](027-transform-many/intent.md) | draft 2026-12-28, **waiting for acceptance** | — |
| 028 | [A user can make a tool of their own from a figure](028-user-tools/intent.md) | draft 2026-12-28, **waiting for acceptance** | — |
| 029 | [The two circles of a typed radius say how they differ](029-stated-radius/intent.md) | done 2026-12-30 (express, no spec or plan) | — |

## Where the next session starts

**Intent 025 is in progress** ([plan](025-far-from-origin/plan.md)), its plan approved 2026-12-30. Stages 1 and 2 are merged: an empty sheet opens with the origin in the middle at 50 pixels per unit, a circle or segment made with a typed size brings the view to itself, and a traced drag measures in the figure's own frame, so the tangency figure trades once per trip at 20 and 80 units from the origin as it does at 0. Stage 3's failing tests are written (step 8) and skipped until the origin exists: both reported figures at 839 and 5000 units, and every fixture compared with itself moved by (774, −324), where five of fifteen differ today. Every object carries its construction's kernel origin and every view adds it back (steps 9 to 11); the construction puts the origin near the figure on load and after each command (step 12), and both reported figures are right at 839 and 5000 units. A small figure 800 units from the rest of its document keeps the old error, measured and parked (step 13). The next session starts at the plan's step 14: the gate, the look in Chrome and the merge. At 839 units both figures still misbehave until stage 3.

**Intents 023 and 024 are accepted, and their plans wait for approval** ([023 plan](023-background-picture/plan.md), [024 plan](024-freeze-point/plan.md)). They are independent. 024 is proposed first, since it is much smaller; the next session starts at step 1 of whichever plan is approved.

**Intent 018 closed 2026-12-26** ([plan](018-space-rough-edges/plan.md)). Its Select button and its hidden-point ring have been looked at in Chrome with touch events, not under a finger on a phone.

**Intent 017 is done** ([spec](017-space-measurements/spec.md), [plan](017-space-measurements/plan.md)), merged to `main` 2026-12-30. Lines, planes and a line and a plane within rounding of parallel read their gap, and Distance between lines and planes takes a point, a line or a plane at each tap. Every solid reads its whole and its lateral surface (Surface area, `X A`, and the inspector's "Lateral only"). Texts read space: `dist`, `len`, `angle`, `area` and `perimeter` off the sheet, `dist` on lines and planes, and `volume`, `surface`, `lateral`.

**Intent 020 is done** ([spec](020-section-edges/spec.md), [plan](020-section-edges/plan.md)), merged to `main` 2026-12-30 in three stages. A tap with a tool takes a corner of a section as a point and a straight side as a segment, each named by where it is on the solid (`SectionCornerName`, which intent 021 reuses); the Distance tool and `perimeter` read a section's perimeter, a conic's arc by integration; and a section of a solid that is not convex is all of its pieces, drawn, picked and measured as one. Looked at in headless Chrome with mouse and touch events, not under a finger on a phone: at a phone's size a fitted figure is small enough that a finger's reach finds an edge before the inside of a piece. No intent is in progress.

**Intents 019 to 022 and 026 are drafts, and each waits for the user** to accept, correct or drop it. With 017 they are what intents 004 and 015 left for later in 3D. Each ends with its open questions; a spec follows acceptance. They are independent, except that 020 and 021 both have to name a section's corners.

**Intents 026, 027 and 028 are drafts from 2026-12-28, and wait for the user**, who wants to go through their details in a later session: transforms for objects of space (026), transforms of a polygon or a selection in one go (027, proposed before 026), and tools a user makes from a figure (028). Each ends with its open questions.

**Intent 014 has a spec and no plan** ([intent](014-readable-prover/intent.md), [spec](014-readable-prover/spec.md)): the prover's statements drawn on the figure, a shorter list, and proofs that can be walked. It waits for the user to decide to build it; the first step then is `plan.md`, for approval.

**Intent 012 is built and merged** ([intent](012-keep-and-share/intent.md), [spec](012-keep-and-share/spec.md), [plan](012-keep-and-share/plan.md)): a tab keeps its construction, and File > Copy link sends one. Looked at in Chrome and Firefox. Left, and both need a person: send one link through a mail and a chat client, and look at Safari.

**Intent 011 has a spec and a plan, and the plan waits for approval** ([intent](011-drag-identity/intent.md), [spec](011-drag-identity/spec.md), [plan](011-drag-identity/plan.md)): what identity a drag carries from frame to frame, with or without a locus. No code is written. The spec answers the intent's three questions itself, so the user confirms or changes those with the plan. The next session starts at the plan's step 1 once it is approved. Intent 010 closed 2026-12-24. Two fixes shipped the same day outside an intent, both recorded in DECISIONS: a locus is cut where its point passes through infinity (`3e45f9e1`), and a coasting slot does not hold the drag anchor (`ba735af0`).

## Candidates for the next intent

Not an intent yet: it needs an `intent.md` accepted before a spec. What intent 004 left for later in 3D became intents 017 to 022 on 2026-12-25.

| Candidate | What exists today |
|---|---|
| **More styling**, left out of intent 008 | Line patterns (dotted, dash-dot); a style for new objects; separate outline, fill and label colours; the size of equal marks, and marks on angles; point shapes |
| **Three rough edges of 3D**, left out of intent 018 | A dihedral angle's marker can stand far from both planes; values that share a place are printed on top of each other; a plane's patch cannot be sized (this one may touch the save format) |

## Parked

Open items from the old checklist that are not intents yet. Each becomes an intent when its trigger fires, and not before.

| Item | Trigger |
|---|---|
| Android emulator smoke; iOS simulator smoke and `flutter build ios` | An AVD with a system image, and a complete Xcode install with CocoaPods, exist on the machine. Milestone 1 of intent 004 wanted them and found neither (2026-11-24); its touch evidence is a headless Chrome run |
| The Newclid comparison (old Phase 176) | Newclid ships past 3.0.1, or fixes either crash class (`LengthEquationPredicate is not implemented`; the pydantic error on degenerate `simtri`). Check with `pip index versions newclid` |
| Prover carries (old Phase 186): the re-glance on old `entails`-based zeros; `regular_hexagon#2`'s quiescence asterisk | The prover comes back out from behind intent 003's flag |
| Heights in the numeric probe: `MutableRoots` moves free points in their planes and glued points along their hosts, and leaves heights as they are | The prover takes objects of space, or the probe is caught calling two points of space the same when they are not |
| A small figure far from the rest of its document: one kernel origin cannot be near both, so a figure 8 units across with other points 800 units away loses a right angle's square and mis-trades a tangency as it did before intent 025 (measured in its plan, step 13). The repair is in the line–conic solver, or an origin per part | A report of a real document where it shows. At 100 units apart nothing is lost |

Dropped: hand-written SVG export (a stretch item since V1 Phase 19).

The full text of each item is in `docs/archive/TODO-final.md`.

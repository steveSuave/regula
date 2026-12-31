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
| 012 | [A construction survives a refresh, and can be sent as a link](012-keep-and-share/intent.md) | done 2026-12-24, both stages (closed by the user 2026-12-30); [spec](012-keep-and-share/spec.md), [plan](012-keep-and-share/plan.md) | — |
| 013 | [A circle segment tool](013-circle-segment/intent.md) | done 2026-12-25 (express); [spec](013-circle-segment/spec.md), [plan](013-circle-segment/plan.md) | — |
| 014 | [A proof you can follow on the figure](014-readable-prover/intent.md) | done 2026-12-31, all three stages; [spec](014-readable-prover/spec.md), [plan](014-readable-prover/plan.md) | 003, 007 |
| 015 | [A plane cuts a cone and a cylinder](015-round-sections/intent.md) | done 2026-12-25, both stages; [spec](015-round-sections/spec.md), [plan](015-round-sections/plan.md) | 004 |
| 016 | [The style sliders' ranges, and counts on sliders](016-palette-ranges/intent.md) | done 2026-12-25 (express); [spec](016-palette-ranges/spec.md), [plan](016-palette-ranges/plan.md) | 008 |
| 017 | [The measurements a solid geometry problem still asks for](017-space-measurements/intent.md) | done 2026-12-30, three stages (distances, surface area, texts that read space); [spec](017-space-measurements/spec.md), [plan](017-space-measurements/plan.md) | 004 |
| 018 | [The rough edges of working in 3D](018-space-rough-edges/intent.md) | done 2026-12-26, outcomes 1 to 6 in two stages; [spec](018-space-rough-edges/spec.md), [plan](018-space-rough-edges/plan.md) | 004, 010 |
| 019 | [More ways to a sphere, and more that meets one](019-more-spheres/intent.md) | draft 2026-12-25, **waiting for acceptance** | 004 |
| 020 | [A section is something to build on](020-section-edges/intent.md) | done 2026-12-30, three stages (corners and sides by a tap, perimeter, sections in several pieces); [spec](020-section-edges/spec.md), [plan](020-section-edges/plan.md) | 015 |
| 021 | [A plane cuts a solid in two](021-cut-solid/intent.md) | accepted 2026-12-31; [spec](021-cut-solid/spec.md) and [plan](021-cut-solid/plan.md) written, **plan waiting for approval, no code** | 015, 020 |
| 022 | [A point that slides on a sphere](022-point-on-sphere/intent.md) | draft 2026-12-25, **waiting for acceptance**, and for a decision on an invariant | 004 |
| 023 | [A picture behind the construction](023-background-picture/intent.md) | accepted 2026-12-26; [spec](023-background-picture/spec.md) and [plan](023-background-picture/plan.md) written, **plan waiting for approval, no code** | 012 |
| 024 | [A point can be frozen](024-freeze-point/intent.md) | accepted 2026-12-26; [spec](024-freeze-point/spec.md) and [plan](024-freeze-point/plan.md) written, **plan waiting for approval, no code** | — |
| 025 | [A figure works the same wherever it is drawn, and a circle of radius 2 is not a dot](025-far-from-origin/intent.md) | **done**, merged to `main` 2026-12-30 in three stages: the opening view and typed sizes, the drag's measure, the kernel origin; [spec](025-far-from-origin/spec.md), [plan](025-far-from-origin/plan.md) | touches the same traced pass as 011 |
| 026 | [Objects of space can be moved, mirrored and turned](026-space-transforms/intent.md) | done 2026-12-31, five stages (a refusal in place of a stray point; translate, reflect in a point and dilate in space; reflect in a plane; rotate about a line; circles, cones and cylinders); [spec](026-space-transforms/spec.md), [plan](026-space-transforms/plan.md) | 004, 027 |
| 027 | [A whole figure is transformed at once](027-transform-many/intent.md) | done 2026-12-31, both stages (the image of a figure and a polygon by a tap; the selection as a figure); [spec](027-transform-many/spec.md), [plan](027-transform-many/plan.md) | — |
| 028 | [A user can make a tool of their own from a figure](028-user-tools/intent.md) | draft 2026-12-28, **waiting for acceptance** | — |
| 029 | [The two circles of a typed radius say how they differ](029-stated-radius/intent.md) | done 2026-12-30 (express, no spec or plan) | — |

## Where the next session starts

**Intent 025 is done** ([spec](025-far-from-origin/spec.md), [plan](025-far-from-origin/plan.md)), merged to `main` 2026-12-30 in three stages. An empty sheet opens with the origin in the middle at 50 pixels per unit, and a circle or segment made with a typed size brings the view to itself. A traced drag measures in the figure's own frame. And the kernel computes every figure beside an origin of its own (DECISIONS §"Kernel values are relative to an origin near the figure"): the construction puts it near the figure when a document loads and after each command, positions, files and displayed numbers stay the world's, and both reported figures are right at 839 and 5000 units from the world origin, where they failed on half their trips. Looked at in headless Chrome with the mouse, both figures where they were reported; not with touch. One limit is parked below: a small figure far from the rest of its document.

**Intent 014 is done** ([spec](014-readable-prover/spec.md), [plan](014-readable-prover/plan.md)), merged to `main` in three stages, the last on 2026-12-31. Reading a row or a step draws the statement on the figure, its two sides in two colours that the sentence carries too, and an angle sentence is true by size (DECISIONS §"A statement being read is drawn on the figure"). The list folds away what the construction already says and what is listed under other names, and opens on the results that took the most steps (DECISIONS §"Obvious is display, and the list opens on what took the most steps"). A proof is walked a step at a time by buttons or the `.` and `,` keys, its reasons in words, the cited steps faint behind the one being read; on a phone the proof is a sheet over the canvas with no scrim, and shrinks to a strip so the figure can be handled while it is read (DECISIONS §"A proof is walked, and its reasons are sentences"). Looked at in headless Chrome with a mouse in both themes, at phone size with touch events and in a narrow window with a mouse; not under a finger on a phone, and not with a tilted camera. The canvas now repaints continuously while a proof is open, unmeasured on a slow phone.

**Intent 021 is next** ([intent](021-cut-solid/intent.md), [spec](021-cut-solid/spec.md), [plan](021-cut-solid/plan.md)): accepted 2026-12-31, on branch `intent-021-cut-solid`. The plan waits for approval together with the spec's seven decisions; the next session starts at its step 1 once it is approved.

**Intents 023 and 024 are accepted, and their plans wait for approval** ([023 plan](023-background-picture/plan.md), [024 plan](024-freeze-point/plan.md)). They are independent. **The user put them last in line on 2026-12-31**: they follow the other open intents.

**Intent 018 closed 2026-12-26** ([plan](018-space-rough-edges/plan.md)). Its Select button and its hidden-point ring have been looked at in Chrome with touch events, not under a finger on a phone.

**Intent 017 is done** ([spec](017-space-measurements/spec.md), [plan](017-space-measurements/plan.md)), merged to `main` 2026-12-30. Lines, planes and a line and a plane within rounding of parallel read their gap, and Distance between lines and planes takes a point, a line or a plane at each tap. Every solid reads its whole and its lateral surface (Surface area, `X A`, and the inspector's "Lateral only"). Texts read space: `dist`, `len`, `angle`, `area` and `perimeter` off the sheet, `dist` on lines and planes, and `volume`, `surface`, `lateral`.

**Intent 020 is done** ([spec](020-section-edges/spec.md), [plan](020-section-edges/plan.md)), merged to `main` 2026-12-30 in three stages. A tap with a tool takes a corner of a section as a point and a straight side as a segment, each named by where it is on the solid (`SectionCornerName`, which intent 021 reuses); the Distance tool and `perimeter` read a section's perimeter, a conic's arc by integration; and a section of a solid that is not convex is all of its pieces, drawn, picked and measured as one. Looked at in headless Chrome with mouse and touch events, not under a finger on a phone: at a phone's size a fitted figure is small enough that a finger's reach finds an edge before the inside of a piece. No intent is in progress.

**Intents 019 and 022 are drafts, and each waits for the user** to accept, correct or drop it (021 was accepted 2026-12-31; 020 is done). With 017 they are what intents 004 and 015 left for later in 3D. Each ends with its open questions; a spec follows acceptance. They are independent, except that 020 and 021 both have to name a section's corners.

**Intent 027 is done** ([spec](027-transform-many/spec.md), [plan](027-transform-many/plan.md)), merged to `main` 2026-12-31 in two stages. A polygon is transformed by a tap; a transform picked with a selection takes it as its figure, says so in a chip, builds the whole image in one command and leaves it selected. Bisectors, radius circles and, inside a figure, parallels, perpendiculars and tangents have images, and a point the transform holds in place is its own image (DECISIONS §"The image of a figure is built from the images of its points", §"A transform picked with a selection acts on the selection"). Looked at in headless Chrome with a mouse and, at phone size, with touch events; not under a finger on a phone, not with a figure in a plane of space, and not in the dark theme. No intent is in progress.

**Intent 026 is done** ([spec](026-space-transforms/spec.md), [plan](026-space-transforms/plan.md)), merged to `main` 2026-12-31 in five stages. Translate, Reflect in a point and Dilate take whatever is tapped or selected, in a plane or in space: points, lines, polygons, planes, spheres, pyramids, prisms, cones and cylinders. Reflect in a plane (`X F`) and Rotate about a line (`X W`) are in the Space menu. What is drawn in a plane (a circle, an arc, a conic, a bisector, a planar angle) is carried into the image of its plane (DECISIONS §"A transform of space images a figure of space"). Reflect in a line and Rotate about a point stay in the active plane and name their twins when they refuse a solid. The plan's last section lists what was left and what was not looked at; nothing was tried under a finger.

**Intent 028 is a draft from 2026-12-28, and waits for the user**: tools a user makes from a figure. It ends with its open questions.

**Intent 012 is done** ([intent](012-keep-and-share/intent.md), [spec](012-keep-and-share/spec.md), [plan](012-keep-and-share/plan.md)): a tab keeps its construction, and File > Copy link sends one. Looked at in Chrome and Firefox. A link through a mail and a chat client, and Safari, were not looked at; the user closed the intent without them on 2026-12-30.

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

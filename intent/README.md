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
| 015 | [A plane cuts a cone and a cylinder](015-round-sections/intent.md) | **in progress** on `intent-015-round-sections`: steps 1 to 3 of 9 done 2026-12-25; [spec](015-round-sections/spec.md), [plan](015-round-sections/plan.md) | 004 |

## Where the next session starts

**Intent 015 is being built** ([intent](015-round-sections/intent.md), [spec](015-round-sections/spec.md), [plan](015-round-sections/plan.md)): the plane section of a cone and a cylinder, and a line's meet with either. The section exists, is saved and takes glued points, but nothing draws it properly or makes one yet. The next session starts at the plan's step 4, on the branch `intent-015-round-sections`.

**Intent 014 has a spec and no plan** ([intent](014-readable-prover/intent.md), [spec](014-readable-prover/spec.md)): the prover's statements drawn on the figure, a shorter list, and proofs that can be walked. It waits for the user to decide to build it; the first step then is `plan.md`, for approval.

**Intent 012 is built and merged** ([intent](012-keep-and-share/intent.md), [spec](012-keep-and-share/spec.md), [plan](012-keep-and-share/plan.md)): a tab keeps its construction, and File > Copy link sends one. Looked at in Chrome and Firefox. Left, and both need a person: send one link through a mail and a chat client, and look at Safari.

**Intent 011 has a spec and a plan, and the plan waits for approval** ([intent](011-drag-identity/intent.md), [spec](011-drag-identity/spec.md), [plan](011-drag-identity/plan.md)): what identity a drag carries from frame to frame, with or without a locus. No code is written. The spec answers the intent's three questions itself, so the user confirms or changes those with the plan. The next session starts at the plan's step 1 once it is approved. Intent 010 closed 2026-12-24. Two fixes shipped the same day outside an intent, both recorded in DECISIONS: a locus is cut where its point passes through infinity (`3e45f9e1`), and a coasting slot does not hold the drag anchor (`ba735af0`). The candidates below are still open.

## Candidates for the next intent

What intent 004 left for later. None is an intent yet: each needs an `intent.md` accepted before a spec. The full list, with the reasons each waited, is under "Not in this milestone" and "Still open" in the [milestone 5 spec](004-stereometry/m5-round-solids/spec.md).

| Candidate | What exists today |
|---|---|
| **The plane section of a cone or a cylinder**, and a line's meet with either (now intent 015) | The Section tool refuses both solids with "A plane cannot cut a cone or a cylinder yet" (`ScopeRefusal.noRoundSection`). The section is a piece of a conic closed by chords where the plane leaves through an end. `DiscSolidShape.span` already gives a line's stretch inside either solid |
| **Surface area**: a sphere's, a cone's and a cylinder's lateral and total, and the polyhedra's | Area reads one face of a polyhedron, or a circle. Nothing reads a whole surface |
| **More spheres**: through four points, on a diameter, of a stated radius, inscribed and circumscribed; the tangent plane at a point; sphere ∩ sphere | A sphere is a centre and a point on it |
| **A point glued to a sphere's surface** | Not possible: it is two stored numbers, and the invariant names three kinds, each one real. Needs a decision before a spec |
| **The delete dialog lists scaffolding** | Deleting a solid that was worked in, by a tap or the Delete key, can ask about a face's plane or an adapter: real dependents, but objects the user never made and the object tree does not list (`confirmCascadeDelete`) |
| **More styling**, left out of intent 008 | Line patterns (dotted, dash-dot); a style for new objects; separate outline, fill and label colours; the size of equal marks, and marks on angles; point shapes |
| **Smaller carries**: a base for a cone or cylinder through a point that lies in the active plane only by construction; the lift chip counting a cone whose base's centre was lifted; labels that land on each other (a volume on a centre); a section in more than one loop; a size control for a plane's patch | Each is recorded in the milestone plans' progress notes |

## Parked

Open items from the old checklist that are not intents yet. Each becomes an intent when its trigger fires, and not before.

| Item | Trigger |
|---|---|
| Android emulator smoke; iOS simulator smoke and `flutter build ios` | An AVD with a system image, and a complete Xcode install with CocoaPods, exist on the machine. Milestone 1 of intent 004 wanted them and found neither (2026-11-24); its touch evidence is a headless Chrome run |
| The Newclid comparison (old Phase 176) | Newclid ships past 3.0.1, or fixes either crash class (`LengthEquationPredicate is not implemented`; the pydantic error on degenerate `simtri`). Check with `pip index versions newclid` |
| Prover carries (old Phase 186): the re-glance on old `entails`-based zeros; `regular_hexagon#2`'s quiescence asterisk | The prover comes back out from behind intent 003's flag |

Dropped: hand-written SVG export (a stretch item since V1 Phase 19).

The full text of each item is in `docs/archive/TODO-final.md`.

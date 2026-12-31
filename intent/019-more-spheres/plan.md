# Plan: more ways to a sphere, and more that meets one

Written 2026-12-31 from [spec](spec.md) · Status: approved 2026-12-31, with the spec's five decisions as recommended; done 2027-01-01, all three stages · Branch: `intent-019-more-spheres`

Three stages. Each ends green on the full gate, with a look, and merges to `main`, which deploys it.

- **Stage A — spheres, their centre, tangent planes, two spheres.**
- **Stage B — a circle's meets with a sphere and a plane.**
- **Stage C — around and inside a solid.**

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/domain/construction/objects/geo_sphere.dart`, new; `sphere.dart` | The family; `Sphere` in it | A |
| `lib/domain/projective/space/sphere3.dart` | Through four points; two spheres' plane and circle from the smaller | A |
| `lib/domain/projective/space/pivoted_solve.dart`, new | The solve on the best equations, and the distance of the rest | A, C |
| `objects/four_point_sphere.dart`, `diameter_sphere.dart`, `fixed_radius_sphere.dart`, `sphere_center.dart`, `sphere_tangent_plane.dart`, `sphere_meet_plane.dart`, `sphere_meet_circle.dart`, new | The kinds | A |
| `objects/plane_trace_line.dart`, new | The trace of a plane in another | B |
| `objects/circumscribed_sphere.dart`, `inscribed_sphere.dart`, new | The kinds | C |
| `objects/sphere_section_circle.dart`, `line_sphere_intersection_point.dart` | Take any `GeoSphere` | A |
| `lib/domain/construction/space_incidence.dart` | `onSphere`; the touch point in its plane | A, C |
| `lib/domain/tools/sphere_tool.dart`, `midpoint_tool.dart`, `intersection_tool.dart`, `solid_cut.dart`, `section_tool.dart`, `tool.dart`; `tangent_plane_tool.dart`, `solid_sphere_tool.dart`, new | The tools; new refusals | A, B, C |
| `lib/domain/tools/transform_images.dart`, `transform_equivalence.dart` | Images of the new spheres | A, C |
| `lib/application/persistence/construction_codec.dart` | The new types | A, B, C |
| `geometry_painter.dart`, `fit_viewport.dart`, `hiders.dart`, `geometry_canvas.dart` | Large spheres; a hidden plane that is active; the tap on the circle; a typed size | A |
| `toolbar.dart`, `main.dart`, `shortcut_table.dart`, `active_plane_chip.dart`, `object_kind_label.dart`, `object_tree_panel.dart`, `attributes_inspector.dart` | Entries, keys, sentences, names | A, B, C |
| `README.md`, `docs/DECISIONS.md`, `intent/README.md` | The feature; a section of its own; status | A, B, C |

## Order of work

**Stage A**

1. **The family.** Begin by reading every place that names `Sphere`, `SphereShape` or a sphere's `centre` and `through`, and write here which mean the family. Then `GeoSphere`. No behaviour changes: the existing suites pass unedited and no golden moves.
2. **The kernel.** The pivoted solve, a sphere through four points, two spheres' plane and circle. Tests: 1,000 random spheres recovered from four of their points; exactly coplanar gives none, 1e-6 off gives a large one through all four; the meet symmetric in its two spheres; two of radius r at distance r give r√3⁄2 halfway; radii of 1 and 1e9 against exact values; touching, nested, apart and concentric pairs.
3. **The kinds, saved.** Four points, diameter, typed radius, centre. Tests: each through a drag, undefined and back; round trip; an older reader's refusal is the unknown type; a bad radius is a format error; each cut by a plane, met by a line, measured.
4. **Tangent plane and two spheres.** With `onSphere` and the codec. Tests: every source of `onSphere`, and a point that only happens to be on the sphere refused; the plane's distance to the centre equal to the radius through a drag; the circle lost and found with a point glued to it and a line's meet with it; at command level, not only at the object.
5. **The tools and images.** Tests: taps in either order; the same object twice refused, with the two spheres in either order; undo in one step; the Midpoint tool on each kind of sphere; each transform of space on each kind.
6. **The canvas.** The menu, keys, sentences, the tap that activates the circle's plane, the hidden active plane, the typed size, the three large-sphere readers. Tests at 1280×800 with a mouse and 400×800 by touch; Fit and the dashes of a cube beside a sphere of radius 1e6; a browser case for the large outline and tint. New golden `more_spheres_light`; no other moves.
7. **Stage A closes.** Fixture `test/space_fixtures/more_spheres.rgl`, README, DECISIONS, the look, the gate, merge.

**Stage B**

8. **`PlaneTraceLine`.** Tests: against `PlaneIntersectionLine` on random planes; onto the base plane, with the figure far from the origin (the kernel origin's rule); parallel and equal planes; the round trip.
9. **The Intersection tool's two arms**, and Section showing a hidden cut. Tests: the nearer meet, then the other, then nothing; the tap read while another plane is active, and with the plane edge-on; a scaffold reused and not doubled; a circle in the tapped plane, and a section circle of the tapped sphere, refused. At session level: dragged until the circle misses and back, each point where it was; undo and redo to the bit.
10. **Stage B closes.** Fixture, README, DECISIONS, the look, the gate, merge.

**Stage C**

11. **The solve over a solid.** Tests: the harness's families in Dart, at its bound; every acceptance fixture of the intent; a corner moved by 1e-9 has none; a dented prism, a flat solid, a skew pyramid.
12. **The two kinds, their tool and images.** Tests: a random tetrahedron keeps both through a drag of a corner; a box dragged to a cube and past gains and loses the inner one; a part of a solid; a tap through the outer sphere; the refusals; a cube's image brings its spheres; a round trip.
13. **Stage C closes.** Fixtures `cube_spheres.rgl` and `tetrahedron_spheres.rgl` against the closed forms, README, DECISIONS, the look, the gate, merge; status and candidates in `intent/README.md`.

One commit a step, or two where a step has a domain and a presentation half.

## Risks

| Risk | What is done about it |
|---|---|
| A switch that knows `Sphere` misses a new kind in silence | Step 1's list, and one test that runs every kind through every reader of a round solid |
| True figures fall outside the tolerance after a long chain of steps | Step 11 builds its solids with the real tools and through transforms, saves and reloads, and records the worst here |
| A hidden active plane draws where nothing was drawn before | Asked only of the plane that is active; goldens |
| Two spheres' circle turns under a glued point | Measured in step 4 and written here; the axes are not changed unless it is worse than a plane perpendicular to a line |
| Intersection grows more arms than it can say clearly | The sphere, circle and plane arms move out of `onInput` into one function per pair |

## Proof

- **The gate** at the end of each step: analyze, the VM suite, the browser suite; goldens and the wasm build at the end of each stage.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty.
- **The look**, release build, headless Chrome, 1280 with a mouse and 400×800 with touch: four points and one dragged through the plane of the others; two spheres pulled apart and back, with a point on their circle; a tangent plane; a circle through a sphere and a plane; a cube and a tetrahedron with both spheres; an orbit. What was not seen is written down.

## Progress and gotchas

- **Before the plan**: the harness refused very flat pyramids (4e-9 of the extent) until its Gram–Schmidt was given a second pass. The Dart needs the same.
- **Baseline** (2026-12-31, before any code): analyze clean, 5,995 VM tests, 52 browser tests.
- **Step 1, done.** `GeoSphere` is the family, read off one `sphere3`; `Sphere` keeps its name and file type. Every site that named `Sphere`:
  - now the family: `SphereSectionCircle.sphere`, `LineSphereIntersectionPoint.sphere`, the codec's two typed parents, `newSolidCut`, the Intersection tool's line meets, the kind labels, the inspector's end-face switch;
  - still the one kind: `SphereTool`, `transform_images.dart` (two places), `transform_equivalence.dart`, the codec's own arm. The images need an arm for each new kind (step 5);
  - by shape, so nothing to change: the painter, Fit, the hiders, the outline, the round parts.
- **Step 2, done.** `pivotedSolve`, `Sphere3.throughPoints`, `Sphere3.meetSphere`.
- **Steps 3 and 4, done**, in one commit: the tangent plane and the centre both lean on `space_incidence.dart`. Seven kinds, `onSphere`, the codec, the labels, and `buildMoreSpheres` in the round-trip sweep.
  - `SphereCenter` had to be named in `_needsNoSheet`: the reader refused the document the app had written. Its own tests could not show that; the sweep did.
  - The circle's axes come from its plane's normal alone. When one centre passes 1 unit from the vertical over the other, a tenth of a unit of the hand moves a point glued to a circle of radius 43 by about 4. A plane perpendicular to a line turns the same way.
- **Step 5, done.** Three sphere tools beside `SphereTool`, `TangentPlaneTool`, the Midpoint tool on a sphere, Intersection on two spheres, and images of the three new kinds.
  - One new refusal, `notOnSphere`, serves a point that is not on the sphere and a tap on its bare surface: both need the same sentence.
  - The circle two spheres meet in can be deleted and its hidden plane stay. The tool finds that plane again and puts the circle back on it.
  - **Beyond the plan**: a point tool whose whole product exists already now says so (`alreadyThere`) and no longer "This tool cannot use that". One line in `MultiPointTool`, said in the 3D view only.
  - Three tests of intent 018 used two spheres as the pair Intersection cannot combine. They use a sphere and a cone now.
- **Step 6, done.** Four entries and their keys, the typed size, the tap that makes two spheres' plane the active one, a hidden plane drawn while it is active, and very large spheres.
  - **A fourth reader of a large sphere, missed by the spec**: the ink a tap and a halo measure against (`screen_figure.dart`) was a polygon of at most 240 sides, 86 pixels off the outline at a radius of a million. It is the visible arc now, the one that is drawn (`visibleRim`).
  - **The hidden-ink margin departs from the spec's words.** The depth of the surface over the canvas is still 45 times the canvas where the outline of a sphere of 1e6 crosses it. A sphere past the threshold counts as deep as the canvas is wide.
  - The outline of a sphere past the threshold is not dashed behind a solid, as a circle's is not.
  - The name of a very large sphere hangs on its surface, off the canvas.
  - The Space menu is taller than a small window now: two older tests had to scroll to their entry.
- **Step 7, done: stage A is closed (2027-01-01).** `test/space_fixtures/more_spheres.rgl` is what `buildMoreSpheres` builds, and is dragged at session level, the two spheres apart and back with the point on their circle where it was.
  - **Looked at** in a release build in headless Chrome, 1280×800 with a mouse and 400×800 with touch events: a sphere by four taps, the refusal and then the tangent plane, and a tap on two spheres' circle (both layouts); a point lifted through the plane of the other three and back, the spheres pulled apart and back, the orbit (mouse only). Dark and light themes. Not looked at: a finger on a phone, the diameter and typed-radius tools in a browser (widget tests only), Fit with a very large sphere among other things.
  - A script that reopens a menu on the phone layout must not scroll the app bar a second time: the tap then lands on another button.
- **After the merge of stage A, CI failed on the browser gate.** On Chrome's software renderer, on the build machine, the tint of a sphere a million pixels wide had an edge smeared over a dozen pixels. No renderer of this Mac shows it (GPU, SwiftShader and CPU were tried, to a radius of 1e9), so the fix rests on the file's own rule and on CI: the filled slice ran to the sphere's centre, and is cut off behind the canvas now. It is the slice large circles of the plane are filled with too. The pixel test now lists what is wrong and not the first pixel only.
- **Stage B, steps 8 to 10, done (2027-01-01).** `PlaneTraceLine`, the two arms of the Intersection tool, the hidden cut that Section shows, `test/space_fixtures/circle_meets.rgl`.
  - **The coincidence probe was wrong in space**, and had been since planes: it moved the free points and recomputed no plane, solid or section, so a point on both the circle and the plane was doubled. Fixed in `recomputeCarriers`.
  - Two planes parallel to rounding have their trace at infinity, by the band intent 017 set. A plane that is the circle's own as the figure stands is refused.
  - `newSolidCut` split: `solidCutCommand` shows a hidden cut, `existingSolidCut` finds one. The Cut tool still leaves a hidden section hidden.
  - **The two meets can come back exchanged** after a drag that takes the ring's centre far off and back. Two circles drawn in the plane do the same on the same path, so it is the planar kernel's and was left alone. A candidate for an intent of its own.
  - **Looked at** in headless Chrome with a mouse and, at phone size, with touch: a circle with a sphere and with a plane, twice each and refused the third time; a circle of the plane with the sphere; the orbit. Not looked at: a drag of the sphere off the circle (session tests only), a finger on a phone.
- **Stage C, steps 11 to 13, done (2027-01-01): the intent is closed.** `Sphere3.insideFaces`, the two kinds, `SolidSphereTool`, `cube_spheres.rgl` and `tetrahedron_spheres.rgl`.
  - `Sphere3.throughPoints` was already the outer sphere's solve, from stage A. The harness's families are in `solid_spheres_test.dart`, at offsets of 0, 100 and a million.
  - A solid whose corners are on both sides of one of its faces is refused before anything is solved: the four side lines of an arrowhead touch one circle, two of them past the dented corner, so a pyramid over that circle's centre would pass the linear test with a sphere that misses two faces.
  - The image of a part and of a solid's sphere share one way to image the solid (`_polyhedronImage`).
  - The CI run of the renderer fix (53047505914) passed the browser gate, on the machine that had shown the smear.
  - **Looked at** in headless Chrome with a mouse and, at phone size, with touch: both entries in the menu, both spheres of a cube by taps through each other, the third tap refused, a corner of a tetrahedron dragged. With the mouse only: a corner of the cube dragged, the orbit. Not looked at: the refusal of a box in a browser (widget tests), a part's spheres, an image, the dark theme, a finger on a phone.
  - **Inside its outer sphere a solid is all dashes**, near edges and far ones alike, because a sphere hides ink as every solid does. That is the rule the spec kept, and it costs the figure its depth. In the candidates of `intent/README.md`.

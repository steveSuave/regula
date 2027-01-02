# regula

A cross-platform (web, Android, iOS) dynamic geometry app built with Flutter.

**Live at <https://stevesuave.github.io/regula/>** — every push to `main` builds
`flutter build web --wasm --release` and publishes it to GitHub Pages.

Construct points, lines, circles, conics and derived objects (intersections,
midpoints, perpendiculars, triangle centers, transforms, loci, macros, …) on an
interactive canvas. Drag a free point and every dependent object updates
instantly: the construction is a DAG in which free points are the only mutable
roots and everything else recomputes from its parents. Every user action is a
reversible command, so the whole history undoes and redoes.

It is for people who teach, learn or explore geometry: students, teachers, and
people setting up olympiad-style problems. They expect the figure to move
continuously when they drag, to be able to explain itself, and to run where they
already are, in a browser tab or on a phone.

## The kernel

The kernel computes in **homogeneous coordinates over ℂ, with drags resolved by
analytic continuation** along a path that detours through complex space around
degeneracies — the approach Cinderella established. Intersection points
therefore never jump to the other branch during a drag, and loci stay whole
through their crossings. Under it,

- line ∩ line is *always* exactly one point (possibly at infinity) — a cross product,
- line ∩ conic is *always* exactly two (possibly complex, possibly coincident),
- conic ∩ conic is *always* four, via the pencil `λA + μB`,
- circles become conics through the circular points I = (1, i, 0) and J = (1, −i, 0),
  which also yields Cayley–Klein hyperbolic and elliptic geometry nearly for free,
- being "defined" stops being a property of the construction graph and becomes a
  rendering question: is this value real and finite after projection?

## Features

Construction:

- **Points** — free, derived, and constrained points glued to a line, circle,
  arc, or general conic
- **Lines** — line, segment, ray, perpendicular, parallel, angle and
  perpendicular bisectors, tangents, polar, radical axis
- **Circles** — center + rim point, by diameter, by radius, through three points,
  compass (transferred radius), arc, sector, circle segment, nine-point, inscribed, Apollonius
- **Conics** — through five points, parabola from focus and directrix, ellipse and
  hyperbola from their foci, or from a given eccentricity
- **Intersections** — of any pair of the above, with branch identity preserved
  across drags rather than re-sorted per frame
- **Triangle centers** — circumcenter, incenter, centroid, orthocenter, and the
  circles that go with them
- **Angles** at a vertex or between two lines, including angles of a given size
- **Transformations** — reflection about a line or a point, rotation, translation,
  dilation, applied to points, whole curves and polygons, or to everything
  selected at once; translation, point reflection and dilation also take points
  of space, planes, spheres, pyramids, prisms, cones and cylinders, and carry
  a circle out of its plane; so do reflection in a plane or a face of a solid
  and rotation about any line or edge
- **Polygons and shape macros** — triangle, quadrilateral and regular-polygon presets
- **Loci** — traced by the continuation engine, so they follow their curve through
  crossings instead of stopping at them

Document and workspace:

- **Non-Euclidean documents** — switch the whole construction between Euclidean,
  hyperbolic and elliptic geometry from the geometry menu; the absolute is sized to
  your figure, and the switch is an undoable edit like any other
- **Measurements and live text** — distance, area, slope, and text objects with
  `{…}` expression slots that evaluate against the construction as it moves
  (language reference in `docs/EXPRESSIONS.md`)
- **Full undo/redo** over a reversible command stack; one command per drag gesture
- **Object tree, attributes inspector, and keyboard shortcuts**
- **Styling** — stroke width, dashes, point, label and marker sizes, fill, equal
  marks and decimals on sliders the figure follows; a palette of 30 colours, a full picker and your recent
  ones; a handle on a selected angle that resizes its marker; and **Copy style**,
  which gives one object's look to any others you tap
- **Save/load** to `.rgl` (versioned JSON, with migrations for older documents) and
  **PNG export**
- **3D view** — the 2D | 3D switch on the canvas unlocks the camera, so any
  document can be turned around in space: one finger (or a drag on empty canvas)
  orbits, two fingers pan and zoom, and the views under the switch are oblique, top,
  front and side. **Select**, under them, makes the next drag a selection box.
  Everything else works as before on the tilted figure
- **Points in space** — in the 3D view a selected free point has a handle that
  lifts it off its plane; segments, lines, rays, midpoints and parallels follow
  it, so a pyramid is a base, a lifted apex and the edges between them
- **Planes** — through three points, through a line and a point, perpendicular
  to a line or parallel to another plane; the perpendicular from a point to a
  plane; and the Intersection tool meets a line with a plane and a plane with a
  plane
- **Working inside a plane** — tap a plane to make it active (a chip names it
  and returns to the base plane) and every 2D tool builds in it: circles,
  perpendiculars, bisectors, intersections, with new points belonging to the
  plane and moving with it. An existing point or line can be used there when it
  lies in the plane by construction; two lines of space intersect through a
  plane that holds both, so skew lines never do
- **Solids** — pyramid and prism over a base polygon (tap its corners, the
  first again, then the point it rises to, or anywhere to pull it up by a
  handle), cube and regular tetrahedron from one base edge. A solid's edges are
  ordinary segments, so points can be put on them and slid along; a tap on a
  face makes that face the plane the 2D tools work in
- **Cross-sections** — the Section tool takes a plane and a solid and gives the
  polygon the plane cuts, which follows every drag, says how many sides it has
  and is measured by the Area tool. A solid that is not convex can be cut in
  several pieces: they are one section, each piece drawn and picked, with one
  area and one perimeter
- **A section's corners and sides** — with any tool, tap a corner of a section
  to take it as a point and a straight side to take it as a segment: of a
  polygon, and of a cone's or a cylinder's section too. A corner stays on the
  edge of the solid it was tapped on, and is gone when the plane leaves that
  edge; a side stays in its face while the section changes shape. The Distance
  tool, tapped inside a section polygon or on a round section's curved edge,
  reads its perimeter, and `perimeter(s)` in a text does the same
- **Parts of a solid** — the Cut tool (`X Z`) takes a plane and a solid and
  gives the part on the side you tapped the solid: a frustum, a truncated
  prism, a cube's corner; a cone's frustum, a cylinder's wedge, a sphere's
  cap. With a sphere, a cone or a cylinder held, a tap on bare ground cuts by
  the base plane. A round part reads its volume, its surface and what it
  keeps of the curved side exactly, and is imaged by the transforms of space;
  it is not cut again. A tap on a part gives the other one. A part
  is a solid: it has a volume and a surface, a colour, and faces to work in;
  the two parts add up to the whole wherever the plane is dragged, and a part
  is gone while the plane is off its side. The cut hides the solid and its
  edges (undo brings them back; so does Show hidden) and makes the section.
  A part is cut again by another plane, and again; the Section tool cuts it,
  and the section's corners and sides are taken like any section's; the
  transforms of space (translate, reflect in a point or a plane, dilate,
  rotate about a line) image it, part for part
- **Spheres** — drawn with an equator, dashed round the back, so that a
  sphere does not read as a disc; a centre and a point on it, four points, a
  diameter, or a typed radius; or a tap on a pyramid, a prism or a part of one for the sphere through
  its corners or the sphere touching its faces, where it has one (a tetrahedron
  always does, a box has the inner one while it is a cube), and that follows
  the solid. The Point tool, tapped on a sphere, puts a point on it under the
  finger; a drag moves that point over the surface, on the side it is on, and
  onto the outline when the finger leaves the sphere. Turn the view to reach
  the rest; a point on the far side is drawn faint. Segment, Line, Ray, Plane
  and the Sphere tools, tapped on a sphere, make their points on it the same
  way, so a chord is two taps. The Midpoint tool, tapped
  on a sphere, gives its centre; the Tangent
  plane tool takes a sphere and a point drawn on it. The Intersection tool meets
  two spheres in a circle, and a tap on that circle with no tool makes its plane
  the one the 2D tools work in. It meets a circle with a sphere, and with a
  plane, in up to two points, one a use, the nearer to the tap first; an arc or
  a conic counts whole. The Intersection tool also meets a sphere
  with a line, in two points, and with a plane, in a circle that the 2D tools
  take like any circle drawn in that plane; the Section tool makes the same
  cut, and with the sphere held a tap on bare ground cuts it by the base plane.
  Volume reads it
- **Cones and cylinders** — tap a circle, or a centre and a point on the rim,
  then tap again: on bare canvas the solid rises straight up with a handle to
  pull, on an existing point it leans to it. A cylinder's far circle takes
  points like any circle; a tap on a flat end makes it the plane the 2D tools
  work in; Volume reads both. The Section and Intersection tools cut either by
  a plane, in whatever shape that gives: a circle, an ellipse, a parabola or a
  hyperbola closed by the base, a triangle, a parallelogram. Points go on its
  curved edge and the Area tool reads it. The Intersection tool also meets
  either with a line, in the two points where the line goes in and comes out.
  The Point tool, tapped on the curved side of either, puts a point on it under
  the finger; a drag moves that point over the side, on the part it is on. It
  stops at the base and at the far rim, goes onto the outline when the finger
  leaves the side, and can be taken to a cone's apex and away along any line of
  the side. It keeps its angle round the axis and its share of the height when
  the solid is moved, leant or made taller; a point on the part that faces away
  is drawn faint. Segment, Line, Ray, Midpoint, Distance and the Sphere tools,
  tapped on a side, make their points on it the same way, and so do Plane,
  Perpendicular to a plane, Parallel plane and the transforms of space.
  Generator (`X J`), tapped on a side or on a point of one, draws the line of
  the side through that point, from the base to the cone's apex or to the
  cylinder's far rim; it goes round with the point
- **Arcs of great circles** — Great-circle arc (`X Q`), two taps on a sphere or
  on points of it, draws the path on the surface between them, the shorter
  one. It is a curve like any other: a point glues to it and slides between
  its ends, lines and planes meet it, the Distance tool reads its length, and
  it is dashed round the back of the sphere. While an end is being dragged the
  arc does not change sides, also through the place opposite the other end,
  where it grows past half the circle; when the finger is lifted it is the
  shorter arc again. "The longer way", in the inspector, asks for the other
  one. The transforms of space take an arc together with its sphere
- **Triangles on a sphere** — Spherical triangle (`X ⇧ Q`), three taps on a
  sphere or on points of it, draws the three arcs and tints the region between
  them, fainter where it is round the back of the sphere. A tap inside takes
  it. The Area tool reads its area, and `area(T)` and `excess(T)` in a text
  give the area and the angle excess; the Angle tool, tapped inside, marks the
  angle at the nearest corner, and tapped on two arcs that share an end, the
  angle between them. While a side is going the longer way round there is no
  inside, and it is back when the side is the shorter arc again
- **Hidden lines** — in the 3D view, whatever passes behind a solid is drawn
  dashed there, as in a textbook: edges and lines, and circles, arcs, conics,
  loci and angle marks too, so a sphere's equator is dashed round the back; hide
  the solid for the wireframe. A sphere, a cone and a cylinder do not hide what
  is inside them, so a cube in its sphere keeps its near edges whole. A point
  behind a solid is drawn faint, with its name
- **Measurements in space** — the Angle tool takes three points anywhere, two
  lines (skew included), a line and a plane, or two planes or faces for a
  dihedral angle, and marks each in its own plane; the Distance tool measures
  between any two points and from a point to a plane or a face; Distance
  between lines gives the common perpendicular of two lines; the Area tool
  reads a polygon wherever its corners are, or a face of a solid on a tap
  inside it; Volume reads a solid. A distance through the air is drawn as a
  thin line, and every reading follows a drag
- **Light/dark theme**

Also built in, as an experimental feature that is off by default: a JGEX-style
deductive-database theorem prover whose proofs replay step by step on the figure.
Open it from the geometry menu (the globe): **Experimental → Prover**, which
shows its panel. Its list opens on the results that took the most steps and
folds away what the construction already says; a statement being read is drawn
on the figure (equal angles as arcs, equal lengths as ticks, the two sides in
two colours); and a proof is walked with `.` and `,`, each step with its reason
in words. On a phone the proof is a sheet over the bottom of the canvas that
shrinks to a strip, and the figure stays in reach. Stereometry is in progress (spheres, cones and cylinders come
next); see `intent/README.md`.

## Non-goals

Decided, with the reasoning in `docs/DECISIONS.md`:

- **No general quadric ∩ quadric in 3D.** It is a quartic space curve: a great
  deal of effort for almost no user value.
- **No Wu's method or Gröbner bases in the prover.** Their proofs are unreadable.
- **No code from Cinderella.** It is proprietary; the mathematics comes from the
  published papers. JGEX, DDAR and Newclid are sources for rule sets, not code.
- **No GPU rendering stack for 3D.** `CustomPainter` with depth sorting.
- **No rewrite of the shell.** Toolbar, inspector, object tree, shortcuts,
  command stack and construction DAG gain new arms and are never restructured.

## Getting started

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d chrome     # or -d <device-id> for Android/iOS
```

Run the checks — this is also the CI gate:

```sh
flutter analyze
flutter test
flutter test --platform chrome test/web
```

`test/web/` holds the tests whose correctness rests on the browser's rasterizer
rather than on our own arithmetic; a plain `flutter test` skips them.

## Project layout

| Concern | Location |
|---|---|
| Projective kernel (Complex, ProjPoint, ConicMatrix, tracing) | `lib/domain/projective/` |
| Affine chart types and metric helpers | `lib/domain/math/` |
| Construction graph and objects | `lib/domain/construction/` |
| Tool state machines, reversible commands | `lib/domain/tools/`, `lib/domain/commands/` |
| Theorem prover | `lib/domain/prover/` |
| Riverpod providers, save/load | `lib/application/` |
| Canvas, painter, hit test, panels, theme | `lib/presentation/` |

`lib/domain/` is pure Dart — it never imports `package:flutter/*` — and is unit
tested in isolation; the boundary is crossed only through `lib/application/`.

Each change is one folder under `intent/` (intent, then spec, then plan);
`intent/README.md` is the index. Architecture and pinned decisions live in
`docs/DECISIONS.md`, the history of the old phase-by-phase method in
`docs/archive/`. `CLAUDE.md` states the invariants any change has to keep.

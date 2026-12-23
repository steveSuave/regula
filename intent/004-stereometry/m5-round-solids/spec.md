# Spec: stereometry milestone 5 — spheres, cones, cylinders

Written 2026-12-23 from [intent](../intent.md) · Status: approved 2026-12-23 with the [plan](plan.md); built 2026-12-23, with what changed on the way in the plan's progress section

Milestone 5 of five, and the last. After it a user can put a sphere on a centre and a point, meet it with a line and cut it with a plane; stand a cone or a cylinder on a circle and pull it up; read the volume of each; and see all three as a textbook draws them: an outline, and every curve dashed where something is in front of it. That last part closes the carry milestones 3 and 4 left: a circle on a back face, and a marker arc behind a face, are still drawn whole today.

## Requirements

**Spheres**

1. **A sphere is a centre and a point on it.** The Sphere tool takes two taps, on any two points of space; a tap on empty canvas makes a point in the active plane, as with every tool. The sphere is one object: translucent, tappable, styled, hidden and deleted like a solid.
2. **A line meets a sphere in two points**, each an object of its own. The Intersection tool takes a line and a sphere in either order and builds the one nearer the tap; a second use builds the other. A line that misses the sphere has no meet and gets it back when it returns.
3. **A plane cuts a sphere in a circle**, on the plane's sheet. The Intersection tool and the Section tool both take a plane and a sphere, in either order, and build the same one object. It is a circle of that plane like any other: planar tools glue points to it, intersect it, take its tangents and its area. A plane that misses the sphere gives no circle, and one that touches it gives none either.

**Cones and cylinders**

4. **A cone is a circle and an apex; a cylinder is a circle and the centre of its far end.** The base is a full circle with a real centre and radius on a sheet; an arc, a sector and a conic that is not a circle are refused, with the reason.
5. **Two tools, in the Space group, on the pyramid's and the prism's pattern.** Tap the base: a circle that exists, or a centre and a rim point, which make one in the active plane. Then one more tap: on a point, the solid goes to it and is oblique if the point is not over the centre; anywhere else, to a new point over the centre at a default height (the radius), handed to the selection with its lift handle showing. A pulled cone or cylinder is right and stays right.
6. **A cylinder's far end is a circle that exists**, made by the tool beside the solid, so points can be put on it. A cone's base and a cylinder's two ends are faces: a tap with no tool makes one the active plane.

**Measuring**

7. **The Volume tool reads all three** on one tap: 4⁄3 π r³, ⅓ π r² h and π r² h, with h the distance from the apex or far centre to the base plane, so an oblique solid reads true.
8. **A cone's base and a cylinder's ends are planes to the Angle and Distance tools**, as a polyhedron's faces are.

**The picture**

9. **A round solid draws its outline.** A sphere's is a circle. A cylinder's is the two lines along it that the view grazes, and a cone's the two from its apex; seen along its axis, a cylinder has none, and a cone has none while its apex is seen inside its base. The outline belongs to the view, not to the figure: nothing can be glued to it or built on it.
10. **Curved ink is dashed where it is hidden**, in the space view: circles, arcs, sectors, conics, loci and angle markers, wherever they live, by milestone 3's rule for a point of ink. This is what draws a sphere's equator, and a cone's base, with the back half dashed.
11. **A round solid hides what is behind it**, straight ink and curved, and ink inside it. Ink on its surface towards the viewer is not hidden by it.
12. **A hidden solid hides nothing**, and the pass runs only while the camera is tilted and a solid is visible, as now.

**Standing**

13. **Phone first.** Every tool is taps; the pull is the lift grip.
14. **2D costs nothing.** A document with no solid paints, hit-tests, drags and saves as on `main`; goldens and saved bytes are identical. A document with polyhedra and no curve paints as on `main` too.
15. **Save format stays version 4.** The new kinds are new `type` values in a document that already holds space content; a milestone 4 reader refuses the unknown type.

## Design

### The space kernel learns a sphere (`sphere3.dart`)

`Sphere3` is a centre and a squared radius. Two functions, pure, beside the meets that are there:

| Function | Value | Exact degeneracy |
|---|---|---|
| `sphere.meetLine(origin, direction)` | the two parameters `t₁ ≤ t₂` along the unit direction | a negative discriminant: null. Zero: the two are equal |
| `sphere.sectionIn(frame)` | the conic of the cut in the plane's coordinates: centre at the foot of the sphere's centre, squared radius `r² − d²` | none: see below |

**The section is total.** `r² − d²` is a real number whatever the plane does, and a circle of negative squared radius is a conic with real coefficients and no real points. So a plane that misses the sphere gives a `ConicMatrix` and no `CircleEq`: the standing rule (the projective value is total, the projection nullable), and exactly what the planar kernel already carries for two circles that do not meet. A line of that plane intersected with the section circle is then the planar kernel's business, complex roots, tracing and all. A plane that touches gives squared radius zero, a point circle, which is undefined as every degenerate circle is.

**The line meet is real**, like the rest of the space kernel. A line that misses has no meet points.

### Round solids are solids (`GeoSolid`, widened)

`GeoSolid` today is "flat faces over points": `spaceVertices`, `faces`, `edges`. That is a polyhedron, and it moves to a subclass. What every solid has stays on the kind.

| | Members | Kinds |
|---|---|---|
| `GeoSolid` (the kind) | `volume`, `isDefined`, `faceCount`, `faceFrame(i)`, `faceAnchor(i)`, `spaceBounds` | — |
| `GeoPolyhedron` | `spaceVertices`, `faces`, `edges`, `faceVertices(i)` | `Pyramid`, `Prism` |
| `GeoRoundSolid` | `shape`: a sealed value, `SphereShape`, `ConeShape` or `CylinderShape`, in space | `Sphere`, `Cone`, `Cylinder` |

| Kind | Parents | Defined when | Flat faces | Volume |
|---|---|---|---|---|
| `Sphere(centre, through)` | two points | both have space positions and are not the same point | none | 4⁄3 π r³ |
| `Cone(base, apex)` | a circle, a point | the base has a `circle` on a sheet and is a whole turn; the apex has a space position | the base | ⅓ π r² · \|n · (apex − c)\| |
| `Cylinder(base, top)` | a circle, a point | likewise | the base, the far end | π r² · \|n · (top − c)\| |

- The tenth kind stays the tenth. Every exhaustive switch over kinds is untouched; each of the 33 files that reads `GeoSolid` is read again and takes `GeoPolyhedron` where it meant faces over vertices.
- **A cone whose apex is in its base plane is flat**: volume 0, drawn, hiding nothing, as a flat pyramid is. A base of radius zero is no circle, so the solid is undefined with it.
- **`FacePlane` asks the solid for a frame** (`faceFrame`), where it built one from three corners. A polyhedron answers as today, to the bit. A disc answers the base circle's sheet axes at the disc's centre.
- **A cone's base and a cylinder's near end are the base circle's own sheet.** A tap on one makes that plane active, not a `FacePlane` beside it: what the user drew the circle in is where they go on working, and the circle is on that sheet already. Only a cylinder's far end needs a `FacePlane`.

### The objects a round solid brings

| Kind | Parents | Stored | Value |
|---|---|---|---|
| `LineSphereIntersectionPoint` | a line, a sphere | branch 0 or 1 | a point of space, no sheet |
| `SphereSectionCircle` | a plane, a sphere | — | a `GeoCircle` on the plane's sheet; `conic` is `sectionIn(plane.frame)` |
| `SolidEndCircle` | a cylinder's far `FacePlane` | — | a `GeoCircle` on that sheet: centre at its origin, the base's radius |

- **The branch rule is the line's own direction.** Branch 0 is the smaller parameter in the line's `spaceParameterFrame`, branch 1 the larger. That frame is what a glued point's stored number is measured in, so the order is exactly as stable as a point glued to that line. **Continuation is not needed**: the two meets are real or they are not there, and while they are real their order along a directed line cannot change without passing through each other, which is the tangent position, where they are one point. In the plane two roots can exchange on a detour through complex values; a real line has no such detour. This answers the intent's question.
- The meet is with the line's carrier, as a line's meet with a plane is.
- `liesIn` learns: a line's meet with a sphere lies in every plane the line does; a section circle's glued points and its centre are on the plane's sheet already and need no rule.
- **A cylinder's far circle is an object, a cone's outline is not.** The far circle is part of the figure whatever the view; the tool adds the far end's `FacePlane` and the circle in the same command as the cylinder, and the plane is saved because something hangs from it.

### Tools

- **Sphere** (`SphereTool`, Space group, `ToolScope.space`): two points. The same sphere twice is refused.
- **Cone, Cylinder** (`RoundSolidTool`, Space group): the base, then the far point. A new far point is a `RaisedPoint` over the base's centre along its sheet's normal, on the viewer's side, selected with its handle (`HandsOverSelection`), as a pulled prism's top is. A circle with no centre point in the construction gets one from the existing circle-centre kind, hidden scaffolding, for the raised point to stand on. One `MacroCommand` each.
- **Intersection** gains two arms beside line–plane and plane–plane: line and sphere, by the branch whose point is nearer the tap on screen; plane and sphere. **Section** takes a sphere where it took a polyhedron.
- **Section on a cone or a cylinder is refused, with the reason.** See the decisions.
- **Volume** needs nothing: it reads `GeoSolid.volume`.
- `planeTargetOf` answers a round solid's flat face: the base circle's sheet for a base, the far `FacePlane` for a cylinder's far end, and nothing for a tap on the curved side.
- A round solid under a planar tool's tap is ground, as every solid is.

### The outline (`round_outline.dart`, presentation)

Under a parallel projection with view direction **v**, each is a closed form:

- **Sphere**: the great circle square to **v**; on screen, a circle of the sphere's radius at the camera's scale.
- **Cylinder**, axis **a**, rim point `c + r·e(θ)`: the two θ with `e′(θ) · (a × v) = 0`, antipodal. None when **a** is along **v**.
- **Cone**, apex A: the θ with `v · (e′(θ) × (A − c − r·e(θ))) = 0`, which is `α cos θ + β sin θ = γ`: two, or none when the apex is seen inside the base.

The generators are straight ink with a depth at each end, and a sphere's outline is curved ink, so both pass through the hidden pass like anything else and one solid's outline is dashed behind another. They are chrome, as a measurement's witness is: drawn in the solid's stroke, never hit as objects of their own.

**Near the degenerate view the generators are short, for real.** A cylinder seen a hair off its axis has two generators a hair long. Nothing is banded.

### Hidden ink, generalized (`hidden_line.dart`)

Two things change, and the rule does not: a point of ink is hidden when some visible solid is in front of it along the view.

- **An occluder is asked two questions**, where it was a loop with an affine depth: *is this point of space hidden by you*, and *where along this segment might the answer change*. A flat face answers as today, from its outline and its plane, to the bit. A round solid answers the first in closed form: the length of the ray from the point towards the viewer that lies inside the solid, more than the margin. For a sphere that is one quadratic; for a cone and a cylinder, a quadratic for the side and a linear test for each end, kept to the stretch between the ends. For the second it gives the segment's crossings of its screen outline and of its surface, which are closed forms too.
- **The margin is a length of solid in front**, not a depth difference. For a flat face the two are the same number. For a curved surface it is what keeps ink *on* the surface visible on the near side and hidden on the far side, with the change at the outline, where the length goes to zero.
- **Curved ink is tested at points of the curve, not of its chords.** A chord of a circle on a sphere sags inside the sphere. So a curve arrives as exact sample points with depths, the state is decided at exact points, and a change of state between two neighbours is located by bisection on the curve to under a pixel. Then the runs are drawn: visible as the stroke would have been, hidden dashed and dimmed, slivers absorbed, by the code straight ink uses.
- **Which code draws a curve.** While the pass is off (plan view, or no visible solid) every curve is drawn by its per-kind code, untouched. While it is on, a curve that no occluder's screen bounds overlap is drawn by its per-kind code too; only a curve that might be hidden is drawn from its samples.

### Presentation

- **Ink** (`screenInkOf`): a round solid is a fill, the screen region of its outline (a disc; the hull of an ellipse and a point; the hull of two ellipses), with a depth under the pointer read from the near surface, and `faceAt` answering which flat face is nearest under the pointer or none for the curved side. Its outline is segments and chords for the halo and the declutter.
- **Fills** are painted with the faces and patches, before every stroke, far to near by centre. Flat and translucent; no shading.
- **Hit test**: a round solid ranks with solids, below everything stroked.
- **Fit, the orbit pivot and a plane's patch** take a round solid's bounds, not only its points: a sphere reaches a radius past its centre in every direction.
- **Labels, the inspector and the object tree** name the three solids and the three new kinds; the tree says a sphere's radius and a cone's and cylinder's radius and height.

### Not changed, and why

- The planar kernel, tracing, and every planar kind's `recompute`. `SphereSectionCircle` and `SolidEndCircle` are new circle kinds that hand the planar kernel a conic.
- `Pyramid`, `Prism`, `sectionLoops`, `SectionPolygon`: they take `GeoPolyhedron` where they took `GeoSolid`, and compute what they computed.
- The camera and its gestures.
- `test/fixtures/` and `test/v1_oracle/`.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone is required | Tools are taps; the pull is the lift grip; a flat face activates by a tap. Widget tests at phone size with touch pointers; a phone look per stage |
| 2D costs nothing | No planar kind changes. The hidden pass and its curve path need a tilted camera and a visible solid. Goldens, save bytes and the recording-canvas calls of a planar document |
| Mathematically robust | A sphere's plane section is a conic of the plane's own complex kernel, total; the line meet, the volumes, the outlines and the occlusion tests are closed forms |
| The figure never lies | A line that misses has no meet; a plane that misses has a conic and no circle; a flat cone has volume 0; nearly along the axis the outline generators are short and real. Hidden-ness is decided at points of the curve, not of its chords |
| Open to later extension | An occluder is two questions any surface can answer, and curved ink is sample points with depths, which is what a sampled curve or surface will hand over |
| `lib/domain/` free of Flutter | Kernel, kinds and tools are pure Dart; outlines, ink and the hidden pass are presentation |
| Every action one undoable command | One `AddObjectCommand` or one `MacroCommand` per tool; the pull is `SetPointHeightCommand` |
| Save format versioned; v1 readable | Version 4, unchanged; fixtures untouched |
| No new domain API without a test | `Sphere3`, each kind, each `liesIn` rule, each tool path |
| Rasterizer-dependent behaviour in a browser | A `test/web` case for dashed curved runs over a translucent round fill |
| No general quadric ∩ quadric; no GPU stack | Sphere ∩ sphere, and anything ∩ cone or cylinder, are not offered. `CustomPainter`; hidden ink is computed |
| The prover stays planar | Unchanged: it declines space content |

## Open questions carried over

Answered here:

- **Edges hidden by a sphere** (intent): the per-point rule, with the solid in front measured as a length along the view. No rule of its own.
- **Branch identity for line ∩ sphere** (intent): the line's own direction; continuation is not needed, and why.
- **A marker arc and any curve behind a face is drawn whole** (milestones 3 and 4): requirement 10.
- **Each new solid brings its own volume** (milestone 4): requirement 7.

Still open, and not this milestone's:

- A section in more than one loop; the dihedral marker's place when two patches are far from their common line; the rubber band in the space view; a size control for a plane's patch; `MutableRoots` and heights; a declutter between values that share a place.
- A hint when a tool's tap takes a hidden corner for the face in front of it, and when a tap a tool ignores gives no sign.

Not in this milestone, though a textbook asks for them:

- **The plane section of a cone or a cylinder** (decision 3).
- **A point glued to a sphere's surface.** It is two numbers, and the invariant names three kinds of stored number, each one real. A point reaches a sphere through a line's meet with it, or glued to a section circle.
- The tangent plane at a point of a sphere; a sphere through four points, on a diameter, or of a stated radius; inscribed and circumscribed spheres.
- Surface area: a sphere's, and a cone's and cylinder's lateral and total, with the polyhedra's from milestone 4.
- A line's meet with a cone or a cylinder.

## Decisions taken at approval (2026-12-23)

The user approved the plan; each stands as drafted.

1. **Round solids are `GeoSolid`s; the polyhedral members move to `GeoPolyhedron`.** The alternative is an eleventh kind. That touches every exhaustive switch and leaves Volume, Section, selection, hiding and "ground under a planar tap" each to be taught a second kind that means the same thing to them. The cost of this choice is a re-read of every `GeoSolid` site.
2. **The branch of a line's meet with a sphere is its order along the line**, with no continuation.
3. **The plane section of a cone or a cylinder waits.** It is a conic, and the planar kernel has conics, but the section of the *solid* is the piece of that conic inside it, closed by a chord where the plane leaves through an end. That needs a region kind of arcs and chords which nothing has yet. Drawing the whole conic of the unbounded surface would show ink outside the solid.
4. **A cone's base and a cylinder's near end activate the base circle's own plane**, not a face plane of their own.
5. **A cylinder's far circle is an object; outlines are chrome.**
6. **A pulled cone or cylinder is right and stays right**; oblique is by tapping an existing point. Milestone 3's decision 3, again.
7. **Curved ink is drawn from samples only where it might be hidden.** The alternative, every curve from samples whenever a solid is visible, is one code path and moves the pixels of every circle in every document with a cube in it.
8. **Fills stay flat.** No shading on a sphere.

## Areas of concern

- **The widening of `GeoSolid`** reaches 33 files. A site that silently stops handling a round solid (a `GeoPolyhedron` pattern where `GeoSolid` was meant) is a tap that does nothing.
- **The hidden pass is rewritten under polyhedra that work.** Flat faces must answer to the bit what they answer now: milestone 3's tests and goldens are the guard.
- **Ink on a curved surface near the outline** is where the margin is thinnest: a section circle's near half must not flicker dashed where it meets the outline.
- **A cone's base circle is half hidden by the cone itself** from above and wholly visible from below. Correct, and the first thing a user will look at.
- **A base circle on a lifted centre is undefined** (milestone 2's rule), and its cone with it. The chip that counts what a lift hides should count the solid.
- **A sphere's bounds in Fit** change what Fit frames for a document with one, which is the point, and is new behaviour for the patch that holds a section circle.
- **Cost.** Curve samples × occluders per frame, with a bisection at each change. A textbook figure is small; a long locus behind a sphere is not measured yet.
- **The branch order is as stable as the line's direction.** A line kind whose direction turns over under a drag swaps the two meets, as it would slide a glued point.
- **The milestone is three stages**, each shippable: spheres and their meets; hidden curves and round occluders; cones and cylinders.

## Amended while building (2026-12-23)

The plan's progress notes say why; DECISIONS has the settled form.

- **A sphere's cut by the base plane exists**: `SphereSectionCircle.plane` is null for it, and the Section tool reaches it by a tap on bare ground with the sphere held.
- **`spaceBounds` is not on `GeoSolid`.** Fit reads the round solids' balls in the presentation layer.
- **A sphere's name hangs from its surface**, not from its centre.
- **Curved ink is cut in two ways** (stage B): at exact points with bisection where the curve is known by parameter, and chord by chord where only its samples are. And a curve is drawn from its points only while part of it is hidden.
- **Two older goldens moved** with requirement 10: the angle markers inside the pyramid of `space_measures_light` and `space_quantities_light`.
- **Stage C.** A centre or a rim point tapped for a new base must be on the active plane's own sheet; a point lying in that plane only by construction is refused (requirement 5 said "in the active plane"). The object tree's size line is the kind label ("Cone (radius 60, height 150)"), for the sphere too. The hider for a cone and a cylinder lives with their outlines, not in `hidden_line.dart`. The lift chip does not count a cone whose base's centre was lifted.

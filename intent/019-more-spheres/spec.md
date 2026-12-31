# Spec: more ways to a sphere, and more that meets one

Written 2026-12-31 from [intent](intent.md) · Status: approved 2026-12-31 with the [plan](plan.md), its five decisions as recommended

## Requirements

**Making a sphere** (stage A)

1. **Sphere through four points**, by four taps on any points; empty ground makes a point, as for the Sphere tool. Four points in one plane have no sphere. Four nearly in one plane have a very large one.
2. **Sphere on a diameter**, by two taps.
3. **Sphere of a typed radius**: the radius in a dialog, as for a circle, then one tap for the centre. It brings the view to itself when it comes out as a dot or larger than the canvas, as a typed circle does.
4. **The centre of any sphere is a point one tap away**: Midpoint or centre, tapped on a sphere, gives its centre, as it gives a circle's. A sphere drawn about a point has it already, and says so.

**Touching and meeting** (stage A)

5. **Tangent plane**, by a tap on the sphere and a tap on a point of it, in either order. The point must be on the sphere by construction; any other is refused with that reason.
6. **Two spheres, with Intersection, meet in a circle**: a circle like any other, in a plane of its own. A tap on it with no tool makes that plane the active one. Spheres that move apart lose the circle and find the same one again; what was drawn in its plane stays meanwhile.

**A circle's meets** (stage B)

7. **A circle and a sphere, or a circle and a plane, with Intersection, meet in up to two points**, one a use: the one nearer the tap first, then the other. An arc counts through its whole circle and a conic through its whole curve, as they do in the plane.
8. **The two points keep their names through a drag** by the planar kernel's own rules, through the positions where there are none.

**Around and inside a solid** (stage C)

9. **Sphere around a solid**, by one tap on a pyramid, a prism or a part of one: the sphere through every corner. **Sphere inside a solid**: the one that touches every face.
10. **A solid that has none is refused with a sentence that says so**, and nothing is built. A sphere that exists and loses its solid's shape in a drag disappears, and is the same object when the shape comes back.

**Standing**

11. **Every new sphere is a sphere**: Section, Cut, Intersection, Volume, Surface area, hidden ink, the label's radius and Fit take it as they take one drawn from its centre.
12. **A figure moves with its spheres**: under the transforms of space the image of each new sphere is the same kind over the image of what it rests on.
13. **Phone first**, one undoable command per use, 2D untouched: goldens and saved bytes of existing documents identical. Format version stays 4; an older build refuses the new types.

## Design

### One family (`GeoSphere`)

`GeoSphere` is an abstract `GeoRoundSolid` with one value, `sphere3`, and everything `Sphere` reads off it (shape, volume, areas, centre). `Sphere` keeps its name and its place in files. New kinds: `FourPointSphere`, `DiameterSphere`, `FixedRadiusSphere`, `CircumscribedSphere`, `InscribedSphere`. Every reader that says `Sphere` and means "a sphere" says `GeoSphere`: the two meets, the codec's parents, `newSolidCut`, the part's label, the inspector.

### When more than four corners are on one sphere

This was the intent's hard question. **It is decided on the figure as it stands, at the scale of rounding**: 1e-12 of the coordinates' extent, the scale at which a section merges its corners (`sectionMergeEpsilon`). It is not decided by construction. A list of theorems (a cube, a right prism on a cyclic base, a pyramid on one, and so on) would leave out figures that do have the sphere, and a box pulled into a cube has an inner sphere by no theorem.

A tolerance is honest only if rounding cannot reach it and a wrong figure cannot hide under it. Both rest on how the sphere is found:

- **One equation per corner, solved on the best ones, asked of the rest.** From the first corner `a`, the centre `o` satisfies `2 (p − a)·o = |p − a|²` for each other corner `p`. Pivoted Gram–Schmidt takes, each time, the corner farthest from what the ones before it span. So no other corner is found by reaching beyond the chosen ones, and an error in a corner is not magnified, however flat the solid.
- **The distance asked is from the corner to the surface**, not a difference of squares.
- **An inner sphere is the same solve with one more unknown.** Each face says "the centre's distance to me is r": linear in the centre and `r`. Four faces are chosen, the rest asked. Which side is inside is where the other corners are; a face with corners on both sides means a solid with a dent, which has no inner sphere. (Every face at a dent of a prism or a pyramid is convex, and a sphere touching two such faces would touch their planes past the edge they share.)

The [harness](harness/solid_spheres_check.py.txt) (`python3`, about 5 seconds) checked this before any Dart:

| Figures | Worst distance ÷ extent |
|---|---|
| 6,000 prisms and pyramids on cyclic bases, height 1e-6 to 1,000 radii, up to 1e6 from the origin | 2.8e-15 |
| 4,500 cubes | 2.9e-15 |
| Inner spheres of 13,500 cubes, prisms and pyramids | 7.9e-16 |
| A cube with one corner moved by 1e-9 of the extent, 1st percentile | 1.1e-11 |

So true figures sit 300 times under the line, and at least 99 in 100 figures with a corner a billionth out of place are over it. **The second Gram–Schmidt pass is needed**: without it a flat pyramid misses by 4e-9 and would be refused. Four corners are never refused, unless they are in one plane to the same scale.

### Two spheres (`SphereMeetPlane`, `SphereMeetCircle`)

Two spheres share the plane `2 (c₂ − c₁)·x = |c₂|² − |c₁|² + r₁² − r₂²`. It is there for every pair with two centres, meeting or not. So:

- `SphereMeetPlane(sphere1, sphere2)` is a `GeoPlane`, its origin on the line of centres and its normal from the first centre to the second.
- `SphereMeetCircle(plane)` is a circle on that plane's sheet, on the pattern of `SolidEndCircle`. Its conic is total, with a squared radius that may be negative, and `circle` is there while it is positive. That is `SphereSectionCircle`'s rule, and why points and lines built on it survive the spheres parting.
- **Both are read from the smaller sphere.** Four points nearly in a plane give radii of 1e6 and more. There the harness finds the squared radius wrong by 0.6% if read from the larger sphere and by 2e-9 from the smaller; at 1e9 the larger gives nonsense.
- The plane is made hidden, since the circle is its picture. **A plane that is active draws its patch and grid even when it is hidden**, or the user would be working in nothing.

### Tangent plane (`SphereTangentPlane`)

Through the point, its normal from the centre to the point. `onSphere(point, sphere)`, beside `liesIn` in `space_incidence.dart`, answers from parent ties and never from positions:

- a point the sphere is drawn through; a corner of the solid it is around;
- a line's meet with it;
- a point on its section circle, or on its circle with another sphere;
- an adapter of any of these.

Sound and incomplete, as `liesIn` is. The touch point lies in the plane by construction.

### A circle's meets are planar crossings

Nothing new meets anything: the crossing is found in the circle's own plane, by `IntersectionPoint`, so naming, tracing and tangency are the ones the planar kernel has.

- **With a sphere**: the circle meets the sphere's section by the circle's plane. The `SphereSectionCircle` that is there is used, else one is made, hidden, in the same command.
- **With a plane**: the circle meets the plane's trace in its own. `PlaneTraceLine(plane, onto)` is that line in the coordinates of `onto`, which may be the base plane. It is internal, as an adapter is, and total: parallel planes give the line at infinity. The existing way, `PlaneIntersectionLine` and a `ChartLine`, cannot serve, because the base plane is no object.
- **The tap** is read on the circle's plane along the view direction, whatever plane is active. A tap that names no point of it takes the first crossing that is missing.
- Section, asked for a cut that is there but hidden, shows it instead of saying it is already there.

### Tools

| Entry in the Space menu | Keys |
|---|---|
| Sphere through four points | `X ⇧B` |
| Sphere on a diameter (two points) | `X ⇧D` |
| Sphere of a given radius… | `X ⇧G` |
| Sphere around a solid | `X ⇧O` |
| Sphere inside a solid | `X ⇧N` |
| Tangent plane (a sphere and a point on it) | `X ⇧P` |

Sphere around and Sphere inside read the first pyramid, prism or part under the tap, so a solid already inside its outer sphere can still be tapped.

### Very large spheres on screen

A sphere through four near-coplanar points can be thousands of times the figure. Three readers assume it is not:

| Reader | What is done |
|---|---|
| The outline and the tint, drawn as one oval | Past `largeRadiusThreshold`, the visible arc and the visible part of the disc, as a large circle in the plane |
| Fit and the orbit pivot, which take the whole ball | A ball more than ten times as wide as everything else visible is left out |
| The hidden-ink margin, a fraction of the depth the solids span | A sphere adds to that span only the depth its surface has over the canvas |

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first | Taps only; the radius uses the circle's dialog |
| The figure never lies | The rounding-scale test above; a huge sphere is a huge sphere |
| The meet of two spheres is total | The plane exists for any two centres, the conic for any two radii |
| A circle's meets keep their names | They are `IntersectionPoint`s, traced like any other |
| 2D costs nothing; existing files unchanged | New kinds only; goldens and fixtures identical |
| Domain rules | Kernel and kinds are pure Dart, one command per use, a test per API, a browser case for the large outline |

## Decisions taken at approval (2026-12-31)

1. **More than four corners: by the figure, at 1e-12 of its extent.** Recommended, for the reasons above. The cost: a box is not kept a cube by having an inner sphere. The sphere goes when the box changes.
2. **A solid with no sphere is refused, not built and left invisible.** Recommended. The other way would let a user build first and drag until it appears.
3. **The centre by the Midpoint tool** (requirement 4) is not in the intent. Recommended: a sphere through four points without its centre is half a construction. It changes one thing: with nothing held, a tap on a sphere used to place a point behind it.
4. **The plane of two spheres' circle is hidden, and reached by tapping the circle.** Recommended over a visible patch at every meet.
5. **The image of a sphere around or inside a solid brings the image of the solid**, as a cut part's does. The sphere alone could not follow.

## Areas of concern

- **The circle's plane has no natural "up".** Its axes come from its normal alone, so when one sphere passes over the other a point glued to the circle can turn quickly round it. A plane perpendicular to a line does this today.
- **`Sphere` becoming a family** touches switches that would compile and go wrong in silence. The plan begins by listing them.
- **The Space menu grows from 18 entries to 24.** It scrolls on a phone.
- **The inner sphere of a box is hard to reach by hand**, since the height must match to a billionth. Cubes, regular solids and grid-snapped figures have it.

## Not in this spec

What the intent leaves out. Also: a sphere's or a circle's meet with a cone or a cylinder, images of a section circle or of two spheres' circle (a section has none today), and changing a typed radius afterwards (a circle's cannot be either).

# Spec: a plane cuts a solid in two

Written 2026-12-31 from [intent](intent.md) · Status: approved 2026-12-31 with the [plan](plan.md), its seven decisions as recommended

## The rule

**A part is its solid and one side of a plane.** It stores nothing else: which solid, which plane, which side. Its corners, edges and faces are found again at every recompute, so it follows every drag, and the two parts of one cut are two objects that know nothing of each other and still add up.

## Requirements

**Making a part**

1. **The Cut tool takes a plane and a solid, in either order, and gives the part of the solid on one side of the plane.** The side is the one the tap on the solid fell on: where the solid's surface is under the finger.
2. **With the Cut tool, a tap on a part gives its other part**, when that is not there yet. The same solid, plane and side twice is one part.
3. **Making a part hides the solid it is a part of, and that solid's edges, in the same command.** Its corners stay. Undo brings all of it back.
4. **The tool makes the section too, when it is not there yet**, in the same command.

**What a part is**

5. **A part is a solid.** Volume, Surface area, colour, fill, Hide, Delete, a name, and `volume`, `surface` and `lateral` in a text all work on it.
6. **The two parts' volumes add up to the whole**, to rounding, at every position of the plane; and so do their surfaces, less twice the section.
7. **A plane that misses the solid leaves one part the whole solid and the other nothing.** Nothing is undefined: it is not drawn and reads no number. It comes back when the plane does.
8. **A lateral area leaves out the cut face** as well as the base or ends the solid's own leaves out. A frustum's is its sides.
9. **A part in several pieces is one object**, as a section in several pieces is: drawn, picked and measured whole.

**How it is drawn**

10. **A part tints its faces and strokes its own edges**, dashed where something hides them, and hides what is behind it.
11. **Nothing is drawn that is not there.** A part has a face, an edge or a corner only where the solid has one on that side of the plane.

**What is built on it**

12. **A face of a part is a place to work**, as a solid's is. A face the solid had keeps its number and its coordinates. What was built in it is undefined while the plane has cut that face away whole, and comes back with it. The cut face is the plane's own sheet, and no second plane is put beside it.
13. **The cut's corners and sides are the section's** (intent 020): taken by a tap, named by where they are on the solid.
14. **A flat part is a solid to cut again**, by Section and by Cut, and a corner of such a section keeps its name through every drag.
15. **A round part is not cut again.** Section, Cut and Intersection say so in words and make nothing.
16. **The five transforms of space image a part**, flat or round, as the same side of the image plane of the image solid. The two planar transforms refuse it as they refuse a solid.

**Round solids (the last stage)**

17. **A cone, a cylinder and a sphere are cut as a prism is**: a frustum, a wedge, a cap. Volume and both surfaces hold for every position of the plane, through every shape of the section.
18. **A round part is drawn as a round solid is**: its outline, which is the view's, its ends and its cut, and one even tint.

**Standing**

19. **Phone first.** Taps only; no part of this needs a second finger or a precise one.
20. **Nothing else moves.** A document with no part paints, hit-tests, drags and saves as on `main`: goldens and bytes identical. Format version 4 stays.

## Design

### The cut of a mesh (`section.dart`, space kernel)

`sectionCut` already classes every vertex above or below the plane and finds the cut of every crossed edge. A new `cutPolyhedron` beside it uses the same classing and the same cut points, to the bit, and returns the mesh of one side:

- **its vertices**: the solid's on that side, then the cuts;
- **its loops**: each loop of the solid clipped to that side, in the solid's own direction, and the section's loops as the cut face. A loop that is not convex can come out in several, paired along the cut line as `sectionCut` pairs them;
- **for each loop the face it belongs to**, and **for each vertex a name**.

The classing of a vertex at height zero is the section's: above first, below when that finds nothing. So the part and its section never disagree about a plane through a corner or along a face. A side is nothing when no vertex of the solid is strictly on it.

**Volume without an outward side.** No reader of a polyhedron asks which way a face looks, and a part's volume has no closed form. `meshVolume` orients the loops consistently by walking from loop to loop across shared edges, sums `vector area · corner ⁄ 3`, and takes the size of the sum for each connected piece. The two sides share the cut face in opposite senses, so their sum is the whole's by construction.

### Faces and loops, and names for vertices (`GeoPolyhedron`)

Today a polyhedron's `faces` are fixed for its lifetime and each is one loop. A part's are neither. The contract is loosened in the way `polygonLoops` loosened a polygon's (intent 020), with defaults that leave a prism and a pyramid as they are:

| Member | Default | A part |
|---|---|---|
| `faces`, `edges` | as now, fixed | the loops and edges of the mesh, rebuilt at each recompute |
| `faceCount` | `faces.length` | the source's, and one for the cut face: fixed |
| `faceOfLoop(loop)` | the loop itself | the source's face the loop was clipped from, or the cut face |
| `faceFrame`, `faceAnchor`, `faceSheet` | as now | the source's, by face number, null while no loop of that face is left; the plane's for the cut face |
| `vertexName(index)` | the index | see below |
| `strokesOwnEdges` | false | true |

Each reader of `faces`, `edges` and `faceVertices` is gone through and sorted into those that want loops (the painter, the screen ink, the hiders, the cut) and those that want faces (`FacePlane`, `FaceAreaMeasurement`, the face under a tap, a section's sides).

**A vertex's name.** Intent 020 names a section's corner by the edge of the solid it is on, as two vertex numbers. A part's vertices come and go, so their place in the list is no name. A vertex the solid had keeps the solid's name. A cut vertex is where an edge between face *g* and face *h* meets the cut face *k*, and its name is a number computed from *g*, *h* and *k* alone, above every name the root solid has. Three planes meet in one point, so no two vertices share one; and since a part's faces keep their numbers, the name is the same at every recompute, in every session, and at any depth of cutting. `SectionPolygon` names its corners through `vertexName` and its sides through `faceOfLoop`; for a prism and a pyramid both are the identity.

### `PolyhedronPart(solid, plane, side)`

A `GeoPolyhedron` over another. `side` is +1 for the side the plane's normal points to and −1 for the other. Its parents are the plane and the solid; its surface is the sum of its loops' areas; its centre the mean of its vertices.

### Round parts (`round_shape.dart`, `RoundPart`)

`RoundShape` is sealed, and gains one case: `CutRoundShape(whole, origin, normal)`, a sphere, a cone or a cylinder and a half-space. Every switch over the shape then fails to compile until it has an arm, which is how the sites are found. `span` and `contains` are the whole's, clipped.

`RoundPart(solid, plane, side)` is a `GeoRoundSolid` with that shape; a null plane is the base plane, as for `RoundSection`. Its measures:

| | Volume | Surface |
|---|---|---|
| Sphere | the cap's `πh²(3r − h)⁄3` | `2πrh` and the cut's disc |
| Cone | a third of: the kept base times the height, and the section's area times the apex's distance from the plane, signed by which side the apex is on. Exact: the side of a cone carries no flux from its apex | the side by integration round the rim between the cut's rim corners, as intent 020 integrates an arc; the kept base; the section |
| Cylinder | the height times the integral over the base disc of how much of each line of the side is kept, which is linear and clamped: areas and first moments of circular segments, in closed form | the same |

The section's area is `RoundCut`'s, which is exact.

**Drawn.** The region is the hull of the cut's outline, the kept arcs of the rims and the kept part of the whole's silhouette; a part of a convex solid is convex. The strokes are the whole's outline clipped to the side, the kept rim arcs and the cut. It hides through its `span`, as a cone does.

### The tool (`cut_tool.dart`)

Like Section: each tap is read for the kind still missing among everything under it. Two things are new.

- **The side.** `ToolInput.surfacePointOn(solid)`: the point of the solid's surface nearest the viewer under the tap, filled in by the canvas from the ink the hit test already has. The side is the sign of its height over the plane. A point on the plane to rounding takes the side the viewer is on.
- **A tap on a part** with nothing held makes `(its solid, its plane, the other side)`.

The commit is one `MacroCommand`: the section when missing (`newSolidCut`), the part, and a change of attributes that hides the solid and the segments between its corners (the function intent 026 already uses to find a solid's edges).

Space menu "Cut a solid", shortcut `X Z`.

### Transforms

`TransformImages` builds a solid again over the images of what it rests on. A part's image is `Part(image of its solid, ImagePlane of its plane, side)`, with the side turned when the transform turns the plane's normal against its frame. The image of the solid is made hidden and without edges, as the source is after a cut, and the image plane hidden.

### The save format

Two types, `PolyhedronPart` and `RoundPart`, each with its two parents and `side`. An older build refuses an unknown type, so the version stays 4.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first, taps only | Two taps make a part, one more its other; a face of a part is tapped as a face. Widget tests by touch at 400×800, and a look |
| The two volumes add up to the whole | Both sides are cut from one classing and one set of cut points, and share the cut face. Tested on seeded random solids over star-shaped bases to 1e-12, and at each fixture through a drag from end to end and out |
| The figure never lies: no sliver, nothing gone early | The section's exact classing, with no band about the plane. A side is nothing only when no vertex is strictly on it. Tested at a corner of the solid exactly, at 1e-15 and at 1e-6 |
| A part's faces can be worked in; what was built stays on its face | A face keeps the source's number and frame; a `FacePlane` over the part is undefined while the face has no loop |
| 2D costs nothing; uncut solids paint as now | The new members default to what a prism and a pyramid are. Goldens unmoved |
| Existing files open unchanged; an older build refuses the new kinds | Two unknown types; no fixture in `test/fixtures` touched |
| Standing rules | Kernel and kinds are pure Dart; one command a tap; every public member tested; nothing is stored but the three numbers a gesture sets |

## Decisions to take at approval

1. **The cut hides the solid's edges as well as the solid, and the part strokes its own.** The edges are objects of their own, and left alone they would run on past the cut: a frustum would show its pyramid's edges up to the apex. The other choice is to hide the solid only and let the part stroke nothing. The cost of this one: a kept stretch of an edge is no object, so a tool takes its two ends.
2. **The tool makes the section.** It is what the cut's corners and sides are taken from, and what fills the cut. The other choice is to leave it to the Section tool.
3. **A tap on a part makes the other part.** The solid is hidden by then and cannot be tapped.
4. **A part that is nothing is undefined, not a solid of volume 0.** A ratio written in a text shows nothing while the plane is off the solid.
5. **Lateral area leaves out the cut face.**
6. **Round parts are imaged by the transforms too.** At acceptance they were to be refused; the image plane intent 026 built makes them the same one line as flat ones.
7. **`X Z`.** `X J` and `X Q` are also free.

## Areas of concern

- **Which side is "above" is the plane's frame.** A plane through three points turns its normal over when one is dragged across the line of the other two. The plane is undefined at that instant and comes back as the same plane with the part on the other side. A point placed in such a plane mirrors in the same way today.
- **The loosened contract.** A reader that takes a loop for a face, or the other way round, compiles. Every reader is listed at the step that changes the contract, as intent 020 listed the readers of `polygonVertices`.
- **Orienting a mesh that touches itself.** A plane through a corner leaves edges of no length, and a part in pieces that touch along an edge has an edge with four loops. `meshVolume` must give the same number either way; tested at those positions.
- **A part's own edges and the hidden ink.** They lie in its faces and in the faces of the other part. The margin that keeps a face from hiding what lies in it has to hold for both.
- **The tap's side through something in front.** A solid tapped through a plane's patch is still the solid under the finger; the point is on the solid, not on the patch.
- **A cylinder cut nearly along its axis, a cone nearly through its apex.** The closed forms change branch there. Tested across each.
- **The image of a part leaves a hidden solid and a hidden plane in the document.** They are in the tree, as the source is after a cut.

## Not in this spec

What the intent leaves out. Also: a line meeting a part; a part's kept stretch of an edge as an object to tap; a section or a second cut of a round part; choosing what the cut hides after the fact; moving the two parts apart.

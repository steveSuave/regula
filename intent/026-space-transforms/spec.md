# Spec: objects of space can be moved, mirrored and turned

Written 2026-12-31 from [intent](intent.md), accepted the same day with its five proposals as written, and with one addition: a selection that holds objects of space is a figure (intent 027) · Status: approved 2026-12-31 with the plan; the four open questions answered as proposed, except that the two new tools get shortcuts

## The rule

**Intent 027's rule holds in space.** The image of a figure is built from the images of its points: every point gets one transform point, and everything else is built again, as the same kind, over the images of what it rests on. A solid is built again as the solid tools build one: its corners, the edges the source has, then the solid.

Three things are new, and each is there because the rule needs it:

- **Two kinds of image point**: mirrored in a plane, and turned about a line.
- **Two kinds of image point that exist take a value in space**: reflected in a point, and dilated. `TranslatedPoint` did already.
- **One kind of plane, `ImagePlane`**: the image of a plane, or of the base plane, under a transform. It is what a tapped plane becomes, and what lets the app *know* that the image of a flat base is flat.

## Requirements

1. **A tap on a solid, a sphere or a plane never starts a point behind it.** With a transform that cannot take the object, the tap is refused and says why. The exception is ground: the active plane itself, and the face of a solid that is being worked in.
2. **Translate, Reflect in a point and Dilate take objects of space**: a point wherever it is, a segment, ray or line, a polygon, an angle, a plane, a sphere, a pyramid and a prism. The parameter taps (centre, vector) take any point, and an empty tap still places one in the active plane.
3. **Reflect in a plane** (Space menu, `X F`): the object, then the plane. A face of a solid is a plane for this. A point in the mirror by construction is its own image.
4. **Rotate about a line** (Space menu, `X W`): an angle from the dialog Rotate uses, then the object, then any line, segment or ray. A point on the axis by construction is its own image.
5. **A positive angle turns anticlockwise as the viewer sees it when the axis is tapped**, and is stored about the line's own direction, so turning the camera afterwards changes nothing. An axis seen exactly side-on has no such sense, and the line's own direction decides.
6. **The image is the same kind as the source.**

   | Source | Image |
   |---|---|
   | A point | One transform point |
   | `Segment`, `Ray`, `LineThroughTwoPoints`, `Polygon`, `VertexAngle` | The same kind over the images of its points |
   | Any plane | `ImagePlane` of it |
   | `Sphere` | `Sphere` over the images of its centre and its point |
   | `Pyramid` | `Pyramid` over the images of its base and apex; for a base of four or more, in the `ImagePlane` of the base's plane |
   | `Prism` | `Prism` likewise, with the far corners as `PrismTool` makes them (translations of the image base) |
   | A circle, arc or conic lying in a plane (stage 5) | The same kind, in the `ImagePlane` of its sheet |
   | `Cone`, `Cylinder` (stage 5) | The same kind over the image of its base circle and of its apex or top |

7. **A line or plane that rests on another object is built again when that object is in the figure**, as in 027: `ParallelLine`, `PerpendicularToPlaneLine`, `PlaneIntersectionLine`. Alone, it has no image.
8. **The image of a flat base is flat by construction.** `liesIn` learns one theorem: a point lies in `ImagePlane(Q, T)` when it is the image under `T` of a point that lies in `Q`, or lies in `Q` and is held in place by `T`. "The same `T`" is decided from parent ties and the stored number, never from positions.
9. **An image point stays in the plane it did not leave**: the reflection or dilation of a point of a plane about a centre in that plane lies in it, as a translation's already does. Planar tools working in that plane take such an image.
10. **A selection with objects of space is a figure** for the five transforms of requirements 2 to 4. The chip counts it as in 027. Reflect in a line and Rotate about a point keep to the active plane's sheet, as today.
11. **What has no image is refused by a tap and counted in a figure**: sections, measurements, texts, loci; a circle or round solid before stage 5; under Reflect in a line or Rotate about a point, anything not in the active plane. The refusal names the tool of space that would do it.
12. **One command, one undo**, shared points imaged once, an image that exists is used again, and the image follows every drag: all as in 027.

Unchanged: every gesture in a planar document, and the bytes it saves; Reflect in a line and Rotate about a point; the save format's version.

## Design

**Space transforms in the kernel.** `lib/domain/projective/space/space_transform.dart`: a similarity of space as a linear part and a shift, with constructors for a translation, a point reflection, a homothety, a reflection in a `Plane3` and a rotation about a `Line3`, applied to a position and to a `PlaneFrame`. Euclidean, as every document with space content is.

**The image points.**

- `CentralReflectionPoint` and `HomotheticPoint` take `TranslatedPoint`'s gate: while a parent has no value in the common sheet, the value is taken in space. A planar degeneracy stays undefined as it was.
- `PlaneReflectedPoint(point, mirror)` and `AxisRotatedPoint(point, axis, angle)` have no sheet and are defined whenever their parents are. A turn about a line whose points coincide is undefined; one about a line a hair long is a real turn.
- Each of the five answers `spaceTransform`, the map it applies, through one interface. `ImagePlane` and the `liesIn` theorem read it.

**`ImagePlane(source, transform, parameters)`.** `source` is a plane, or none for the base plane. The rest is what a transform point holds: the kind of transform, its mirror, axis, centre or vector as parents, and its angle or ratio. Its frame is the source's frame carried by the transform, so a figure has the same coordinates in the image plane as in the source, times the ratio's size. That is why stage 5 needs no rule for orientation: an arc, a sector and a tangent's branch read the same in both.

A tapped plane's image is drawn as any plane. One made for a solid's base, or in stage 5 for a circle's sheet, is committed hidden: the base is its picture.

**Circles and round solids (stage 5).** A circle has a value only in a sheet. Its image is the same kind in the `ImagePlane` of its sheet, over `ChartPoint` adapters of the images of its points; requirement 8 is what lets those adapters exist. A cone or a cylinder then stands on that circle.

**The tool.** `ObjectTransform` gains `reflectInPlane` and `rotateAboutLine`. The tool says its scope: `ToolScope.space` for the five transforms that work in space, `ToolScope.plane` for the other two. With the space scope it is handed every hit as it is, so it applies the ground rule itself (one function, beside `planeTargetOf`, which already has it) and makes no point from an unplaced tap. `TransformImages` does all the building, for a tap and for a figure.

**Requirement 1 for the two planar transforms.** `PlaneScope` passes over a solid as ground. It now also says what it passed over (`ToolInput.seenThrough`: the top hit, when that was a solid, a sphere or a plane's patch and not ground). The transform tool reads it where it would otherwise start a free point. No other tool reads it, so no other tool changes.

**The turn's sense.** `ToolInput.viewDirection`, null outside the 3D view. The tool compares it with the axis's direction when the axis is tapped and stores the angle with the sign that follows.

**The notifier** offers the whole selection to a tool of space scope, and the active sheet's to the others.

**The save format.** Three new types: `PlaneReflectedPoint`, `AxisRotatedPoint` (with its angle), `ImagePlane` (with its transform and number). An older build refuses an unknown type, so the version stays 4.

*Rejected: the image plane as a `ThreePointPlane` over three image points.* The base plane has no three points of its own, and a circle of fixed radius rests on one. It would also need the source plane found again from the points, which `liesIn` cannot do without the whole construction.

*Rejected: carrying objects into the active plane through adapters where they lie in it, and raw otherwise.* Two paths for one gesture, and a centre that is an adapter of a corner is not recognised as that corner.

*Rejected: Reflect in a line and Rotate about a point reaching into space* (a half turn, a turn about the plane's normal). Decided in the intent: a turn about a line is asked for by name.

## Intent constraints

| Constraint | How it is met |
|---|---|
| Phone first | Taps only; the angle and the ratio from the dialogs of today |
| 2D does not change | In a planar document the space scope hands the tool exactly what the plane scope did; the two point kinds take a space value only when a parent has none in the sheet. The 40 tool tests and the fixtures' byte round trips pass untouched |
| The figure never lies: a flat base by construction | Requirement 8; a solid whose image base is not known flat is undefined, as a source is |
| Existing files open unchanged; an older build refuses the new kinds | Three new type names, no change to a stored key |
| Project rules | The kernel, the kinds and `TransformImages` are domain code with tests; one `MacroCommand` per gesture |

## Acceptance fixtures

The intent's five, as tests through the notifier and the command stack, each with a drag of a base corner and of the mirror, axis or centre, and one undo:

1. A cube mirrored in a face: a prism of the same volume; the four corners of that face are their own images.
2. A square pyramid mirrored in its base: one new point, and eight side faces between the two solids.
3. A regular tetrahedron turned 120° about an altitude: each image corner on a source corner, to rounding.
4. A solid dilated by k, for k = 2 and k = −½: volume times |k|³.
5. Mirrored twice in one plane, and turned by an angle and back: every corner where it began, to rounding.

## Open questions carried

All four were answered at approval, 2026-12-31: the first, second and fourth as proposed.

- **The selection as a figure of space (requirement 10)** was my addition at acceptance. Say so if it should wait.
- **An older build that reads version 4** opens a file with a point reflected or dilated in space and shows that point, and what is built on it, as undefined: missing, not misplaced. Milestone 3 of intent 004 did the same when `Polygon` and `TranslatedPoint` took space values. Proposed: no bump.
- **Shortcuts for the two new tools.** Answered at approval: they get them. `X F` for Reflect in a plane and `X W` for Rotate about a line, two of the `X` chords still free, listed in the cheat sheet with the Space menu's others.
- **A hidden `ImagePlane` under each image solid with a base of four or more** shows in the object tree and with hidden objects shown. The other choice is scaffolding like `FacePlane`, never listed; then a tapped plane's image needs a second kind or a flag.

## Areas of concern

- **The `liesIn` theorem** is the one piece of reasoning here that a wrong answer would turn into a lying figure. Its "same transform" test is tested against pairs that differ in one parent or one number, and a property test drags sources and checks every image corner's height over the image plane.
- **The space scope hands the tool the active plane's own patch and the face being worked in.** The ground rule must match `planeTargetOf`'s exactly, or an empty tap inside a face takes the solid.
- **A turn's sense is read once, from the camera.** A test fixes the camera on each side of an axis and checks the stored sign.
- **Stage 5's adapters** make the image of a planar figure heavier than its source: one hidden plane and one adapter per point.

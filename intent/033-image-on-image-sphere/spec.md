# Spec: the image of a point on a sphere is on the image of the sphere

Written 2027-01-01 from [intent](intent.md) · Status: approved with the intent (express)

## What is there today

- `onSphere(point, sphere)` in `space_incidence.dart` answers from parent ties: a point the sphere is drawn through, a corner of the solid it is around, a line's meet with it, a point glued to it, a point on one of its circles, an adapter of one of these. It has no arm for an image.
- A sphere has no image kind. `TransformImages` builds the same kind again over the images of its points (`Sphere`, `FourPointSphere`, `DiameterSphere`, `FixedRadiusSphere`), or over the image of its solid (`CircumscribedSphere`, `InscribedSphere`). So **the image of a point a sphere is drawn through is already on the image sphere**: it is a point the image is drawn through. What is missing is every other arm.
- A tangent plane is imaged as an `ImagePlane`, like any plane (the intent's first open question: it is not built again). The image is in the right place and does not know what it touches.
- `liesIn` knows that two images are of one map by `TransformSignature`: the kind, the parent objects by identity, the number by equality (the intent's second open question).

## Requirements

1. **`onSphere(P′, T)` is true when there is a map σ and a sphere S such that `T` is the image of `S` under σ, and `P′` is the image under σ of a point that is on `S` by construction.** The point of `S` is found by the arms `onSphere` has today.
2. **"The image of a point under σ"** is an image point (`SpaceImage`) whose signature equals σ and whose `imageOf` is that point, or that point itself when σ holds it in place by construction (`TransformSignature.holdsInPlace`). This is `liesIn`'s test for an `ImagePlane`, and the only test.
3. **"The image of a sphere under σ"** is read from parents, as `TransformImages` builds it:
   - a `Sphere`, a `DiameterSphere` or a `FourPointSphere` whose points are, one for one and in order, the images under σ of the other's;
   - a `FixedRadiusSphere` whose centre is the image of the other's centre and whose radius is the other's times what σ multiplies lengths by: the absolute value of a homothety's ratio, one for the rest. The product is compared by equality, being the expression the builder wrote it by;
   - a `CircumscribedSphere` or an `InscribedSphere` of a pyramid or a prism whose base corners and apex, or top, are one for one the images of the other solid's. A part, and any other solid, is not known.
4. **All five maps of space are taken**: translation, reflection in a point, homothety, reflection in a plane, rotation about a line. Each maps a sphere to a sphere and a point of it to a point of the image; none is left out by name.
5. **The Tangent plane tool takes such a point**, with no change to the tool: it asks `onSphere`.
6. **A tangent plane transformed with its sphere is a tangent plane.** When the build holds an image of the plane's sphere and the image of the touching point is on it by requirement 1 or by being drawn through, the image is `SphereTangentPlane(image sphere, image point)`. The image of the touching point comes with it, as the points of a sphere come with a sphere. Otherwise the image is an `ImagePlane` as today: the plane tapped alone, or a point whose image is not known to be on the image sphere. No stray point is added in that case.
7. **No file change.** Every kind made exists, and a tangent plane over an image sphere and an image point is saved and read as any tangent plane.
8. **No answer from positions.** Nothing here reads a coordinate.

## Design

- In `space_incidence.dart`, after the existing arms, `_isImageOn(point, sphere)`:
  - the candidate maps: the point's own signature when it is a `SpaceImage`, and the signatures of the image points among what `sphere` is built over (for a point the map holds in place, which carries no signature of its own);
  - for each, the point's source under it (requirement 2), the spheres that source is on by a tie that names one (`PointOnSphere.sphere`, `LineSphereIntersectionPoint.sphere`, the sphere of a circle a `PointOnObject` or an `IntersectionPoint` is on, through a `ChartPoint`), and whether `sphere` is the image of one of them (requirement 3).
  - The arms "drawn through" and "corner of the solid" need nothing: the image is drawn through the image point.
- `isSphereImage(image, of, map)` is public in the same file, with tests of its own.
- In `transform_images.dart`, a `SphereTangentPlane` case before the `GeoPlane` case of `_rebuild`.

## Constraints of the intent

| Constraint | How it is met |
|---|---|
| Sound before complete; yes only for the same transform with the same parameters | Requirements 2 and 3: signature equality, parents by identity; tests that a different centre, a different ratio, a different kind and a sphere that is the image of another sphere all say no |
| A dilation is not an isometry and still maps spheres to spheres | Requirement 4; the fixed radius is scaled (requirement 3) |
| No file changes | Requirement 7; a round trip of what the tool builds |

## Open questions carried over

- **Does the tangent plane have an image today?** As an `ImagePlane`, which knows no sphere. Requirement 6.
- **How are two images known to be of the same transform?** `TransformSignature` equality, `liesIn`'s test.
- **Express**: yes.

## Areas of concern

- **The image of an image.** `P″` on `T″`, both images of images: the source `P′` is on `T′` only by this theorem, and its tie names no sphere, so the search finds no `S`. Refused, which is the safe side. Written in the plan's "what this left" if it stays so.
- **`SphereTangentPlane` reads `onSphere` once**, at construction. Every tie this reads is a final field, so once is enough.
- **A fixed radius under a dilation** rests on a product of two doubles being computed the same way twice. If the builder's expression changes, the test of requirement 3 fails and says so; the answer errs to no.

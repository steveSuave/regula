# Intent: the image of a point on a sphere is on the image of the sphere

Author: SLevantis, drafted with Claude · Status: accepted 2027-01-01 (express), the three open questions answered as proposed

## Problem

A point glued to a sphere is on it by construction, so the Tangent plane tool takes it. When the sphere and the point are reflected, turned or moved together, the image point does lie on the image sphere, and the app does not know it: the image is a point's image like any other. The Tangent plane tool refuses it as a point that only happens to be there.

The same holds for every point the app knows to be on a sphere: one it is drawn through, a line's meet with it, a point on one of its circles.

## Proposed outcome

1. **The image of a point that is on a sphere by construction is on the image of that sphere by construction**, under the transforms of space and when both images come from the same transform.
2. **The Tangent plane tool takes it**, and so does anything else that asks `onSphere`.
3. **A figure transformed whole carries its tangent planes**: the image of a tangent plane is the tangent plane at the image point.

**Not in this intent**

- Knowing more than the ties say: a point that is on a sphere by a theorem and not by how it was made is still refused.
- Incidence in planes and on lines under a transform, which `liesIn` already handles.
- The image point being draggable on the image sphere. It is the image of a point that is dragged.

## Affected users and systems

- Anyone who reflects or turns a figure with a sphere in it.
- `onSphere` in `space_incidence.dart`, the transform maps it can ask, `transform_images.dart` for the tangent plane's image.

## Constraints

- **Sound before complete.** `onSphere` answers from parent ties and never from positions. The new arm must say yes only when the point's image and the sphere's image are of the same transform with the same parameters.
- **A dilation is not an isometry**, and still maps a sphere to a sphere and a point of it to a point of the image. A transform that did not would have to be left out by name.
- **No file changes.** This is knowledge, not a kind.

## Open questions, to answer at acceptance

- **Does the tangent plane have an image today?** If it is built again over the image sphere and the image point, outcome 3 follows from outcome 1. The spec checks.
- **How are two images known to be of the same transform?** `liesIn` answers this for planes. Proposed: the same test.
- **Is this an express intent?** Proposed: yes.

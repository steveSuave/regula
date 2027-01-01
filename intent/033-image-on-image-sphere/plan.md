# Plan: the image of a point on a sphere is on the image of the sphere

Written 2027-01-01 from [spec](spec.md) · Status: approved with the intent (express), in progress · Branch: `intent-033-image-on-image-sphere`

## Files that change

- `lib/domain/construction/space_incidence.dart`: `onSphere`'s new arm, `isSphereImage`.
- `lib/domain/tools/transform_images.dart`: the image of a `SphereTangentPlane`.
- `test/domain/construction/image_on_sphere_test.dart` (new), `test/domain/tools/transform_images_test.dart` or a file beside it for the tangent plane, a Tangent plane tool test, a codec round trip.
- `docs/DECISIONS.md`: a bullet under §"A transform of space images a figure of space".
- `intent/README.md`, this plan.

Not touched: the codec, any kind, `test/fixtures`, `test/v1_oracle`.

## Order of work

1. **`onSphere` knows an image.** `isSphereImage` and the new arm. Tests: each of the five maps with a point glued to a sphere; each sphere kind; each tie (a line's meet, a point on a cut circle, a crossing on one, an adapter); a point the map holds in place; and the refusals (another centre, another ratio, another kind of map, the image of another sphere, a point that is an image and a sphere that is not). The Tangent plane tool takes the image point and makes a plane that touches.
2. **A tangent plane's image is a tangent plane.** The `_rebuild` case. Tests: with its sphere, under each map, the image is a `SphereTangentPlane` that touches the image sphere through a drag of the source point; alone it is an `ImagePlane` as before; no stray point when it falls back; done twice it adds nothing; a save and a load of what was built.
3. **The close.** DECISIONS, README, the gate, a look in the browser, merge, the workflows.

One commit a step.

## Risks

| Risk | What is done about it |
|---|---|
| A yes that is not true through a drag | Every yes is checked by dragging the source and measuring the image point's distance from the image sphere's centre |
| An existing image of a tangent plane changes kind | Only when its sphere is in the figure; the existing transform suites run unedited first |
| A document saved with the new image is refused on load | A round trip of what the tool builds, as DECISIONS asks of every new image |

## Proof

- The gate at each step: `flutter analyze && flutter test && flutter test --platform chrome test/web`.
- `git diff main --stat -- test/fixtures test/v1_oracle` is empty; no golden moves.
- The look: release build in headless Chrome, a sphere with a point on it and its tangent plane, reflected in a plane; the Tangent plane tool on the image point.

## Progress and gotchas

- **Before the plan** (2027-01-01): a sphere's image is the same kind over image points, so the "drawn through" arm already holds for images. A tangent plane's image is an `ImagePlane` (`transform_images.dart`, the `GeoPlane` case).

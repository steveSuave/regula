# Plan: the image of a point on a sphere is on the image of the sphere

Written 2027-01-01 from [spec](spec.md) · Status: done 2027-01-01 (express) · Branch: `intent-033-image-on-image-sphere`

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
- **Baseline** (2027-01-01): analyze clean, 6,309 VM tests.
- **Step 1, done.** `onSphere` is its old arms or `_isImageOn`; `isSphereImage` is public and tested.
  - **The map is found from the point or from the sphere.** An image point carries its signature. A point the map holds in place carries none, so the signatures of the image points the sphere is built over are tried too. That is what makes a sphere dilated from a point of itself pass through that point by construction.
  - **The source's sphere is found from the source**, by the ties that name one. No search of the construction, which `onSphere` does not have.
  - **`FreePoint.position` is null for a lifted point.** A test that nudges free points of space reads `chartPosition`.
- **Step 2, done.** `_rebuildTangentPlane` in `transform_images.dart`.
  - **The image of the touching point is made before it is known to be wanted**, since `onSphere` is asked of the very object the image sphere may be drawn through. When the answer is no, the entry and the new point are taken back, so the fallback adds the `ImagePlane` and nothing else (tested).
  - **A departure from the plan: `transform_equivalence.dart` changed too.** `SphereTangentPlane` joined the kinds `equivalentExisting` covers, or the same transform done twice would have stacked a second tangent plane on the first.
- **Step 3, done: the intent is closed (2027-01-01).** DECISIONS, the README.
  - **The gate**: analyze clean, 6,353 VM tests, 64 browser tests; no golden moved; `test/fixtures` and `test/v1_oracle` untouched.
  - **Looked at** in a release build in headless Chrome, dark theme, 1280×800: a document holding a sphere, a point glued to it, its tangent plane, a mirror, and their images as the builder makes them. It loaded, kept both tangent planes on the way through the tab's stored document, and drew each plane's patch at its sphere.
  - **Not looked at**: the Tangent plane tool tapped on an image point in a browser (its chord is shifted, which the headless rig does not deliver; a domain test covers it, and no presentation code changed); the transform tool making the image by taps; touch; the light theme; a drag of the source point in a browser.

## What this left

- **The image of an image.** A point reflected twice with its sphere is on the second image and is refused: the first image's tie names no sphere for the search to start from. It would take `onSphere` asking about a sphere described by its kind and points and not held as an object.
- **A sphere around or inside a part** has no known image, as a part has no corners that are objects.
- **The image point is not dragged on the image sphere**, as the intent said.

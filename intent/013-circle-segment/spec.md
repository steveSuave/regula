# Spec: a circle segment tool

Written 2026-12-25 from [intent](intent.md) · Status: approved with the intent (express)

## Requirements

1. **`CircleSegment extends Arc`**, parents `[start, via, end]`, nothing overridden. It is an arc closed by its chord, so the carrier, the extent, incidence, area, the label anchor, glued points and intersections are an arc's. What closes the outline is asked by kind, and a `CircleSegment` arm goes before every `Arc` arm that draws, hits, measures, names, images or saves it.
2. **Outline**: the arc and the chord, one closed path, so a dash runs on round the corners. Hit test, hidden ink, label obstacles and marquee containment agree with it.
3. **Fill**: the region between arc and chord, on the side of `via`. `hasFill` admits the kind; Arc stays out.
4. **Very large radii** (three points nearly on a line) fill what a small one would: the disc's visible part, cut by the chord. The side is read from the sign of the sweep, never from a sampled point, because the arc's rise over the chord can be under a pixel.
5. **Length** is arc plus chord, in `LengthMeasurement` and in `perimeter` text. **Area** is Arc's.
6. **Tool**: `ThreePointTool` with `buildCircleSegment`, which bakes in `PolygonTool.defaultFillAlpha`. Menu row "Circle segment (start, via, end)" after Sector; shortcut `G ⇧ S`.
7. **Transforms** image it through its three points, as an arc, under all of them. The image takes the source's fill, or it would look like a chord.
8. **Codec**: type `CircleSegment`, no params, no version bump. An older reader refuses an unknown type, so nothing is misread (DECISIONS §"The version field is a requirement").

## Areas of concern

- Because the kind *is* an `Arc`, a site that misses it compiles and treats it as an open arc. The sites were found by listing every `Arc` in `lib/`; each has a test.

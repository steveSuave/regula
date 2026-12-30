# Spec: a section is something to build on

Written 2026-12-30 from [intent](intent.md) · Status: approved 2026-12-30 with the [plan](plan.md)

## Requirements

**Corners and sides**

1. **A tap on a corner of a section, with any tool that takes a point, takes that corner as a point.** It is made by the tap, in the command of what the tool builds, and is a point like any other from then on: named, styled, hidden, deleted, measured from. A second tap on the same corner takes the same point.
2. **A tap on a straight side, with any tool that takes a line, takes that side as a segment.** The Point tool glues a point to it. This holds for a polygon's sides, a round section's chord across an end, and the lines of the side in a triangle and a parallelogram.
3. **A point already there keeps the tap.** A corner is offered only when no existing point is in reach.
4. **With no tool, and with Hide, Delete and Name Points, a tap on a section is what it is today.** Nothing is made by looking.
5. **A corner is named by where it is on the solid, never by its place in the list.** When the plane leaves that place, the corner and what was built on it are undefined, and come back when the plane does. It never becomes another corner.
6. **A side is named by the face it is in**, and stays the same side while the plane crosses that face, through a change of the section's side count.

**Perimeter**

7. **The Distance tool, on a first tap on a section, gives its perimeter**: a section polygon tapped inside, a round section on its curved edge. It is a measurement like a circle's length.
8. **A text's `perimeter` takes every section.** `len` and `radius` still refuse a round section.
9. **A perimeter with a curved edge is right to the digits shown and beyond**: a relative error under 1e-12.

**Several pieces**

10. **A section in several pieces is one object, drawn whole**: each piece outlined, filled, dashed where hidden, and picked.
11. **Its area and its perimeter are the sums over the pieces.**
12. **It is named for what it is now**: "Section: 2 pieces", beside the "Section: hexagon" there is.

**Standing**

13. **Phone first**: taps only; a corner's reach is a point's.
14. **Nothing else moves.** A document with no corner, no side and no section in pieces paints, hit-tests, drags and saves as on `main`: goldens and bytes identical. Format version 4 stays.

## Design

### The cut knows where its corners came from (`section.dart`, space kernel)

`sectionLoops` already names every cut by the solid's edge `(i, j)` it is on, then throws the names away. A new `sectionCut` keeps them and `sectionLoops` becomes its projection, with the same output to the bit:

- each loop is a list of corners; a corner carries its point and **every** edge whose cut merged into it (several at a corner of the solid);
- each side carries the face it runs in.

Nothing else in the kernel changes: the classing of vertices, the merge at rounding scale and the orientation are as they are.

### One new kind: `SectionCorner`

A `GeoPoint` on the section's sheet, in the plane's coordinates, with the section as its one parent and a name:

| Name | On | Is |
|---|---|---|
| `edge(i, j)` | a prism or a pyramid | where the plane cuts that edge of the solid |
| `rim(end, k)` | a cone or a cylinder | where the plane's line in that end's plane crosses the rim; `k` is 0 for the first along `plane normal × end normal` |
| `sideEnd(side, k)` | either | the end of a side: see below. Scaffolding (`isInternal`), like an adapter |

It is defined exactly when the section is and has a corner of that name now, and its position is that corner's, to the bit. So it is on the section's outline and not near it.

**Through a corner of the solid.** Take a plane rising past a vertex V where edge e comes up from below and edges f and g go on above. Below V the section has a corner on e. At V, to rounding, the cuts at V merge into one corner that carries the names of the edges the classing counts as cut; above V it has corners on f and g. The point named `edge(e)` moves continuously up e, reaches V, and is undefined above it. The points named `edge(f)` and `edge(g)` are undefined below and start at V. No name ever answers with a position that another name's corner left: that is the intent's "it does not jump", and the classing of a vertex at height zero decides only which side of one exact position a name ends on.

**The order on a rim.** `plane normal × end normal` is continuous while the plane is not parallel to the end, and a plane parallel to an end has no chord in it. So between two positions with a chord the order cannot flip without the corners first being gone.

### A side is a `Segment` over two corners named for it

No new line kind. `Segment` is tested for by class at some thirty sites, and each would need an arm; a segment between two points is what every tool, the painter, the hidden ink and the codec already know.

A side has a number: for a polygon the face index; for a round section 0 for the chord in the base, 1 for the chord in the far end, 2 and 3 for the lines of the side through `rim(base, 0)` and `rim(base, 1)`. Its two ends are `sideEnd(side, 0)` and `sideEnd(side, 1)`: for a face in order along `plane normal × face normal`; for a chord in the rim's order; for a line of the side, the base first.

- **Why not the `edge` corners as ends.** The side in a face would then die each time the plane passed a vertex of the solid, while the side is plainly still there. Named for the face, it lives while the plane crosses the face.
- **Why not `rim` corners as ends of a cone's side lines.** A `rim` corner is there for a parabola too, and a segment from it to the apex would be a line the section does not have. A `sideEnd` is there only while its side is.
- **A face that is not convex can hold two stretches of one section.** A side named for that face is then undefined: the face does not say which. The corners are still named by their edges, and the Segment tool joins them.

A tap on a side makes three objects in one command, the two ends and the segment; only the segment shows. An end is left out of a saved file when nothing but scaffolding hangs from it, as an adapter is.

### The tap: parts that are not objects yet are hit-tested as if they were

A corner must be picked as a point is and a side as a segment is: by the same reach, the same distance, the same depth. So the hit test is given them. For a tool that builds, the canvas tests, beside the figure, every corner and straight side of a visible section that is not an object yet (`offeredSectionParts`): a `SectionCorner`, or a `Segment` over its two ends, under a placeholder id. They come back ranked among the real hits with no rule of their own.

`PlaneScope.adapt`, which already holds objects that ride in the tool's commit (adapters, a face's plane), then adopts each offered hit: it gives it a real id, holds it, and `commit` adds those the built object hangs from, as it does adapters. Two rules are the scope's:

- **A point of the figure in reach keeps the tap.** No corner is offered beside it, whichever is nearer.
- **The Point tool takes an offered corner from any plane**, as it takes a line of space: the corner is a point where it is. It is new to the tool (`resolvePoint` says `isNew`), so one tap with the Point tool makes it.
- **The Point tool takes a side from any plane too** (added at the look, stage A). The place along the side is read off the screen, as on a line of space, and the point is glued in the side's own sheet. No other tool and no other line of another plane gets this.

From there the scope's own rules apply: on another sheet a corner or a side reaches a planar tool through `ChartPoint` and `ChartLine`, and `liesIn` learns that they lie in the section's plane and, for a polygon, in the face. A tool that only acts on what is tapped, and a tap with no tool, are given no offers.

**Departure from the first draft of this spec**, found at step 4: the scope was to ask the canvas which part was under the tap and put a side "just ahead of its section". That ranks a side behind every other line. In the default 3D view an edge of the cube lies over a side of its hexagon on screen, and that side could not be taken at all.

**The hit test, one change.** A round section ranks as a curve where the tap is on its curved edge, and as a region where it is only on a straight one. Without that a side could never be tapped: the section, a curve, would outrank its own side, a line.

### Perimeter

- **`LengthMeasurement` takes a section.** Its doc already says a closed region reads its perimeter, as a sector does. Polygon: the loops' lengths. Round: chords plus arcs.
- **An arc's length** is a sum over its `ConicPiece`s, each integrated by Gauss–Legendre on halves until two levels agree to 1e-13. A piece is a rational quadratic, smooth, with no singular point on it.
- **The Distance tool's first tap** takes a section as it takes a circle. The carve-out that sent a round section to the point ladder goes.
- **The anchor** is the section's centre of mass, where its area's text hangs; Declutter labels moves them apart, as for a circle.

### Several pieces

`GeoPolygon` gains `polygonLoops`: by default the one loop of `polygonVertices`, or none. `SectionPolygon` answers with every loop of the cut; its `polygonVertices` is the loop when there is one and null when there are several, and `isDefined` is "there is a loop".

So a reader that knows nothing of pieces sees an undefined polygon, which is today's answer, and never one piece of several. The readers that draw, pick and measure move to `polygonLoops`: thirteen files read `polygonVertices`, and each is gone through.

**No hole can occur.** A prism's section projects along the prism onto a part of its base cut by a strip, and a pyramid's from the apex likewise; a piece of a simple polygon cut by a convex set has no hole. The area is therefore the plain sum, and a test holds the loops apart on random solids.

### Sites that change

| Site | Change |
|---|---|
| `section.dart` (kernel) | `sectionCut`; `sectionLoops` over it |
| `round_section.dart` (kernel) | a `RoundCut`'s corners and sides by name; arc length |
| `SectionPolygon`, `RoundSection` | corners and sides by name; loops; perimeter |
| `SectionCorner` | new |
| `PlaneScope`, `section_parts.dart`, `point_resolution`, `space_incidence` | the offers and their adoption; an offered corner is a new point; two `liesIn` rules |
| `LengthMeasurement`, `AreaMeasurement`, `text_evaluator`, Distance tool | sections; sums over loops |
| Painter, screen ink, both hit tests, fit, patch, label anchor | loops; the round section's rank; the part under a tap |
| Codec, kind label, object tree | `SectionCorner`; "Section: 2 pieces"; a corner listed under Points |

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first; a corner does not steal the tap from a point | A corner is hit-tested as a point, with a point's reach; a point of the figure in reach wins. Widget tests by touch at 400×800, and a look |
| The figure never lies: a corner that is gone leaves what was built on it undefined | Names are places on the solid. Tested through a vertex of the solid from both sides, and at 1e-15 and 1e-6 from it |
| An area or a perimeter is of every piece, or is not given | Sums over `polygonLoops`; a reader not taught pieces sees undefined |
| Existing sections look, measure and save as now | `sectionLoops` unchanged to the bit; goldens and bytes identical; existing tests unedited |
| An older build refuses a file with the new kinds | `SectionCorner` is an unknown type to it. A polygon section as a length's subject is refused by its constructor |
| 2D costs nothing | `polygonLoops` is the one loop for every other polygon; the tap step returns at once when no section is under it |
| Standing rules | Kernel and kinds are pure Dart; one command a tap; every public member tested; no fixture in `test/fixtures` touched |

## Decisions taken at approval (2026-12-30)

1. **A side is a `Segment` over two hidden end points**, not a kind of its own. Three objects a side in the saved file, one in the tree.
2. **A side in a face that holds two stretches is undefined.** The U-shaped prism cut across both arms has such sides on its two U faces; its corners still work.
3. **Perimeter is the Distance tool's first tap on a section.** A tap inside a section polygon with that tool places a point today; it would give the perimeter. The other choice is a perimeter from the text function only.
4. **A round section's perimeter in an older build reads as undefined**, not as a refusal: `LengthMeasurement` of a `RoundSection` is a file that build can open. It shows no number, and no wrong one.
5. **A round section tapped on a straight edge ranks as a region.** A line crossing that edge now wins the tap there.

## Areas of concern

- **The tap step runs for every tool.** A tool that takes a section must still get it: Area reads all the hits and is safe; each tool that reads only the top hit is checked with a section's side on top.
- **Three objects in one commit.** Undo removes all three; a second tap on the side reuses them; a tool that resets drops them.
- **A corner on a sheet other than the active one.** It reaches planar tools through an adapter, which needs the `liesIn` rules to be right, and space tools as it is.
- **The pieces' order.** `sectionCut` gives loops in the order it finds them. Nothing may depend on which piece is first; the label and the anchor use all of them.

## Not in this spec

What the intent leaves out. Also: corners made for every section at once, a kind label for each piece, and a tap that picks one piece of several.

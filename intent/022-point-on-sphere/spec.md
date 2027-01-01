# Spec: a point that slides on a sphere

Written 2027-01-01 from [intent](intent.md) · Status: approved 2027-01-01 with the [plan](plan.md), its six decisions as recommended

The intent was accepted on 2027-01-01 with its three questions answered: one complex number is stored, in homogeneous form; a finger moves the point on the side it is on, and turning the view reaches the rest; and it is worth doing now.

## Requirements

**Placing** (stage A)

1. **With the Point tool, a tap on a sphere puts a point on it**, under the finger, on the side that faces the viewer. Any sphere: drawn from its centre, on a diameter, through four points, of a typed radius, around a solid or inside one.
2. **What is nearer the finger than the surface still wins**, in the order the Point tool has today: an existing point is taken, then a circle or a line within reach takes the point as its own. So a tap on a sphere's section circle glues to the circle, as it does now.

**Moving** (stage A)

3. **A drag moves the point over the surface**, under the finger while the finger is over the sphere, and on the outline, at the place nearest the finger, when it is not.
4. **The point stays on the side it was grabbed on.** A point on the far side is moved on the far side. Turning the view brings any place of the sphere to the front.
5. **No place on the sphere behaves differently from another**: the same travel of the finger moves the point as far at a pole as anywhere else.
6. **One drag is one command.** Undo and redo restore the stored value to the bit. A cancelled drag leaves the document as it was.

**Being a point** (stage A)

7. **The point follows its sphere.** Moved, grown, or changed by whatever defines it, the sphere carries the point in the same direction from its centre. A sphere that stops existing takes the point with it and gives it back where it was.
8. **Every tool takes it as a point**: segments, planes, spheres through it, distances, angles, texts, the transforms of space, Hide, Delete, Name points.
9. **It is on its sphere by construction.** The Tangent plane tool takes it with no complaint, and the coincidence probe moves it when it asks whether two points are always the same.
10. **A point on the far side of its sphere is drawn faint**, dot and name, so that it is not read as being in front.

**Placed by other tools** (stage B)

11. **A tool of space that makes a point where it is tapped makes it on a sphere when the sphere is tapped**: Segment, Line, Ray, the planes through points, the spheres, the solids' lifted tools that take any point. Today such a tap makes a point in the active plane behind the sphere.

**Standing**

12. **The invariant is changed in writing**, in CLAUDE.md and DECISIONS, in the commit that makes it true.
13. **Phone first, 2D untouched**: goldens and the saved bytes of existing documents are identical. The format version stays 4, and an older build refuses a file with the new type, as it refuses every unknown type.

## Design

### What is stored (`SphereParameter`)

The sphere is the complex projective line: a point of it is a pair `[z₀ : z₁]` of complex numbers up to a common factor. **The pair is stored with one of the two equal to one**, the larger one. That is one complex number `u` with `|u| ≤ 1`, and one bit, `pole`, that says which of the two it is.

| `pole` | The pair | Direction from the centre | Used when |
|---|---|---|---|
| 0 | `[u : 1]` | `(2 Re u, 2 Im u, |u|² − 1) / (|u|² + 1)` | the direction points down or level, `z ≤ 0` |
| 1 | `[1 : u]` | `(2 Re u, −2 Im u, 1 − |u|²) / (|u|² + 1)` | the direction points up, `z > 0` |

Each row is the stereographic picture seen from one pole, used only on the half of the sphere away from that pole. On that half the map stretches lengths by between 1 and 2, so nothing spins and nothing is lost. The point is `centre + radius × direction`.

Reading a direction `d` back: for `d.z ≤ 0`, `u = (d.x + i d.y) / (1 − d.z)` with pole 0; otherwise `u = (d.x − i d.y) / (1 + d.z)` with pole 1.

The [harness](harness/sphere_parameter_check.py.txt) (`python3`, about 10 seconds) checked this before any Dart, on 2,000,000 directions, 30% of them within 1e-17 to 0.1 of a pole and 30% within 1e-300 to 0.1 of the equator, where the two rows meet:

| Measured | Worst |
|---|---|
| The largest `|u|` | 1.0 |
| How far a read-back direction is from unit length | 3.3e-16 |
| A direction against what it reads back as | 5.0e-16 |
| A read-back direction against its own second trip | 5.8e-16 |

**A file may hold any finite `u`**, also one with `|u| > 1`: it names the same point its reciprocal names under the other pole, and is read there, since squaring a very large `u` as it stands would overflow. It is kept as written. Only a gesture normalises, and it writes what it read, which is inside the unit disc to rounding. A `u` that is not finite, or a `pole` that is not 0 or 1, is a format error.

*Rejected: a unit vector.* Three numbers for two freedoms, and a file could hold a vector that is not a unit. *Rejected: two angles.* The bad spots the intent rules out. *Rejected: one chart.* One complex number with no bit has a pole at infinity, where the stored number overflows.

### The axes are the world's

The direction is measured against the axes of space, not against anything of the sphere. A sphere is a centre and a radius and has no axes of its own. The ones it could borrow, its through point or its four points, would bring back a bad spot where that point is the pole, and would differ from kind to kind.

So a point keeps its compass direction on a sphere that moves or grows. It does not go round with a sphere whose through point is carried round the centre. This is the rule a point glued to a line already lives by: it keeps its parameter on the analytic form and does not stick to the points that defined the line.

### The kind (`PointOnSphere`)

A `GeoPoint` of space with no sheet, on the pattern of `LineSphereIntersectionPoint`: `spacePosition` and `spacePoint`, no `projPoint`, one parent, the `GeoSphere`. Its recompute is a pure function of the sphere and the stored parameter.

It is a kind of its own and not a `PointOnObject`. That class's parameter is a real number that tracing continues through complex values, that a locus sweeps and that two charts of a conic re-address. None of that applies here: space is real, so a frame is a static solve, as it is for a point sliding on an edge of space.

`Construction.setPointOnSphere(id, parameter)` is the one mutation, and `SetPointOnSphereCommand(from, to)` the one command. `MutableRoots` collects these points as roots and displaces `u` by the probe's scale; on the sphere that is a move of about the same size wherever the point is.

### Placing

The Point tool's scope passes over a sphere as if it were ground and says so in `ToolInput.seenThrough`. The resolution ladder gains one rung, after a curve within reach and before the free point: **when the tap was on a sphere, the point is made on it**, at `surfacePointOn(sphere)`, which is already the point of the surface nearest the viewer under the tap. In stage A the rung is asked by the Point tool only.

What this takes away: with the Point tool, a tap through a sphere no longer reaches the plane behind it. A point is put there by tapping beside the sphere and dragging, or with the sphere hidden.

### Moving (`SphereSlideSession`)

The sibling of `SpaceSlideSession`. The canvas reads where the pointer is on the sphere and hands the session a direction; the session previews by `setPointOnSphere`, and ends with one command or none.

The reading is a kernel function with no Flutter in it, `Sphere3.pointUnder(origin, view, near:)`: the view is orthographic, so the pointer is a line along the view direction. Where the line meets the sphere there are two points, and `near` picks the one the gesture began on. Where it misses, the answer is the point of the outline nearest the line. The two rules agree on the outline, so the point does not jump as the finger crosses it, in or out.

The finger grabs a point within reach and seldom exactly on it. The offset between the two on screen at the grab is kept for the whole drag, as a free point's is.

A pointer down on a `PointOnSphere` must reach this session before the general drag: a derived point dragged the general way carries its free ancestors, which here would move the sphere.

### The far side

A point is on the far side of its sphere when its direction from the centre points away from the viewer. That is a test on two vectors, with no depth margin and no flicker at the outline. Such a point is painted at reduced opacity, dot and name, and is hit and dragged like any other.

Nothing else changes in how points behind solids are drawn. Today they are drawn as if in front, and a tool that takes one says so (intent 018).

### The file

Type `PointOnSphere`, one parent, parameters `re`, `im` and `pole`. It is named among the kinds that need no sheet. The encoder stamps the version it stamps today.

### Not ruled out: cones and cylinders

The session, the command and the canvas reading are about "a direction on this sphere". A cone's or a cylinder's side needs a parameter of its own, an angle round the axis and a place along it, and that pair has no bad spot on a cylinder and one at a cone's apex. It would be a second kind with a second value type, beside this one. Nothing here is named or shaped so as to be in its way.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first | One tap places, one finger drags; no handle, no dialog |
| A drag has no bad spot | Two charts, each used on the half where it stretches lengths by at most 2; the harness's numbers |
| The picture is the truth | `pointUnder`: under the finger on the sphere, the nearest place of the outline off it; faint on the far side |
| One undoable command per drag, to the bit | `SetPointOnSphereCommand` holds both ends as stored; the preview is rolled back before it is applied |
| 2D costs nothing | A new kind, a new rung asked only when a sphere was tapped; goldens identical |
| Existing files open unchanged; an older build refuses the new kind | A new type name, version 4 |
| `lib/domain/` free of Flutter | The value type, the kind, the session and `pointUnder` are pure Dart |

## Decisions taken at approval (2027-01-01)

1. **The stored form is `u` with a pole bit**, as above. Recommended. It is what "one complex number in homogeneous form" comes to in a file.
2. **The axes are the world's.** Recommended, for the reasons above. The cost: the point does not turn with a sphere that is turned about its centre.
3. **With the Point tool, a sphere can no longer be tapped through.** Recommended: it is the intent's first outcome, and the other reading leaves no way to say which was meant.
4. **A kind of its own, not a wider `PointOnObject`.** Recommended. The cost: a locus cannot be driven by it, which the intent leaves out anyway.
5. **Stage B, the other tools of space.** Recommended. It is not in the intent's words beyond "any tool takes it as a point", and it changes what a tap on a sphere does for those tools. Without it a segment between two places of a sphere takes the Point tool twice first.
6. **The invariant's new words**, in CLAUDE.md: "a glued point's parameter (`PointOnObject`, a real number on a curve; `PointOnSphere`, a complex number on a sphere)". Three stored numbers stay three.

## Areas of concern

- **Switches over the kinds of point** that compile and go wrong in silence: the images of the transforms, the kind labels, the tree, the probe, the codec's list of kinds with no sheet (which caught `SphereCenter` in intent 019). The plan begins by listing them.
- **The outline is where the reading is least sure.** There a pixel of the finger is a long way on the surface, as it is for anything seen edge-on. The point stays under the finger; it is its depth that moves fast.
- **A very large sphere**, a million units across, has its outline far off the canvas. The reading is by the kernel function and not by the drawn outline, so it does not depend on the arc the painter draws.
- **A point on the far side is reachable through the sphere's front.** A tap meant for the front of the sphere, with no tool, may take a faint point behind it. Points have always been taken before surfaces.

## Not in this spec

What the intent leaves out: cones and cylinders, arcs of great circles, spherical triangles, a locus or a trace driven by the point. Also: a distance measured along the sphere, a point glued to a cut part of a sphere (a cap), typing the point's latitude and longitude, and the image of such a point being known to lie on the image of its sphere.

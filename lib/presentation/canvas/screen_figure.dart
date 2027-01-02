import 'dart:math' as math;
import 'dart:ui';

import '../../domain/construction/geo_object.dart';
import '../../domain/construction/line_clip.dart';
import '../../domain/construction/objects/circle_segment.dart';
import '../../domain/construction/objects/ray.dart';
import '../../domain/construction/objects/round_section.dart';
import '../../domain/construction/objects/sector.dart';
import '../../domain/construction/objects/segment.dart';
import '../../domain/construction/objects/spherical_triangle.dart';
import '../../domain/math/round_shape.dart';
import '../../domain/math/vec2.dart';
import '../../domain/math/vec3.dart';
import '../../domain/projective/conic_shape.dart';
import '../../domain/projective/space/plane_frame.dart';
import '../../domain/projective/space/sphere_triangle.dart';
import 'canvas_viewport.dart';
import 'label_anchor.dart';
import 'large_radius_arc.dart';
import 'plane_patch.dart';
import 'round_outline.dart';

/// Sampling flatness (screen px) of a conic's chord chain. Coarser than
/// the painter's: a label obstacle and a hit target need the ink's
/// *shape*, not its antialiasing — the same reason a circle here is a
/// 12–48-gon.
const double _conicFlatness = 3;

/// Whether a defined [object] is drawn from its space value: it has no
/// value in its sheet (a lifted point, a segment to one), so the planar
/// painter, hit tester and label anchor have nothing to read.
bool drawnInSpace(GeoObject object) => switch (object) {
  GeoPoint() => object.position == null,
  GeoLine() => object.line == null,
  GeoPolygon() => object.polygonLoops.isEmpty,
  // An angle of space (intent 004, milestone 4): its marker is in the
  // plane of its two arms, which is no sheet.
  GeoAngle() => object.angle == null,
  // And a measurement of space: its text hangs from a point of space.
  GeoMeasurement() => object.anchor == null,
  GeoPlane() || GeoSolid() => true,
  _ => false,
};

/// A triangle on a sphere as [viewport] sees it (intent 031): the part
/// that faces the viewer and the part that faces away, each as a screen
/// polygon, empty when there is none. Their common edge runs along the
/// sphere's outline. What the painter tints and the hit test asks.
({List<Offset> near, List<Offset> far}) sphericalTriangleParts(
  CanvasViewport viewport,
  SphereTriangle triangle,
) {
  final towards = viewport.towardsViewer;
  // One point every two degrees at most, and closer on a sphere drawn
  // large: a chord is then within a tenth of a pixel of its arc.
  final radiusPx = viewport.worldToScreenLength(triangle.radius);
  final step = radiusPx.isFinite && radiusPx > 400
      ? math.pi / 90 * math.sqrt(400 / radiusPx)
      : math.pi / 90;
  List<Offset> seen(Vec3 facing) => [
    for (final point in triangle.partFacing(facing, step: step))
      viewport.spaceToScreen(point),
  ];
  return (near: seen(towards), far: seen(-towards));
}

/// Where a space-drawn [object] hangs its label, or null when it is not
/// one (see [drawnInSpace]).
Vec3? spaceLabelAnchor(GeoObject object) => switch (object) {
  GeoPoint() => object.spacePosition,
  Segment(:final spaceStart?, :final spaceEnd?) =>
    (spaceStart + spaceEnd) * 0.5,
  Ray() => object.spaceStart,
  GeoLine() => object.spaceLine?.anchor,
  SphericalTriangle(:final triangle) => triangle?.middle,
  GeoPolygon(:final spaceVertices?) =>
    spaceVertices.reduce((sum, vertex) => sum + vertex) /
        spaceVertices.length.toDouble(),
  GeoAngle() => object.spaceAngle?.vertex,
  GeoMeasurement() => object.spaceAnchor,
  GeoPlane() => object.labelAnchor,
  // A sphere's centre is a point with a name of its own, and the
  // sphere's would be printed on top of it (seen in the stage A look).
  // It hangs from the surface instead, up and to one side.
  GeoRoundSolid(shape: SphereShape(:final centre, :final radius)) =>
    centre + const Vec3(0.6, 0, 0.8) * radius,
  // A cone's and a cylinder's hang half way up the rise, off the axis:
  // the centre of the base has its own name, and so may the far point.
  GeoRoundSolid(shape: final DiscSolidShape shape) =>
    shape.centre + shape.rise * 0.5 + shape.u * (0.6 * shape.radius),
  GeoSolid(:final spaceCentre?) => spaceCentre,
  _ => null,
};

/// How far past the canvas a very large sphere's outline is ink, in
/// pixels: past the reach of a tap at the edge.
const double _largeRimMargin = 64;

/// A line of space as the screen sees its parameter: where parameter 0
/// is drawn and how far one unit of it travels, or null when the line
/// has no space frame or is seen so nearly end-on that a pointer cannot
/// name a point of it (one unit of it travels less than
/// [spaceLineAxisFloor] of the scale).
///
/// The point of the drawn line nearest a pointer is the point of the
/// line nearest the pointer's view ray, because under a parallel
/// projection the shortest way between the two is across the view. So
/// this axis is all a tap or a drag needs to glue a point to an edge
/// that lies in no plane (intent 004, milestone 3).
({Offset origin, Offset perUnit})? spaceLineScreenAxis(
  CanvasViewport viewport,
  GeoLine line,
) {
  final frame = line.spaceParameterFrame;
  if (frame == null) {
    return null;
  }
  final origin = viewport.spaceToScreen(frame.origin);
  final perUnit =
      viewport.spaceToScreen(frame.origin + frame.direction) - origin;
  if (perUnit.distance < spaceLineAxisFloor * viewport.worldToScreenLength(1)) {
    return null;
  }
  return (origin: origin, perUnit: perUnit);
}

/// The parameter, in [line]'s space frame, of the point of it drawn
/// nearest [pointer]; null as [spaceLineScreenAxis] is.
double? spaceLineParameterAt(
  CanvasViewport viewport,
  GeoLine line,
  Offset pointer,
) {
  final axis = spaceLineScreenAxis(viewport, line);
  if (axis == null) {
    return null;
  }
  final along = pointer - axis.origin;
  return (along.dx * axis.perUnit.dx + along.dy * axis.perUnit.dy) /
      axis.perUnit.distanceSquared;
}

/// The marker of an angle of space as points of space: the vertex,
/// then the rim from the first arm to the second (intent 004, milestone
/// 4). Null when [object] has no space angle.
///
/// The marker lies in the plane of the two arms at the object's marker
/// radius, taken in world units at the camera's scale, so it is
/// foreshortened with the figure: a right angle seen at a slant is the
/// parallelogram a textbook draws. A right angle's rim is the square's
/// three other corners, at 0.7 of the radius like the planar marker's;
/// any other is an arc in steps of at most 10°.
List<Vec3>? spaceAngleMarker(CanvasViewport viewport, GeoAngle object) {
  final angle = object.spaceAngle;
  if (angle == null) {
    return null;
  }
  final radius = viewport.screenToWorldLength(
    object.attributes.angleMarkerRadius,
  );
  final measure = angle.measure;
  if ((measure - math.pi / 2).abs() <= defaultEpsilon) {
    final side = 0.7 * radius;
    return [
      angle.vertex,
      angle.vertex + angle.arm1 * side,
      angle.vertex + (angle.arm1 + angle.arm2) * side,
      angle.vertex + angle.arm2 * side,
    ];
  }
  final steps = math.max(2, (measure / (math.pi / 18)).ceil());
  return [
    angle.vertex,
    for (var i = 0; i <= steps; i++)
      angle.vertex + angle.directionAt(measure * i / steps) * radius,
  ];
}

/// How far behind a round solid's surface, as a fraction of the depth
/// there, a flat end may be computed and still be the surface: the two
/// are the same number by different routes.
const double faceSurfaceSlack = 1e-9;

/// The foreshortening below which a line of space is too nearly end-on
/// to pick a point of: the edge-on floor of a plane, for a line.
const double spaceLineAxisFloor = 0.05;

/// One object's ink on the screen, as the painter draws it
/// (`GeometryPainter._drawObject`): a [dot] for a point, [segments] for
/// everything stroked (curves as chord runs), a [fill] outline for a
/// region whose interior belongs to the object, and an [anchor] for an
/// object that is only text.
///
/// This is the one place a kind is turned into screen geometry outside
/// the painter. The label declutter builds its obstacles from it and the
/// space view's hit test measures against it (intent 004, milestone 2),
/// so neither has its own idea of where an object is. Later categories —
/// sampled curves and surfaces — arrive as the same primitives.
class ScreenInk {
  Offset? dot;
  final List<(Offset, Offset)> segments = [];
  List<Offset>? fill;

  /// The other pieces of a region in several: a section of a solid that
  /// is not convex (intent 020). Empty for everything else.
  final List<List<Offset>> moreFills = [];
  Offset? anchor;

  /// For a space-drawn object, the camera depth at each end of each of
  /// [segments] and at [dot] (see `CanvasViewport.depthOf`). Null for an
  /// object on a sheet, whose depth under a pointer is the sheet's.
  List<(double, double)>? segmentDepths;
  double? dotDepth;

  /// For a plane, the camera depth of the plane under a pointer: what a
  /// tap inside its [fill] is compared by.
  double Function(Offset pointer)? fillDepth;

  /// For a solid, each face as a screen loop with the camera depth of
  /// its plane under a pointer, in the solid's own face order (intent
  /// 004, milestone 3). Empty for everything else.
  final List<({List<Offset> loop, double Function(Offset pointer) depth})>
  faces = [];

  /// The solid's face each of [faces] belongs to, for a part of a solid,
  /// whose faces can be in several loops, and for a part of a round
  /// one, which may keep none of an end (intent 021). Empty for every
  /// other solid, where a loop is its face.
  final List<int> faceIds = [];

  /// The face of a solid under [p] that is nearest the viewer, as the
  /// solid numbers its faces, or null when [p] is over none.
  ///
  /// A round solid has a curved side as well as its flat ends, and the
  /// side may be what is under [p]: a cone seen from above shows no
  /// base. Its [fillDepth] is the depth of its surface there, and a
  /// face deeper than that is behind the side and is not the one.
  int? faceAt(Offset p) {
    final loop = loopAt(p);
    return loop == null || faceIds.isEmpty ? loop : faceIds[loop];
  }

  /// [faceAt] as an index into [faces].
  int? loopAt(Offset p) {
    int? best;
    var bestDepth = double.negativeInfinity;
    for (var i = 0; i < faces.length; i++) {
      if (!_inside(faces[i].loop, p)) {
        continue;
      }
      final depth = faces[i].depth(p);
      if (depth > bestDepth) {
        bestDepth = depth;
        best = i;
      }
    }
    final surface = fillDepth;
    if (best != null && surface != null && fill != null) {
      final near = surface(p);
      if (bestDepth < near - faceSurfaceSlack * (1 + near.abs())) {
        return null;
      }
    }
    return best;
  }

  /// The nearest ink to [p]: its distance in pixels (infinite when
  /// there is no ink) and the camera depth there, larger for nearer.
  /// [sheetDepth] is the depth of the object's sheet under [p], which is
  /// the answer for any object drawn on it.
  ({double distance, double depth}) nearest(Offset p, double sheetDepth) {
    final region = fill;
    if (region != null &&
        (_inside(region, p) || moreFills.any((piece) => _inside(piece, p)))) {
      return (distance: 0, depth: fillDepth?.call(p) ?? sheetDepth);
    }
    final face = loopAt(p);
    if (face != null) {
      return (distance: 0, depth: faces[face].depth(p));
    }
    var best = double.infinity;
    var depth = sheetDepth;
    final d = dot ?? anchor;
    if (d != null) {
      best = (p - d).distance;
      depth = dotDepth ?? sheetDepth;
    }
    for (var i = 0; i < segments.length; i++) {
      final (a, b) = segments[i];
      final t = _nearestParameter(a, b, p);
      final distance = (p - (a + (b - a) * t)).distance;
      if (distance < best) {
        best = distance;
        final ends = segmentDepths?[i];
        depth = ends == null ? sheetDepth : ends.$1 + (ends.$2 - ends.$1) * t;
      }
    }
    return (distance: best, depth: depth);
  }

  /// The distance in pixels from [p] to the nearest ink.
  double distanceTo(Offset p) => nearest(p, 0).distance;

  static double _nearestParameter(Offset a, Offset b, Offset p) {
    final ab = b - a;
    final length2 = ab.distanceSquared;
    if (length2 == 0) {
      return 0;
    }
    return (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / length2).clamp(
      0.0,
      1.0,
    );
  }

  static bool _inside(List<Offset> polygon, Offset p) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i];
      final b = polygon[j];
      if ((a.dy > p.dy) != (b.dy > p.dy) &&
          p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }
}

/// The screen ink of a visible, defined [object] under [viewport].
/// [objects] is the whole construction, for line clipping.
///
/// A planar object is laid out in the planar frame (`viewport.flat`)
/// exactly as the label declutter always did, and each point is then
/// carried to the screen by the sheet map — so a circle under tilt is
/// the polygon of the ellipse it is drawn as, and with no tilt every
/// number is the one it was. A space-drawn object goes through
/// `spaceToScreen`.
ScreenInk screenInkOf(
  Iterable<GeoObject> objects,
  CanvasViewport camera,
  Size canvasSize,
  GeoObject object,
) {
  // An object on a plane's sheet is laid out through that plane's view;
  // for the base sheet, and for anything with no sheet, this is [camera].
  final viewport = camera.forObject(object);
  final ink = ScreenInk();
  if (drawnInSpace(object)) {
    _spaceInk(ink, objects, viewport, canvasSize, object);
    return ink;
  }
  final flat = viewport.flat;
  Offset map(Offset p) => viewport.sheetToScreen(p);
  void capsule(Offset a, Offset b) => ink.segments.add((map(a), map(b)));
  void chords(List<Offset> points) {
    for (var i = 0; i + 1 < points.length; i++) {
      capsule(points[i], points[i + 1]);
    }
  }

  switch (object) {
    case GeoPoint():
      ink.dot = map(flat.worldToScreen(object.position!));
    case Segment():
      capsule(
        flat.worldToScreen(object.start!),
        flat.worldToScreen(object.end!),
      );
    case Ray():
      final span = _clipSpan(objects, flat, object);
      if (span != null) {
        capsule(span.$1, span.$2);
      } else {
        // The painter's reach: far enough to cross the whole canvas.
        final start = flat.worldToScreen(object.start!);
        final along = flat.worldToScreen(object.throughPosition!) - start;
        if (along.distance > 0) {
          final direction = along / along.distance;
          final reach =
              (start.distance + canvasSize.width + canvasSize.height) *
              _reachGain(viewport);
          capsule(start, start + direction * reach);
        }
      }
    case GeoLine():
      final span = _clipSpan(objects, flat, object);
      if (span != null) {
        capsule(span.$1, span.$2);
      } else {
        final line = object.line!;
        final anchor = flat.worldToScreen(line.pointOnLine);
        final along =
            flat.worldToScreen(line.pointOnLine + line.direction) - anchor;
        if (along.distance > 0) {
          final direction = along / along.distance;
          final reach =
              (anchor.distance + canvasSize.width + canvasSize.height) *
              _reachGain(viewport);
          capsule(anchor - direction * reach, anchor + direction * reach);
        }
      }
    case GeoArc():
      final points = _branchPoints(
        flat,
        object,
        object.startAngle!,
        object.sweep!,
      );
      chords(points);
      if (object is CircleSegment) {
        capsule(points.last, points.first);
      }
    case Sector():
      final points = _branchPoints(
        flat,
        object,
        object.startAngle!,
        object.sweep!,
      );
      chords(points);
      final center = flat.worldToScreen(object.circle!.center);
      capsule(center, points.first);
      capsule(center, points.last);
    // Its edges. The inside takes no tap, as a filled circle's does not.
    case RoundSection():
      final points = [
        for (final p in roundSectionOutline(object.cut!, flat))
          flat.worldToScreen(p),
      ];
      chords([...points, points.first]);
    case GeoCircle():
      final circle = object.circle;
      if (circle == null) {
        // A conic with no centre and radius: its own visible arcs, at
        // the sampling density the box asks for — a hyperbola's two arms
        // give two chains, not one.
        final box = viewport.visibleWorldBox(canvasSize);
        final strokes = ConicShape.of(object.worldConic!).polylines(
          min: box.min,
          max: box.max,
          flatness: viewport.screenToWorldLength(_conicFlatness),
        );
        for (final stroke in strokes) {
          chords([
            for (final point in stroke.points) flat.worldToScreen(point),
            if (stroke.closed && stroke.points.isNotEmpty)
              flat.worldToScreen(stroke.points.first),
          ]);
        }
        break;
      }
      final center = flat.worldToScreen(circle.center);
      final radius = flat.worldToScreenLength(circle.radius);
      final n = (2 * math.pi * radius / 12).ceil().clamp(12, 48);
      chords([
        for (var i = 0; i <= n; i++)
          center +
              Offset(
                radius * math.cos(2 * math.pi * i / n),
                radius * math.sin(2 * math.pi * i / n),
              ),
      ]);
    case GeoAngle():
      _addAngleMarker(flat, object, chords);
    case GeoPolygon():
      final loops = object.polygonLoops;
      for (var k = 0; k < loops.length; k++) {
        final points = [
          for (final vertex in loops[k]) flat.worldToScreen(vertex),
        ];
        chords([...points, points.first]);
        final region = [for (final p in points) map(p)];
        if (k == 0) {
          ink.fill = region;
        } else {
          ink.moreFills.add(region);
        }
      }
    case GeoMeasurement() || GeoText():
      // Pure text: no ink but the label.
      ink.anchor = map(flat.worldToScreen(labelAnchor(object)));
    case GeoLocus():
      _addLocusRuns(flat, object, chords);
    case GeoPlane() || GeoSolid():
      // Never on a sheet: [drawnInSpace] sent it to [_spaceInk] above.
      break;
  }
  return ink;
}

/// How much farther an unbounded line must reach in the planar frame to
/// still cross the canvas once the sheet map has foreshortened it. 1
/// with no tilt.
double _reachGain(CanvasViewport viewport) =>
    viewport.isTilted ? 1 / viewport.sheetShrink : 1;

/// The ink of an object with no value in its sheet, from its space
/// value, with the camera depth at each end so a pointer can tell the
/// nearer of two that cross on screen.
void _spaceInk(
  ScreenInk ink,
  Iterable<GeoObject> objects,
  CanvasViewport viewport,
  Size canvasSize,
  GeoObject object,
) {
  final depths = ink.segmentDepths = [];
  void stroke(Vec3 from, Vec3 to) {
    ink.segments.add((
      viewport.spaceToScreen(from),
      viewport.spaceToScreen(to),
    ));
    depths.add((viewport.depthOf(from), viewport.depthOf(to)));
  }

  // How far, in world units, a line must run to cross the canvas from
  // anywhere on it, whatever its foreshortening.
  double reachFrom(Vec3 on, Vec3 unit) {
    final a = viewport.spaceToScreen(on);
    final perUnit = (viewport.spaceToScreen(on + unit) - a).distance;
    if (perUnit <= 0) {
      return 0;
    }
    return (a.distance + canvasSize.width + canvasSize.height) / perUnit;
  }

  switch (object) {
    case GeoPoint():
      final p = object.spacePosition;
      if (p != null) {
        ink.dot = viewport.spaceToScreen(p);
        ink.dotDepth = viewport.depthOf(p);
      }
    case Segment(:final spaceStart?, :final spaceEnd?):
      stroke(spaceStart, spaceEnd);
    case Ray(:final spaceStart?, :final spaceThrough?):
      final unit = (spaceThrough - spaceStart).normalizedOrNull;
      if (unit != null) {
        final reach = reachFrom(spaceStart, unit);
        if (reach > 0) {
          stroke(spaceStart, spaceStart + unit * reach);
        }
      }
    case GeoLine():
      final line = object.spaceLine;
      final on = line?.anchor;
      final unit = line?.direction.normalizedOrNull;
      if (on != null && unit != null) {
        final reach = reachFrom(on, unit);
        if (reach > 0) {
          stroke(on - unit * reach, on + unit * reach);
        }
      }
    case GeoAngle():
      // The wedge as the planar marker gives it: spokes, which cover its
      // interior cheaply, and the rim between their tips.
      final marker = spaceAngleMarker(viewport, object);
      if (marker != null) {
        for (var i = 1; i < marker.length; i++) {
          stroke(marker[0], marker[i]);
          if (i > 1) {
            stroke(marker[i - 1], marker[i]);
          }
        }
      }
    case GeoMeasurement():
      // Text at a point of space and, for a distance through the air,
      // the witness it is the length of (intent 004, milestone 4).
      final at = object.spaceAnchor;
      if (at != null) {
        ink.anchor = viewport.spaceToScreen(at);
        ink.dotDepth = viewport.depthOf(at);
      }
      if (object.witness case (final from, final to)) {
        stroke(from, to);
      }
    case SphericalTriangle(:final triangle?):
      // A triangle on a sphere (intent 031): its two parts as the camera
      // sees them are its region, and its three sides are ink for the
      // halo. Under a pointer it is as deep as the sphere's surface
      // there: the near side where the part that faces the viewer is,
      // the far side elsewhere.
      for (var i = 0; i < 3; i++) {
        final points = triangle.side(i);
        for (var k = 0; k + 1 < points.length; k++) {
          stroke(points[k], points[k + 1]);
        }
      }
      final parts = sphericalTriangleParts(viewport, triangle);
      final regions = [
        if (parts.near.isNotEmpty) parts.near,
        if (parts.far.isNotEmpty) parts.far,
      ];
      if (regions.isNotEmpty) {
        ink.fill = regions.first;
        ink.moreFills.addAll(regions.skip(1));
        final centre = viewport.spaceToScreen(triangle.centre);
        final centreDepth = viewport.depthOf(triangle.centre);
        ink.fillDepth = (pointer) {
          final off = viewport.screenToWorldLength((pointer - centre).distance);
          final rise = math.sqrt(
            math.max(0, triangle.radius * triangle.radius - off * off),
          );
          return ScreenInk._inside(parts.near, pointer)
              ? centreDepth + rise
              : centreDepth - rise;
        };
      }
    case GeoPolygon(:final spaceVertices?):
      // A loop over points of space (intent 004, milestone 3): its
      // outline, and its interior as the screen polygon. The depth under
      // a pointer is read off the plane of its first three vertices,
      // which is the loop's own plane whenever it has one.
      for (var i = 0; i < spaceVertices.length; i++) {
        stroke(spaceVertices[i], spaceVertices[(i + 1) % spaceVertices.length]);
      }
      ink.fill = [
        for (final vertex in spaceVertices) viewport.spaceToScreen(vertex),
      ];
      ink.fillDepth = _depthOver(viewport, spaceVertices);
    case GeoPolyhedron(:final spaceVertices?):
      // Its faces as regions, and its edges as ink for the halo, the
      // declutter and a tap that falls just outside a face.
      for (final (i, j) in object.edges) {
        stroke(spaceVertices[i], spaceVertices[j]);
      }
      for (var f = 0; f < object.faces.length; f++) {
        final corners = [for (final i in object.faces[f]) spaceVertices[i]];
        ink.faces.add((
          loop: [for (final corner in corners) viewport.spaceToScreen(corner)],
          depth: _depthOver(viewport, corners),
        ));
        if (object.strokesOwnEdges) {
          ink.faceIds.add(object.faceOfLoop(f));
        }
      }
    case GeoRoundSolid(:final shape?):
      // A region with a depth under the pointer, like a face, and its
      // outline as ink for the halo, the declutter and a tap that falls
      // just outside it.
      switch (shape) {
        case SphereShape():
          final outline = sphereOutline(viewport, shape);
          if (outline.radius > largeRadiusThreshold) {
            // What of it is on the canvas, as it is drawn: a chain round
            // the whole of it would have chords a canvas long.
            final arc = visibleRim(
              center: outline.centre,
              radius: outline.radius,
              size: canvasSize,
              margin: _largeRimMargin,
            );
            for (var i = 0; i + 1 < arc.length; i++) {
              ink.segments.add((arc[i], arc[i + 1]));
              depths.add((outline.depth, outline.depth));
            }
            final region = visibleDiscPolygon(
              center: outline.centre,
              radius: outline.radius,
              frame: Offset.zero & canvasSize,
              margin: _largeRimMargin,
            );
            if (region.isNotEmpty) {
              ink.fill = region;
              ink.fillDepth = (pointer) =>
                  sphereDepthUnder(viewport, shape, pointer);
            }
            break;
          }
          final chain = circleChain(outline.centre, outline.radius);
          for (var i = 0; i < chain.length; i++) {
            ink.segments.add((chain[i], chain[(i + 1) % chain.length]));
            depths.add((outline.depth, outline.depth));
          }
          ink.fill = chain;
          ink.fillDepth = (pointer) =>
              sphereDepthUnder(viewport, shape, pointer);
        case DiscSolidShape():
          // The grazing generators are its strokes; its picture is the
          // region; and its flat ends are faces, each a loop with the
          // depth of its plane, as a polyhedron's are.
          for (final (from, to) in outlineGenerators(
            shape,
            viewport.towardsViewer,
          )) {
            stroke(from, to);
          }
          ink.fill = discSolidRegion(viewport, shape);
          ink.fillDepth = (pointer) =>
              roundSpanUnder(viewport, shape, pointer)?.near ??
              viewport.depthOf(shape.centre);
          for (var face = 0; face < object.faceCount; face++) {
            final rim = rimPoints(shape, far: face != 0);
            ink.faces.add((
              loop: [for (final p in rim) viewport.spaceToScreen(p)],
              depth: _depthOver(viewport, rim),
            ));
          }
        case CutRoundShape():
          // A part: its strokes are its ink, its picture the region,
          // and what it keeps of each flat end, and the face the plane
          // made, are faces by the numbers the part gives them.
          final picture = roundPartPicture(viewport, shape);
          for (final chain in picture.strokes) {
            for (var i = 0; i + 1 < chain.length; i++) {
              stroke(chain[i], chain[i + 1]);
            }
          }
          if (picture.region.length >= 3) {
            ink.fill = picture.region;
            ink.fillDepth = (pointer) =>
                roundSpanUnder(viewport, shape, pointer)?.near ??
                viewport.depthOf(object.spaceCentre!);
          }
          for (final (:face, :loop) in picture.faces) {
            ink.faces.add((
              loop: [for (final p in loop) viewport.spaceToScreen(p)],
              depth: _depthOver(viewport, loop),
            ));
            ink.faceIds.add(face);
          }
      }
    case GeoPlane():
      final corners = planePatch(
        object,
        objects,
        minHalfExtent: viewport.screenToWorldLength(patchMinHalfExtentPx),
      );
      final frame = object.frame;
      if (corners == null || frame == null) {
        break;
      }
      for (var i = 0; i < corners.length; i++) {
        stroke(corners[i], corners[(i + 1) % corners.length]);
      }
      ink.fill = [for (final corner in corners) viewport.spaceToScreen(corner)];
      final centre = (corners[0] + corners[2]) * 0.5;
      ink.fillDepth = (pointer) {
        final picked = viewport.pickPlane(pointer, frame);
        return viewport.depthOf(picked == null ? centre : frame.lift(picked));
      };
    default:
      break;
  }
}

/// The point of [solid]'s surface under [pointer] that is nearest the
/// viewer, in space, or null when the pointer is over none of it, or
/// the face there is seen too nearly edge-on to pick (intent 021).
///
/// Read off the same ink a tap is tested against: the loop [ScreenInk]
/// finds, and the plane of its corners; for a round solid, where the
/// view ray enters it.
Vec3? surfacePointUnder(
  Iterable<GeoObject> objects,
  CanvasViewport viewport,
  Size canvasSize,
  GeoSolid solid,
  Offset pointer,
) {
  if (solid is GeoRoundSolid) {
    final shape = solid.shape;
    if (shape == null) {
      return null;
    }
    final camera = viewport.forObject(solid);
    final under = camera.spaceUnder(pointer);
    final inside = shape.span(under, camera.towardsViewer);
    return inside == null ? null : under + camera.towardsViewer * inside.$2;
  }
  if (solid is! GeoPolyhedron || !solid.isDefined) {
    return null;
  }
  final loop = screenInkOf(
    objects,
    viewport,
    canvasSize,
    solid,
  ).loopAt(pointer);
  if (loop == null) {
    return null;
  }
  final corners = solid.faceVertices(loop)!;
  for (var k = 2; k < corners.length; k++) {
    final frame = PlaneFrame.throughPoints(corners[0], corners[1], corners[k]);
    if (frame != null) {
      final at = viewport.pickPlane(pointer, frame);
      return at == null ? null : frame.lift(at);
    }
  }
  return null;
}

/// The camera depth, under a pointer, of the plane of a flat loop of
/// [corners]: read off the plane through the first three that are not
/// in line, and off the loop's centre when there are none or the plane
/// is seen edge-on.
double Function(Offset pointer) _depthOver(
  CanvasViewport viewport,
  List<Vec3> corners,
) {
  final centre =
      corners.reduce((sum, corner) => sum + corner) / corners.length.toDouble();
  PlaneFrame? frame;
  for (var i = 2; i < corners.length && frame == null; i++) {
    frame = PlaneFrame.throughPoints(corners[0], corners[1], corners[i]);
  }
  final plane = frame;
  if (plane == null) {
    return (_) => viewport.depthOf(centre);
  }
  return (pointer) {
    final picked = viewport.pickPlane(pointer, plane);
    return viewport.depthOf(picked == null ? centre : plane.lift(picked));
  };
}

/// A clipped line/ray's drawn stretch as screen endpoints, or null for
/// the full carrier (mirrors `GeometryPainter._clipSpan`).
(Offset, Offset)? _clipSpan(
  Iterable<GeoObject> objects,
  CanvasViewport viewport,
  GeoLine object,
) {
  if (object.attributes.lineClip == 0) {
    return null;
  }
  final span = lineClipSpan(objects, object);
  if (span == null) {
    return null;
  }
  return (viewport.worldToScreen(span.start), viewport.worldToScreen(span.end));
}

/// Screen points along a circle branch from [startAngle] through
/// [sweep], chord-sampled like the painted arc (world angles negate on
/// screen — here via the explicit y flip).
List<Offset> _branchPoints(
  CanvasViewport viewport,
  GeoCircle object,
  double startAngle,
  double sweep,
) {
  final circle = object.circle!;
  final center = viewport.worldToScreen(circle.center);
  final radius = viewport.worldToScreenLength(circle.radius);
  final n = (radius * sweep.abs() / 12).ceil().clamp(4, 48);
  return [
    for (var i = 0; i <= n; i++)
      center +
          Offset(
            radius * math.cos(startAngle + sweep * i / n),
            -radius * math.sin(startAngle + sweep * i / n),
          ),
  ];
}

/// The angle marker as capsules: the right-angle square's four edges, or
/// the wedge as spokes at ≤ 30° steps plus rim chords between the tips.
/// Spokes cover the wedge interior cheaply, and outside the sweep there
/// is no obstacle — so the reflex side of the vertex stays available,
/// exactly where an angle value reads best. Geometry mirrors
/// `GeometryPainter._drawAngleMarker` / `_rightAngleSquarePath`.
void _addAngleMarker(
  CanvasViewport viewport,
  GeoAngle object,
  void Function(List<Offset>) chords,
) {
  final angle = object.angle!;
  final vertex = viewport.worldToScreen(angle.vertex);
  final radius = object.attributes.angleMarkerRadius;
  if ((angle.sweep - math.pi / 2).abs() <= defaultEpsilon) {
    final side = 0.7 * radius;
    final d1 = angle.startDirection;
    final d2 = d1.rotated(angle.sweep);
    // World directions are y-up; the screen flips y.
    Offset corner(Vec2 d) => vertex + Offset(d.x, -d.y) * side;
    chords([vertex, corner(d1), corner(d1 + d2), corner(d2), vertex]);
    return;
  }
  final start = angle.startDirection.angle;
  final steps = math.max(2, (angle.sweep / (math.pi / 6)).ceil());
  final tips = [
    for (var i = 0; i <= steps; i++)
      vertex +
          Offset(
            radius * math.cos(start + angle.sweep * i / steps),
            -radius * math.sin(start + angle.sweep * i / steps),
          ),
  ];
  for (final tip in tips) {
    chords([vertex, tip]);
  }
  chords(tips);
}

/// A locus's non-null sample runs as chord polylines, decimated so a
/// long trace stays a few dozen capsules.
void _addLocusRuns(
  CanvasViewport viewport,
  GeoLocus object,
  void Function(List<Offset>) chords,
) {
  final run = <Offset>[];
  void endRun() {
    if (run.length > 1) {
      final stride = math.max(1, run.length ~/ 64);
      chords([
        for (var i = 0; i < run.length; i += stride) run[i],
        if ((run.length - 1) % stride != 0) run.last,
      ]);
    }
    run.clear();
  }

  for (final sample in object.samples!) {
    if (sample == null) {
      endRun();
    } else {
      run.add(viewport.worldToScreen(sample));
    }
  }
  endRun();
}

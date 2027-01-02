import 'dart:math' as math;

import '../math/expression.dart';
import '../math/polygon_math.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import '../projective/space/space_metric.dart';
import 'geo_object.dart';
import 'objects/arc.dart';
import 'objects/circle_segment.dart';
import 'objects/round_section.dart';
import 'objects/sector.dart';
import 'objects/segment.dart';
import 'objects/spherical_triangle.dart';
import 'text_template.dart';

/// The geometry side of the text tool's expression language (Phase 58):
/// binds names to [GeoObject]s and answers the accessors and bare-name
/// sugar over their live geometry. Everything unknown, mistyped or
/// currently undefined yields null — `TextTemplate.render` shows it as
/// `?` — so `ExpressionText.recompute` can never throw.
///
/// Migrated (Phase 112): point and circle accessors read the referenced
/// objects' projective views and project them into the chart here — every
/// expression value is a chart quantity (the metric boundary). A
/// reference that is complex or at infinity renders `?`, exactly like an
/// undefined one. `Segment.start`/`end` sugar stays on the kind's own
/// drawable-endpoint API (itself a projection of migrated parents).

const double _degPerRad = 180 / math.pi;

/// Resolves each of [names] to the object so named, in order.
///
/// Throws [FormatException] — shared by the dialog validator and the tool
/// — when a name matches nothing, or matches a text (texts are not
/// referenceable v1: nothing may ever depend on a text).
List<GeoObject> bindReferences(
  List<String> names,
  Iterable<GeoObject> objects,
) {
  final byName = <String, GeoObject>{};
  for (final object in objects) {
    final name = object.attributes.name;
    if (name.isNotEmpty) {
      byName.putIfAbsent(name, () => object);
    }
  }
  return [
    for (final name in names)
      switch (byName[name]) {
        null => throw FormatException("No object named '$name'"),
        GeoText() => throw FormatException(
          "Texts can't reference other texts ('$name')",
        ),
        final object => object,
      },
  ];
}

/// An [ExpressionEnv] over a fixed name → object binding (built once at
/// creation from the template's `referenceNames`, so later renames don't
/// change what a text measures).
///
/// **Texts read space** (intent 017). Each accessor reads its arguments
/// in their sheet when they share one and have values there, which is
/// every text of a planar document, and reads what it read before, to
/// the bit. When they do not — a point was lifted, or they were built in
/// different planes — it reads their places in space, by
/// `DistanceMeasurement`'s gate. Before that intent such a call rendered
/// `?`, or for points of two sheets a number that meant nothing: each
/// point's coordinates in its own plane, subtracted. `dist` also takes a
/// line or a plane in either place, and `volume`, `surface` and
/// `lateral` read a solid. Space is Euclidean, so everything read in
/// space is `?` under another geometry ([euclidean]).
class GeoObjectEnv implements ExpressionEnv {
  const GeoObjectEnv(this.bindings, {this.euclidean = true});

  final Map<String, GeoObject> bindings;

  /// Whether the document's geometry is Euclidean: the readings of
  /// space, and a distance to a line, exist only there.
  final bool euclidean;

  /// Bare-name sugar: a segment reads as its length, a measurement as its
  /// value, an angle as its degree measure. Other kinds have no obvious
  /// single number (a circle name could mean radius, circumference or
  /// area) and stay accessor-only.
  @override
  double? variable(String name) => switch (bindings[name]) {
    final Segment segment => _segmentLength(segment),
    GeoMeasurement(:final value) => value,
    GeoAngle(:final measure?) => measure * _degPerRad,
    _ => null,
  };

  @override
  bool isObjectFunction(String name) => objectFunctionNames.contains(name);

  @override
  double? objectFunction(String name, List<String> argNames) {
    final args = <GeoObject>[];
    for (final argName in argNames) {
      final object = bindings[argName];
      if (object == null) {
        return null;
      }
      args.add(object);
    }
    return switch ((name, args)) {
      ('dist', [final GeoPoint p, final GeoPoint q]) =>
        _onOneSheet([p, q])
            ? _distance(p.projPoint?.toVec2(), q.projPoint?.toVec2())
            : _inSpace((
                p.spacePosition,
                q.spacePosition,
              ), (ends) => ends.$1.distanceTo(ends.$2)),
      ('dist', [final a, final b]) => euclidean ? _spaceDistance(a, b) : null,
      ('len', [final Segment segment]) => _segmentLength(segment),
      ('volume', [final GeoSolid solid]) => euclidean ? solid.volume : null,
      ('surface', [final GeoSolid solid]) =>
        euclidean ? solid.surfaceArea : null,
      ('lateral', [final GeoSolid solid]) =>
        euclidean ? solid.lateralArea : null,
      // A section of a cone or a cylinder has an area and a perimeter;
      // it has no one length and no radius: see `LengthMeasurement`.
      ('area', [RoundSection(:final cut)]) => cut?.area,
      ('len' || 'radius', [RoundSection()]) => null,
      ('perimeter', [RoundSection(:final cut)]) =>
        euclidean ? cut?.perimeter : null,
      ('len', [final GeoCircle curve]) => _circleLength(curve),
      ('angle', [final GeoPoint a, final GeoPoint b, final GeoPoint c]) =>
        _onOneSheet([a, b, c])
            ? _angleDegrees(
                a.projPoint?.toVec2(),
                b.projPoint?.toVec2(),
                c.projPoint?.toVec2(),
              )
            : _spaceAngleDegrees(
                a.spacePosition,
                b.spacePosition,
                c.spacePosition,
              ),
      // A triangle on a sphere (intent 031): its area in square units,
      // and its angle excess as an angle, in degrees like every angle
      // here.
      ('area', [SphericalTriangle(:final area)]) => euclidean ? area : null,
      ('excess', [SphericalTriangle(:final triangle?)]) =>
        euclidean ? triangle.excess * _degPerRad : null,
      ('area', [GeoPolygon(:final polygonVertices?)]) => polygonSignedArea(
        polygonVertices,
      ).abs(),
      // A section in several pieces (intent 020): the sum over them.
      ('area', [GeoPolygon(:final polygonLoops)])
          when polygonLoops.isNotEmpty =>
        polygonLoops.fold<double>(
          0,
          (sum, loop) => sum + polygonSignedArea(loop).abs(),
        ),
      // A loop over points of space: `AreaMeasurement`'s reading of it.
      ('area', [GeoPolygon(:final spaceVertices?)]) =>
        euclidean ? vectorArea(spaceVertices).norm : null,
      ('area', [final GeoCircle curve]) => _circleArea(curve),
      ('radius', [GeoCircle(:final conic?)]) => conic.toCircleEq()?.radius,
      ('perimeter', [GeoPolygon(:final polygonVertices?)]) => _polygonPerimeter(
        polygonVertices,
      ),
      ('perimeter', [GeoPolygon(:final polygonLoops)])
          when polygonLoops.isNotEmpty =>
        polygonLoops.fold<double>(
          0,
          (sum, loop) => sum + _polygonPerimeter(loop),
        ),
      ('perimeter', [GeoPolygon(:final spaceVertices?)]) =>
        euclidean ? _loopLength(spaceVertices) : null,
      ('x', [final GeoPoint p]) => p.worldPoint(p.projPoint)?.x,
      ('y', [final GeoPoint p]) => p.worldPoint(p.projPoint)?.y,
      _ => null,
    };
  }

  /// A segment's length: between its ends in their sheet when they
  /// share one, and in space when they do not.
  double? _segmentLength(Segment segment) {
    if (_onOneSheet([segment.point1, segment.point2])) {
      return switch (segment) {
        Segment(:final start?, :final end?) => start.distanceTo(end),
        _ => null,
      };
    }
    return _inSpace((
      segment.spaceStart,
      segment.spaceEnd,
    ), (ends) => ends.$1.distanceTo(ends.$2));
  }

  /// [read] of two places in space, or null when either is missing or
  /// the geometry is not Euclidean.
  double? _inSpace((Vec3?, Vec3?) ends, double Function((Vec3, Vec3)) read) =>
      switch (ends) {
        (final a?, final b?) when euclidean => read((a, b)),
        _ => null,
      };

  double? _spaceAngleDegrees(Vec3? a, Vec3? vertex, Vec3? c) {
    if (!euclidean || a == null || vertex == null || c == null) {
      return null;
    }
    final angle = angleBetween(a - vertex, c - vertex);
    return angle == null ? null : angle * _degPerRad;
  }
}

/// Whether [points] have values in one sheet: they share it, and none
/// has left it. This is the gate `DistanceMeasurement` reads itself by.
/// A point that is complex or at infinity in its sheet still has a
/// value there, and what reads it stays undefined, as it always was.
bool _onOneSheet(List<GeoPoint> points) {
  final sheet = points.first.sheet;
  return sheet.exists &&
      points.every((p) => p.sheet == sheet && p.projPoint != null);
}

/// The distance between two objects of which at least one is a line or
/// a plane, as the measurement of that pair reads it (intent 017): a
/// point to its foot, two lines along their common perpendicular, and
/// for a plane the gap when the other is parallel to it and 0 when it
/// meets it. Null for a pair with no such distance, or while either is
/// undefined.
double? _spaceDistance(GeoObject a, GeoObject b) => switch ((a, b)) {
  (final GeoPoint p, final GeoLine l) || (final GeoLine l, final GeoPoint p) =>
    switch ((p.spacePosition, l.spaceLine)) {
      (final at?, final line?) => switch (footOnLine(at, line)) {
        final foot? => at.distanceTo(foot),
        null => null,
      },
      _ => null,
    },
  (final GeoLine l, final GeoLine m) => switch ((l.spaceLine, m.spaceLine)) {
    (final one?, final other?) => commonPerpendicular(one, other)?.distance,
    _ => null,
  },
  (final GeoPoint p, final GeoPlane q) ||
  (final GeoPlane q, final GeoPoint p) => switch ((p.spacePosition, q.frame)) {
    (final at?, final frame?) => frame.heightOf(at).abs(),
    _ => null,
  },
  (final GeoPlane p, final GeoPlane q) => switch ((p.frame, q.frame)) {
    (final one?, final other?) =>
      planeGap(one, other, other.origin)?.distance ?? 0,
    _ => null,
  },
  (final GeoLine l, final GeoPlane q) ||
  (final GeoPlane q, final GeoLine l) => switch ((l.spaceLine, q.frame)) {
    (final line?, final frame?) => switch (line.anchor) {
      final on? => linePlaneGap(line, frame, on)?.distance ?? 0,
      null => null,
    },
    _ => null,
  },
  _ => null,
};

double _loopLength(List<Vec3> vertices) {
  var sum = 0.0;
  for (var i = 0; i < vertices.length; i++) {
    sum += vertices[i].distanceTo(vertices[(i + 1) % vertices.length]);
  }
  return sum;
}

double? _distance(Vec2? p, Vec2? q) =>
    (p == null || q == null) ? null : p.distanceTo(q);

/// `LengthMeasurement` semantics: circumference for a full circle, arc
/// length for an arc, full perimeter for a sector (both
/// radii) and for a circle segment (its chord).
double? _circleLength(GeoCircle curve) {
  final circle = curve.conic?.toCircleEq();
  if (circle == null) {
    return null;
  }
  return switch (curve) {
    Sector(:final sweep?) => 2 * circle.radius + circle.radius * sweep,
    CircleSegment(:final sweep?) =>
      circle.radius * (sweep.abs() + 2 * math.sin(sweep.abs() / 2)),
    GeoArc(:final sweep?) => circle.radius * sweep.abs(),
    Sector() || GeoArc() => null,
    _ => 2 * math.pi * circle.radius,
  };
}

/// `AreaMeasurement` semantics: disc for a full circle, wedge for a
/// sector, the region the chord cuts off for an arc and a circle segment.
double? _circleArea(GeoCircle curve) {
  final circle = curve.conic?.toCircleEq();
  if (circle == null) {
    return null;
  }
  final r = circle.radius;
  return switch (curve) {
    Sector(:final sweep?) => r * r * sweep / 2,
    Arc(:final sweep?) => r * r * (sweep.abs() - math.sin(sweep.abs())) / 2,
    // An arc of another kind cuts off no flat region.
    Sector() || GeoArc() => null,
    _ => math.pi * r * r,
  };
}

double? _angleDegrees(Vec2? a, Vec2? vertex, Vec2? c) {
  if (a == null || vertex == null || c == null) {
    return null;
  }
  final u = a - vertex;
  final v = c - vertex;
  if (u.normSquared == 0 || v.normSquared == 0) {
    return null;
  }
  final cosine = u.dot(v) / (u.norm * v.norm);
  return math.acos(cosine.clamp(-1.0, 1.0)) * _degPerRad;
}

double _polygonPerimeter(List<Vec2> vertices) {
  var sum = 0.0;
  for (var i = 0; i < vertices.length; i++) {
    sum += vertices[i].distanceTo(vertices[(i + 1) % vertices.length]);
  }
  return sum;
}

import 'dart:math' as math;

import '../../math/circle_eq.dart';
import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/conic_matrix.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';
import 'great_circle_plane.dart';

/// The arc of a great circle between two points of a sphere (intent
/// 031): the path on the surface from one to the other.
///
/// A circle on the sheet of its [plane], about the sheet's origin, with
/// the sphere's radius, running counter-clockwise from angle 0 through
/// the plane's sweep. So it is a curve like any other: a point glues to
/// it and stays between its ends, a line and a plane meet its carrier,
/// its length is its radius times its sweep, and its ink is decided at
/// points of the curve, which is what dashes the half behind its own
/// sphere and leaves the near half alone.
///
/// Which of the two arcs it is, and how it keeps its side under a
/// finger, is the plane's to say (`GreatCirclePlane`).
class GreatCircleArc extends GeoArc {
  GreatCircleArc({required super.id, required this.plane, super.attributes}) {
    recompute();
  }

  final GreatCirclePlane plane;

  /// The sphere the arc is drawn on.
  GeoSphere get sphere => plane.sphere;

  /// The two ends, in the order the arc runs.
  GeoPoint get start => plane.start;
  GeoPoint get end => plane.end;

  ConicMatrix? _conic;
  CircleEq? _circle;
  double? _sweep;

  @override
  ConicMatrix? get conic => _conic;

  @override
  CircleEq? get circle => _circle;

  @override
  double? get startAngle => _sweep == null ? null : 0;

  @override
  double? get sweep => _sweep;

  @override
  Vec2? get startPosition => _circle?.pointAt(0);

  @override
  Vec2? get endPosition => switch ((_circle, _sweep)) {
    (final circle?, final sweep?) => circle.pointAt(sweep),
    _ => null,
  };

  /// Whether [point] is one of the arc's two ends.
  bool hasEnd(GeoPoint point) =>
      identical(point, start) || identical(point, end);

  /// The unit direction in space in which the arc leaves [at], one of
  /// its two ends, as it runs now: what an angle between two arcs is
  /// read between (intent 031, stage B). Null for a point that is
  /// neither end, and while the arc is undefined.
  Vec3? tangentAt(GeoPoint at) {
    final frame = plane.frame;
    final sweep = _sweep;
    if (frame == null || sweep == null) {
      return null;
    }
    // The arc runs anticlockwise in its frame from its start, at angle 0.
    if (identical(at, start)) {
      return frame.v;
    }
    if (identical(at, end)) {
      return frame.u * math.sin(sweep) - frame.v * math.cos(sweep);
    }
    return null;
  }

  @override
  Sheet get sheet => Sheet.of(plane);

  @override
  bool get isDefined => _circle != null;

  @override
  List<GeoObject> get parents => [plane];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _conic = null;
    _circle = null;
    _sweep = null;
    final frame = plane.frame;
    final ball = plane.sphere.sphere3;
    final sweep = plane.sweep;
    final radius = plane.radius;
    if (frame == null ||
        ball == null ||
        sweep == null ||
        radius == null ||
        !(radius > 0) ||
        !radius.isFinite ||
        !absolute.isEuclidean) {
      return;
    }
    _conic = kernelOrigin.conicToKernel(ball.sectionIn(frame));
    _circle = CircleEq(Vec2.zero, radius);
    _sweep = sweep;
  }
}

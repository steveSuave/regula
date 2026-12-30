// What it is for two figures to be the same figure, one of them moved: used
// by the tests of intent 025, which move a document, or the kernel's origin
// under it, and expect nothing to change but the move.

import 'dart:math' as math;

import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/conic_shape.dart';

/// Two positions agree within this, relative to the size of the figure, or
/// to how far the position is from the figure's middle if that is more.
///
/// It is the tolerance of a mistake and not of rounding. A meet that is
/// nearly a tangency turns a rounding of 1e-16 of the figure's size into
/// 1e-8 of it, wherever it is computed from, and several fixtures are built
/// on one; a value read beside the wrong origin is off by the size of the
/// origin. How many digits a figure keeps far from the world origin is what
/// the two reported figures test, in `drag_far_from_origin_test.dart`.
const _tolerance = 1e-6;

/// A locus is a polyline through its curve and is traced through the meets
/// above, so two samplings of one curve agree less closely still.
const _locusTolerance = 1e-3;

/// The middle of the figure and its size, which [_off] measures against.
/// Set by [differencesBetween] for the length of one comparison.
Vec2 _middle = Vec2.zero;
double _size = 1;

/// How far [moved] is from [still] moved, relative to how far out it is.
double _off(Vec2 still, Vec2 moved, Vec2 move) =>
    (moved - move).distanceTo(still) /
    math.max(_size, still.distanceTo(_middle));

double _off3(Vec3 still, Vec3 moved, Vec2 move) =>
    (moved - Vec3.base(move)).distanceTo(still) /
    math.max(_size, still.distanceTo(Vec3.base(_middle)));

double _offValue(double still, double moved) =>
    (moved - still).abs() / math.max(1, still.abs());

/// The worst of [_off] over two lists, infinite when they do not line up.
double _offAll(List<Vec2?> still, List<Vec2?> moved, Vec2 move) {
  if (still.length != moved.length) return double.infinity;
  var worst = 0.0;
  for (var i = 0; i < still.length; i++) {
    final a = still[i];
    final b = moved[i];
    if ((a == null) != (b == null)) return double.infinity;
    if (a != null && b != null) worst = math.max(worst, _off(a, b, move));
  }
  return worst;
}

/// How far two loci are from being the same curve: the furthest a sample of
/// either lies from the other's polyline. A locus is sampled where its curve
/// asks for it, so the two do not have the same samples, or as many.
double _offCurve(List<Vec2?> still, List<Vec2?> moved, Vec2 move) {
  final there = [for (final p in still) p == null ? null : p + move];
  var worst = 0.0;
  for (final (samples, curve) in [(there, moved), (moved, there)]) {
    for (final p in samples.nonNulls) {
      final off =
          _toPolyline(p, curve) /
          math.max(_size, (p - move).distanceTo(_middle));
      worst = math.max(worst, off);
    }
  }
  return worst;
}

/// The distance from [p] to the nearest stretch of [curve], which a missing
/// sample breaks.
double _toPolyline(Vec2 p, List<Vec2?> curve) {
  var best = double.infinity;
  for (var i = 0; i + 1 < curve.length; i++) {
    final a = curve[i];
    final b = curve[i + 1];
    if (a == null || b == null) continue;
    final ab = b - a;
    final t = ab.normSquared == 0
        ? 0.0
        : ((p - a).dot(ab) / ab.normSquared).clamp(0.0, 1.0);
    best = math.min(best, p.distanceTo(a + ab * t));
  }
  return best;
}

/// Why [moved] is not [still] moved, or null when it is.
String? _difference(GeoObject still, GeoObject moved, Vec2 move) {
  if (still.isDefined != moved.isDefined) {
    return still.isDefined ? 'is no longer defined' : 'has become defined';
  }
  if (!still.isDefined) return null;
  final off = switch ((still, moved)) {
    (GeoPoint(position: final a?), GeoPoint(position: final b?)) => _off(
      a,
      b,
      move,
    ),
    // Off its sheet a point has a position in space only, which is the
    // world's whatever the kernel measures from.
    (
      GeoPoint(position: null, spacePosition: final a?),
      GeoPoint(position: null, spacePosition: final b?),
    ) =>
      _off3(a, b, move),
    (
      GeoPolygon(polygonVertices: null, spaceVertices: final a?),
      GeoPolygon(polygonVertices: null, spaceVertices: final b?),
    ) =>
      a.length != b.length
          ? double.infinity
          : [for (var i = 0; i < a.length; i++) _off3(a[i], b[i], move)]
                .fold(0.0, math.max),
    (GeoSolid(volume: final a?), GeoSolid(volume: final b?)) => _offValue(a, b),
    // The same carrier, pointing the same way: what is glued to a line or
    // measured against it reads its direction.
    (GeoLine(line: final a?), GeoLine(line: final b?)) =>
      a.direction.dot(b.direction) <= 0
          ? double.infinity
          : math.max(
              // How far each passes from the middle of its own figure.
              (b.signedDistanceTo(_middle + move) - a.signedDistanceTo(_middle))
                      .abs() /
                  _size,
              a.direction.cross(b.direction).abs(),
            ),
    (GeoCircle(circle: final a?), GeoCircle(circle: final b?)) => math.max(
      _off(a.center, b.center, move),
      _offValue(a.radius, b.radius),
    ),
    // A conic that is no circle: the same points at the same pencil
    // angles, which is what a point glued to it stores.
    (
      GeoCircle(circle: null, worldConic: final a?),
      GeoCircle(circle: null, worldConic: final b?),
    ) =>
      [
        for (final phi in [0.3, 1.1, 2.0, 2.7])
          switch ((
            ConicShape.of(a).chartPointAt(phi),
            ConicShape.of(b).chartPointAt(phi),
          )) {
            (null, null) => 0.0,
            (final p?, final q?) => _off(p, q, move),
            _ => double.infinity,
          },
      ].fold(0.0, math.max),
    (GeoAngle(angle: final a?), GeoAngle(angle: final b?)) => [
      _off(a.vertex, b.vertex, move),
      _offValue(a.sweep, b.sweep),
      a.startDirection.distanceTo(b.startDirection),
    ].reduce(math.max),
    (
      GeoPolygon(polygonVertices: final a?),
      GeoPolygon(polygonVertices: final b?),
    ) =>
      _offAll(a, b, move),
    (GeoMeasurement(value: final a?), GeoMeasurement(value: final b?)) =>
      _offValue(a, b),
    (GeoLocus(samples: final a?), GeoLocus(samples: final b?)) => _offCurve(
      a,
      b,
      move,
    ),
    (GeoText(renderedText: final a), GeoText(renderedText: final b)) =>
      a == b ? 0.0 : double.infinity,
    _ => 0.0,
  };
  if (off <= (still is GeoLocus ? _locusTolerance : _tolerance)) return null;
  return off.isFinite
      ? 'is off by ${off.toStringAsExponential(1)}'
      : 'is a different object';
}

/// Every object of [still] that is not itself moved by [move] in [moved], as
/// one line each: its kind, its name and what is different. Empty when
/// [moved] is the same figure. Objects named in [except] are not compared:
/// a fixture may hold one that stands exactly on a degeneracy, where
/// rounding decides whether it exists.
List<String> differencesBetween(
  Construction still,
  Construction moved, {
  Vec2 move = Vec2.zero,
  Set<String> except = const {},
}) {
  final free = [
    for (final object in still.objects)
      if (object is FreePoint) object.chartPosition,
  ];
  _middle = free.isEmpty
      ? Vec2.zero
      : free.reduce((sum, p) => sum + p) / free.length.toDouble();
  // A figure with one free point has its size in radii and parameters,
  // which are of the order of a unit in every fixture there is.
  _size = [1.0, for (final p in free) p.distanceTo(_middle)].reduce(math.max);
  return [
    for (final object in still.objects)
      if (!except.contains(still.nameOf(object.id)))
        if (_difference(object, moved.byId(object.id)!, move) case final why?)
          '${object.runtimeType} ${still.nameOf(object.id)} $why',
  ];
}

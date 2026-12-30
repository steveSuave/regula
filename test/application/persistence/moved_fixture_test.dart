// Intent 025: a figure works the same wherever it is drawn.
//
// Every Euclidean fixture is moved by (774, −324), where the two reported
// figures stood, and compared with itself unmoved: the same objects defined,
// on the same branches, every position equal but for the move.
//
// Moving a document is more than moving its free points, because two stored
// numbers are measured from the world origin: a point glued to a line keeps
// its distance from the foot of the origin on that line, and a locus driven
// along a line keeps the middle of its window the same way. Both are read
// again on the moved host. Everything else a file stores (a branch, a sign,
// an angle round a circle, a radius, a ratio) is kept as it is, and whether
// it still means the same thing is what the comparison finds out.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/locus.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/math/vec2.dart';

const _move = Vec2(774, -324);

/// Two positions agree within this, relative to how far out they are.
const _tolerance = 1e-9;

/// A locus is a polyline through its curve, so two samplings of one curve
/// agree only as closely as the polyline follows it.
const _locusTolerance = 1e-6;

/// The fixtures that are not the same figure when moved, until the kernel
/// writes its values relative to an origin near the figure (intent 025,
/// stage 3). What each one gets wrong today is in the intent's plan.
const _waitingForTheOrigin = {
  'apatitos-topos.rgl',
  'locus-miss.json',
  'provoleas2.json',
  'right-angle-flicker.rgl',
  'tangent-chase.rgl',
};

Map<String, dynamic> _read(File file) =>
    jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

/// The Euclidean planar fixtures: every document under `test/fixtures/`.
List<File> _fixtures() => [
  for (final entry in Directory('test/fixtures').listSync(recursive: true))
    if (entry is File &&
        (entry.path.endsWith('.rgl') || entry.path.endsWith('.json')))
      entry,
]..sort((a, b) => a.path.compareTo(b.path));

/// [json] with the whole figure moved by [_move].
///
/// The numbers measured from the origin are read on a second copy of the
/// figure, moved object by object in file order (parents come first). The
/// answer is then decoded fresh, so nothing of that walk is carried over.
Map<String, dynamic> _moved(Map<String, dynamic> json) {
  final still = decodeDocument(json).construction;
  final walked = decodeDocument(json).construction;
  final out = jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
  for (final entry in out['objects'] as List<dynamic>) {
    final id = (entry as Map<String, dynamic>)['id'] as String;
    final params = entry['params'] as Map<String, dynamic>;
    switch (still.byId(id)) {
      case final FreePoint point:
        final to = point.chartPosition + _move;
        walked.moveFreePoint(id, to);
        params
          ..['x'] = to.x
          ..['y'] = to.y;
      case PointOnObject(:final curve, :final parameter):
        final to = _onMovedLine(still, walked, curve, parameter);
        if (to != null) {
          walked.setPointOnObjectParameter(id, to);
          params['parameter'] = to;
        }
      case Locus(:final parents, :final center):
        if (parents.first case PointOnObject(:final curve)) {
          final to = _onMovedLine(still, walked, curve, center);
          if (to != null) params['center'] = to;
        }
      default:
    }
  }
  return out;
}

/// What the line parameter [t] of [host] becomes once the figure is moved,
/// or null when [host] is not a line: an angle round a circle is the same
/// angle wherever the circle is.
double? _onMovedLine(
  Construction still,
  Construction walked,
  GeoObject host,
  double t,
) {
  final before = host is GeoLine ? host.line : null;
  final after = switch (walked.byId(host.id)) {
    GeoLine(:final line) => line,
    _ => null,
  };
  if (before == null || after == null) return null;
  return after.parameterAt(before.pointAt(t) + _move);
}

/// How far [moved] is from [still] moved, relative to how far out it is.
double _off(Vec2 still, Vec2 moved) =>
    (moved - _move).distanceTo(still) / math.max(1, still.norm);

double _offValue(double still, double moved) =>
    (moved - still).abs() / math.max(1, still.abs());

/// The worst of [_off] over two lists, infinite when they do not line up.
double _offAll(List<Vec2?> still, List<Vec2?> moved) {
  if (still.length != moved.length) return double.infinity;
  var worst = 0.0;
  for (var i = 0; i < still.length; i++) {
    final a = still[i];
    final b = moved[i];
    if ((a == null) != (b == null)) return double.infinity;
    if (a != null && b != null) worst = math.max(worst, _off(a, b));
  }
  return worst;
}

/// How far two loci are from being the same curve: the furthest a sample of
/// either lies from the other's polyline. A locus is sampled where its curve
/// asks for it, so the two do not have the same samples, or as many.
double _offCurve(List<Vec2?> still, List<Vec2?> moved) {
  final there = [for (final p in still) p == null ? null : p + _move];
  var worst = 0.0;
  for (final (samples, curve) in [(there, moved), (moved, there)]) {
    for (final p in samples.nonNulls) {
      final off = _toPolyline(p, curve) / math.max(1, (p - _move).norm);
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
String? _difference(GeoObject still, GeoObject moved) {
  if (still.isDefined != moved.isDefined) {
    return still.isDefined ? 'is no longer defined' : 'has become defined';
  }
  if (!still.isDefined) return null;
  final off = switch ((still, moved)) {
    (GeoPoint(position: final a?), GeoPoint(position: final b?)) => _off(a, b),
    // The same carrier, pointing the same way: what is glued to a line or
    // measured against it reads its direction.
    (GeoLine(line: final a?), GeoLine(line: final b?)) =>
      a.direction.dot(b.direction) <= 0
          ? double.infinity
          : math.max(
              b.distanceTo(a.pointOnLine + _move) /
                  math.max(1, a.pointOnLine.norm),
              a.direction.cross(b.direction).abs(),
            ),
    (GeoCircle(circle: final a?), GeoCircle(circle: final b?)) => math.max(
      _off(a.center, b.center),
      _offValue(a.radius, b.radius),
    ),
    (GeoAngle(angle: final a?), GeoAngle(angle: final b?)) => [
      _off(a.vertex, b.vertex),
      _offValue(a.sweep, b.sweep),
      a.startDirection.distanceTo(b.startDirection),
    ].reduce(math.max),
    (
      GeoPolygon(polygonVertices: final a?),
      GeoPolygon(polygonVertices: final b?),
    ) =>
      _offAll(a, b),
    (GeoMeasurement(value: final a?), GeoMeasurement(value: final b?)) =>
      _offValue(a, b),
    (GeoLocus(samples: final a?), GeoLocus(samples: final b?)) => _offCurve(
      a,
      b,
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

/// Every object of [json] that the move changes, as one line each.
List<String> _differencesWhenMoved(Map<String, dynamic> json) {
  final still = decodeDocument(json).construction;
  final movedJson = _moved(json);
  final moved = decodeDocument(movedJson).construction;
  final kinds = {
    for (final entry in json['objects'] as List<dynamic>)
      (entry as Map<String, dynamic>)['id'] as String: entry['type'] as String,
  };
  return [
    for (final object in still.objects)
      if (_difference(object, moved.byId(object.id)!) case final why?)
        '${kinds[object.id]} ${still.nameOf(object.id)} $why',
  ];
}

void main() {
  group('a fixture moved by (774, −324) is the same figure', () {
    for (final file in _fixtures()) {
      final name = file.path.substring('test/fixtures/'.length);
      test(
        name,
        () => expect(_differencesWhenMoved(_read(file)), isEmpty),
        skip: _waitingForTheOrigin.contains(name)
            ? 'intent 025, stage 3: the kernel has no origin yet'
            : null,
      );
    }
  });
}

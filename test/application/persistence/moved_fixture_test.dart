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

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/locus.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/math/vec2.dart';

import '../../same_figure.dart';

const _move = Vec2(774, -324);

/// The fixtures that are not the same figure when moved, until the kernel
/// writes its values relative to an origin near the figure (intent 025,
/// stage 3). What each one gets wrong today is in the intent's plan.
const _waitingForTheOrigin = {'locus-miss.json', 'provoleas2.json'};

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

/// Every object of [json] that the move changes, as one line each.
List<String> _differencesWhenMoved(Map<String, dynamic> json) =>
    differencesBetween(
      decodeDocument(json).construction,
      decodeDocument(_moved(json)).construction,
      move: _move,
    );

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

import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/math/rational.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/predicate.dart';
import 'package:regula/domain/prover/proof_reading.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/proof_marks_painter.dart';

/// What a statement being read paints (intent 014), on pixels. Run by
/// the VM suite and by the browser gate: dashes, arcs and text are the
/// renderer's own work.
///
/// The figures below are points only. Every stroke a test finds was put
/// there by a mark.
void proofMarksPixelTests() {
  const size = Size(400, 300);
  // World (0, 0) at the middle of the canvas, 50 px to the unit.
  const viewport = CanvasViewport(ViewportState(pan: Vec2(-4, 3), scale: 50));
  const first = Color(0xFFFF0000);
  const second = Color(0xFF0000FF);
  const cited = Color(0xFF00FF00);
  const style = ProofMarkStyle(
    first: first,
    second: second,
    backing: Color(0xFFFFFFFF),
  );

  FreePoint point(String id, double x, double y, {bool visible = true}) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        attributes: ObjectAttributes(name: id.toUpperCase(), visible: visible),
      );

  Future<ByteData> paint(
    Construction construction,
    ProofReading? reading,
  ) async {
    final recorder = PictureRecorder();
    GeometryPainter(
      construction: construction,
      viewport: viewport,
      revision: 0,
      defaultColor: const Color(0xFF000000),
      selectionColor: const Color(0xFF00FFFF),
      proofReading: reading,
      proofMarkStyle: reading == null ? null : style,
      proofCitedColor: cited,
    ).paint(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    final data = (await image.toByteData())!;
    picture.dispose();
    image.dispose();
    return data;
  }

  /// Whether a pixel within [reach] of the world point [at] is nearer
  /// [color] than any other of the colours in play.
  bool inked(ByteData data, Vec2 at, Color color, {int reach = 2}) {
    final centre = viewport.worldToScreen(at);
    int channel(double v) => (v * 255).round();
    for (var dy = -reach; dy <= reach; dy++) {
      for (var dx = -reach; dx <= reach; dx++) {
        final x = centre.dx.round() + dx, y = centre.dy.round() + dy;
        if (x < 0 || y < 0 || x >= size.width || y >= size.height) continue;
        final o = (y * size.width.round() + x) * 4;
        if (data.getUint8(o + 3) < 200) continue;
        final r = data.getUint8(o), g = data.getUint8(o + 1);
        final b = data.getUint8(o + 2);
        if ((r - channel(color.r)).abs() < 60 &&
            (g - channel(color.g)).abs() < 60 &&
            (b - channel(color.b)).abs() < 60) {
          return true;
        }
      }
    }
    return false;
  }

  test('a statement draws lines the figure does not have, each side in '
      'its colour', () async {
    final a = point('a', -2, 0), b = point('b', 2, 0);
    final c = point('c', 0, 1), d = point('d', 0, 2.5);
    final construction = Construction()
      ..add(a)
      ..add(b)
      ..add(c)
      ..add(d);
    final statement = Predicate(PredicateKind.perp, [a, b, c, d]);

    final bare = await paint(construction, null);
    expect(inked(bare, const Vec2(-1, 0), first), isFalse);

    final read = await paint(construction, ProofReading(statement: statement));
    expect(inked(read, const Vec2(-1, 0), first), isTrue, reason: 'AB');
    expect(inked(read, const Vec2(0, 1.75), second), isTrue, reason: 'CD');
    // The dash from C on to the crossing, and the square there: 15 px,
    // so 0.3 of a unit up and along, on the side of the farther end (A, on a tie).
    expect(inked(read, const Vec2(0, 0.5), second, reach: 6), isTrue);
    expect(inked(read, const Vec2(-0.3, 0.15), first, reach: 3), isTrue);
    expect(inked(read, const Vec2(1, 1), first, reach: 6), isFalse);
    expect(inked(read, const Vec2(1, 1), second, reach: 6), isFalse);
  });

  test('a cited statement is drawn in the cited colour, under the '
      'statement', () async {
    final a = point('a', -2, 0), b = point('b', 2, 0);
    final c = point('c', -2, 1), d = point('d', 2, 1);
    final construction = Construction()
      ..add(a)
      ..add(b)
      ..add(c)
      ..add(d);
    final read = await paint(
      construction,
      ProofReading(
        statement: Predicate(PredicateKind.coll, [a, b, point('m', 0, 0)]),
        cited: [
          Predicate(PredicateKind.lconst, [c, d], value: Rational.whole(4)),
        ],
      ),
    );
    expect(inked(read, const Vec2(-1, 0), first), isTrue);
    expect(inked(read, const Vec2(-1, 1), cited), isTrue);
  });

  test('a hidden point and an invented one are drawn as ghosts while a '
      'statement names them, and not otherwise', () async {
    final a = point('a', -2, 0), b = point('b', 2, 0);
    final hidden = point('h', 0, 2, visible: false);
    final construction = Construction()
      ..add(a)
      ..add(b)
      ..add(hidden);
    // In no construction: the prover's own.
    final invented = Midpoint(
      id: 'm',
      point1: a,
      point2: b,
      attributes: const ObjectAttributes(name: 'M'),
    );

    final bare = await paint(construction, null);
    expect(inked(bare, const Vec2(0, 2), first, reach: 9), isFalse);
    expect(inked(bare, Vec2.zero, first, reach: 9), isFalse);

    final reading = ProofReading(
      statement: Predicate(PredicateKind.cong, [hidden, a, hidden, b]),
      cited: [
        Predicate(PredicateKind.midp, [invented, a, b]),
      ],
    );
    reading.refreshDetached((o) => identical(construction.byId(o.id), o));
    final read = await paint(construction, reading);
    expect(inked(read, const Vec2(0, 2), first, reach: 9), isTrue);
    // Cited only, so its ghost is in the cited colour.
    expect(inked(read, Vec2.zero, cited, reach: 9), isTrue);

    // It follows its parents, though nothing in the construction knows
    // it is there.
    b.chartPosition = const Vec2(2, 2);
    reading.refreshDetached((o) => identical(construction.byId(o.id), o));
    expect(invented.position, const Vec2(0, 1));
    final moved = await paint(construction, reading);
    expect(inked(moved, const Vec2(0, 1), cited, reach: 9), isTrue);
  });
}

// Intent 020, stage C: a section in two pieces is picked, boxed, fitted
// and labelled as one object with two regions.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/presentation/canvas/canvas_hit_tester.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/label_anchor.dart';
import 'package:regula/presentation/canvas/plane_patch.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../../kitchen_sink.dart';

void main() {
  const canvas = Size(640, 480);
  late Construction c;
  late SectionPolygon section;
  late List<Vec2> middles;
  late Vec2 gap;

  setUp(() {
    c = buildUPrismSection();
    section = c.byId('pieces')! as SectionPolygon;
    middles = [
      for (final loop in section.polygonLoops)
        loop.reduce((a, b) => a + b) / loop.length.toDouble(),
    ];
    gap = (middles[0] + middles[1]) / 2;
  });

  // A section is never on the base sheet, so the planar tester never
  // meets one: the screen-space tester is the one that sees it. The
  // planar tester reads every loop all the same, and is held to it here
  // with a polygon of two squares.
  group('the planar tester, on a region of two loops in the base plane', () {
    const tester = CanvasHitTester();
    final squares = _TwoLoops([
      const [Vec2(0, 0), Vec2(10, 0), Vec2(10, 10), Vec2(0, 10)],
      const [Vec2(30, 0), Vec2(40, 0), Vec2(40, 10), Vec2(30, 10)],
    ]);

    test('it is picked inside either and on either outline, and not '
        'between them', () {
      expect(squares.sheet.isBase, isTrue);
      for (final at in const [
        Vec2(5, 5),
        Vec2(35, 5),
        Vec2(10, 4),
        Vec2(30, 4),
      ]) {
        expect(tester.hitTest([squares], at, 1), same(squares));
      }
      expect(tester.hitTest([squares], const Vec2(20, 5), 3), isNull);
      // The gap is 20 wide: from its middle each square is 10 away.
      expect(tester.hitTest([squares], const Vec2(20, 5), 11), same(squares));
    });

    test('a box takes it only when it holds both', () {
      bool boxed(double toX) => tester.objectsContainedIn([
        squares,
      ], (p) => p.x >= -1 && p.x <= toX && p.y >= -1 && p.y <= 11).isNotEmpty;
      expect(boxed(41), isTrue);
      expect(boxed(20), isFalse);
    });
  });

  group('turned', () {
    late CanvasViewport view;
    Offset onScreen(Vec2 p) => view.spaceToScreen(section.sheet.frame!.lift(p));

    setUp(() {
      view = CanvasViewport(
        fittedViewport(c.objects, canvas, rotation: 0.4, tilt: math.pi / 3)!,
      );
    });

    test('its ink is two outlines and two regions', () {
      final ink = screenInkOf(c.objects, view, canvas, section);
      expect(ink.segments, hasLength(8));
      expect(ink.fill, hasLength(4));
      expect(ink.moreFills.single, hasLength(4));
      expect(ink.distanceTo(onScreen(middles[0])), 0);
      expect(ink.distanceTo(onScreen(middles[1])), 0);
      expect(ink.distanceTo(onScreen(gap)), greaterThan(5));
      expect(drawnInSpace(section), isFalse);
    });

    test('a tap inside either piece finds it, and one in the gap does '
        'not', () {
      const tester = SpaceHitTester();
      for (final middle in middles) {
        expect(
          tester.hitTestAll(c.objects, view, canvas, onScreen(middle), 6),
          contains(section),
        );
      }
      expect(
        tester.hitTestAll(c.objects, view, canvas, onScreen(gap), 6),
        isNot(contains(section)),
      );
    });

    test('a box on the screen takes it only when it holds both '
        'pieces', () {
      const tester = SpaceHitTester();
      final screen = [
        for (final loop in section.polygonLoops) [...loop.map(onScreen)],
      ];
      Rect around(Iterable<Offset> points) => points
          .map((p) => Rect.fromCircle(center: p, radius: 2))
          .reduce((a, b) => a.expandToInclude(b));
      final own = [section];
      expect(
        tester.objectsWithin(
          own,
          view,
          canvas,
          around(screen.expand((l) => l)),
        ),
        [section],
      );
      for (final piece in screen) {
        expect(tester.objectsWithin(own, view, canvas, around(piece)), isEmpty);
      }
    });

    test('the plane\'s patch reaches both pieces', () {
      final corners = planePatch(section.plane, c.objects, minHalfExtent: 1)!;
      final frame = section.plane.frame!;
      final patch = [for (final corner in corners) frame.pull(corner)];
      for (final loop in section.polygonLoops) {
        for (final vertex in loop) {
          var inside = false;
          for (var i = 0, j = patch.length - 1; i < patch.length; j = i++) {
            final a = patch[i];
            final b = patch[j];
            if ((a.y > vertex.y) != (b.y > vertex.y) &&
                vertex.x < (b.x - a.x) * (vertex.y - a.y) / (b.y - a.y) + a.x) {
              inside = !inside;
            }
          }
          expect(inside, isTrue);
        }
      }
    });
  });

  test('its name hangs between the pieces, from every corner alike', () {
    final anchor = labelAnchor(section);
    expect(anchor.distanceTo(gap), lessThan(1e-9));
  });

  test('a fit of the section alone frames both pieces', () {
    final frame = section.sheet.frame!;
    final state = fittedViewport(
      [...c.objects.where((o) => o is! GeoSolid)],
      canvas,
      rotation: 0.4,
      tilt: math.pi / 3,
    )!;
    final view = CanvasViewport(state);
    for (final loop in section.polygonLoops) {
      for (final vertex in loop) {
        final at = view.spaceToScreen(frame.lift(vertex));
        expect(at.dx, inInclusiveRange(0, canvas.width));
        expect(at.dy, inInclusiveRange(0, canvas.height));
      }
    }
  });
}

/// A region of several loops in the base plane, which no kind of the
/// app is: what the planar readers are asked to take all the same.
class _TwoLoops extends GeoPolygon {
  _TwoLoops(this._loops) : super(id: 'two');

  final List<List<Vec2>> _loops;

  @override
  List<Vec2>? get polygonVertices => null;

  @override
  List<List<Vec2>> get polygonLoops => _loops;

  @override
  bool get isDefined => true;

  @override
  List<GeoObject> get parents => const [];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {}
}

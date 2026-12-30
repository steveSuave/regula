// Intent 025: the objects of a construction carry its kernel origin. Their
// kernel values are written relative to it and their views are the world's,
// so moving it changes no position, no stored number and no branch.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/command_stack.dart';
import 'package:regula/domain/commands/move_free_point_command.dart';
import 'package:regula/domain/commands/translate_objects_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/document_kernel.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/kernel_frame.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/five_point_conic.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/conic_matrix.dart';
import 'package:regula/domain/projective/kernel_origin.dart';
import 'package:regula/domain/projective/proj_line.dart';
import 'package:regula/domain/projective/proj_point.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/tool.dart';

import '../../same_figure.dart';

const _origin = KernelOrigin(37, -21);

FreePoint _free(String name, double x, double y) => FreePoint(
  id: name,
  position: Vec2(x, y),
  attributes: ObjectAttributes(name: name),
);

/// A figure about 8 units across near (40, −20): a line, a circle of typed
/// radius, an ellipse through five points, a point glued to each, a meet of
/// the line and the circle, and two circles that do not meet.
Construction _figure() {
  final a = _free('A', 36.1, -22.3);
  final b = _free('B', 43.7, -18.2);
  final c = _free('C', 40.25, -20.5);
  final line = LineThroughTwoPoints(id: 'l', point1: a, point2: b);
  final circle = FixedRadiusCircle(id: 'k', center: c, radius: 2);
  final five = [
    _free('E1', 44, -20),
    _free('E2', 40, -17),
    _free('E3', 36, -20),
    _free('E4', 40, -23),
    _free('E5', 42.4, -17.6),
  ];
  final ellipse = FivePointConic(id: 'e', points: five);
  final f = _free('F', 30, -30);
  final g = _free('G', 33.5, -30);
  final h = _free('H', 31, -30);
  final small = CircleCenterPoint(id: 'k1', center: f, onCircle: h);
  final other = FixedRadiusCircle(id: 'k2', center: g, radius: 1.5);
  final construction = Construction();
  for (final object in [
    a,
    b,
    c,
    line,
    circle,
    ...five,
    ellipse,
    f,
    g,
    h,
    small,
    other,
    PointOnObject(
      id: 'P',
      curve: line,
      parameter: 41.7,
      attributes: const ObjectAttributes(name: 'P'),
    ),
    PointOnObject(id: 'Q', curve: circle, parameter: 0.6),
    PointOnObject(id: 'R', curve: ellipse, parameter: 1.1),
    IntersectionPoint(id: 'X', curve1: line, curve2: circle, branchIndex: 0),
    IntersectionPoint(id: 'Y', curve1: small, curve2: other, branchIndex: 1),
  ]) {
    construction.add(object);
  }
  construction.add(
    ExpressionText(
      id: 't',
      content: '{x(P)} and {y(P)}',
      anchor: Vec2.zero,
      references: [construction.byId('P')!],
    ),
  );
  return construction;
}

Vec2 _at(Construction c, String id) => (c.byId(id)! as GeoPoint).position!;

void main() {
  group('the origin is carried', () {
    test('a construction hands its frame to what it takes', () {
      final c = _figure();
      expect(c.kernelOrigin, KernelOrigin.zero);
      for (final object in c.objects) {
        expect(identical(object.kernelFrame, c.kernelFrame), isTrue);
        expect(object.kernelOrigin, KernelOrigin.zero);
      }
      c.moveKernelOrigin(_origin);
      expect(c.kernelOrigin, _origin);
      for (final object in c.objects) {
        expect(object.kernelOrigin, _origin);
      }
    });

    test('a figure built by hand is written from the world origin', () {
      final a = _free('A', 3, 4);
      final b = _free('B', 5, 4);
      final line = LineThroughTwoPoints(id: 'l', point1: a, point2: b);
      expect(a.kernelFrame, isNull);
      expect(line.kernelFrame, isNull);
      expect(line.baseOrigin, KernelOrigin.zero);
      expect(a.projPoint, ProjPoint.real(3, 4));
    });

    test('a point a tool makes is written beside the origin at once, and so '
        'is what is previewed on it', () {
      final frame = KernelFrame()..origin = _origin;
      final input = ToolInput(const Vec2(40, -20), frame: frame);
      final made = input.freePoint(id: 'N');
      final elsewhere = input.freePoint(id: 'M', position: const Vec2(41, -18));
      expect(made.projPoint, ProjPoint.real(3, 1));
      expect(made.position, const Vec2(40, -20));
      expect(elsewhere.position, const Vec2(41, -18));
      expect(input.withHits(const []).frame, same(frame));
      final preview = LineThroughTwoPoints(
        id: 'p',
        point1: made,
        point2: elsewhere,
      );
      expect(preview.kernelFrame, same(frame));
      expect(preview.kernelOrigin, _origin);
      expect(preview.line!.distanceTo(const Vec2(40, -20)), closeTo(0, 1e-12));
      expect(preview.projLine!.incidence(ProjPoint.real(3, 1)).abs, 0);
    });

    test('a point a tool is still holding follows the origin when it '
        'moves', () {
      final frame = KernelFrame()..origin = _origin;
      final held = ToolInput(
        const Vec2(40, -20),
        frame: frame,
      ).freePoint(id: 'N');
      expect(held.projPoint, ProjPoint.real(3, 1));
      frame.origin = const KernelOrigin(30, -30);
      expect(held.projPoint, ProjPoint.real(10, 10));
      expect(held.storedPoint, ProjPoint.real(10, 10));
      expect(held.chartPosition, const Vec2(40, -20));
      frame.origin = KernelOrigin.zero;
      expect(held.projPoint, ProjPoint.real(40, -20));
    });

    test('values written beside two origins must not meet', () {
      final frame = KernelFrame()..origin = _origin;
      final theirs = const ToolInput(Vec2(40, -20)).freePoint(id: 'N');
      final ours = ToolInput(
        const Vec2(41, -18),
        frame: frame,
      ).freePoint(id: 'M');
      // The line reads both parents as soon as it is made.
      expect(
        () => LineThroughTwoPoints(id: 'p', point1: theirs, point2: ours),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a point built by hand takes the origin when it is added', () {
      final c = Construction()..moveKernelOrigin(_origin);
      final a = _free('A', 40, -20);
      expect(a.projPoint, ProjPoint.real(40, -20));
      c.add(a);
      expect(a.projPoint, ProjPoint.real(3, 1));
      expect(a.position, const Vec2(40, -20));
    });

    test('a point in a plane of its own is not moved by it', () {
      final c = _figure()..moveKernelOrigin(_origin);
      // The world's origin is no part of another sheet's coordinates.
      expect(c.byId('A')!.sheet.isBase, isTrue);
      expect(c.byId('A')!.kernelOrigin, _origin);
      expect(c.byId('A')!.baseOrigin, _origin);
    });
  });

  group('moving the origin', () {
    test('keeps every stored number, bit for bit', () {
      final c = _figure();
      final before = {
        for (final object in c.objects)
          object.id: switch (object) {
            FreePoint(:final chartPosition) => [
              chartPosition.x,
              chartPosition.y,
            ],
            PointOnObject(:final parameter) => [parameter],
            IntersectionPoint(:final branchIndex) => [branchIndex],
            _ => const <num>[],
          },
      };
      c
        ..moveKernelOrigin(_origin)
        ..moveKernelOrigin(const KernelOrigin(-5.5, 812.25))
        ..moveKernelOrigin(KernelOrigin.zero);
      for (final object in c.objects) {
        final after = switch (object) {
          FreePoint(:final chartPosition) => [chartPosition.x, chartPosition.y],
          PointOnObject(:final parameter) => [parameter],
          IntersectionPoint(:final branchIndex) => [branchIndex],
          _ => const <num>[],
        };
        expect(after, before[object.id], reason: object.id);
      }
      // And back at zero the kernel values are the lifts they were.
      expect(
        (c.byId('A')! as FreePoint).projPoint,
        ProjPoint.real(36.1, -22.3),
      );
    });

    test('writes the kernel values beside it and leaves the views', () {
      final still = _figure();
      final moved = _figure()..moveKernelOrigin(_origin);
      expect(differencesBetween(still, moved), isEmpty);
      final a = moved.byId('A')! as FreePoint;
      expect(a.position, const Vec2(36.1, -22.3));
      expect(a.projPoint!.x.re, closeTo(-0.9, 1e-12));
      expect(a.projPoint!.y.re, closeTo(-1.3, 1e-12));
      // The circle of radius 2 about C: beside the origin its last entry
      // is of the size of the figure, not of its distance.
      final k = (moved.byId('k')! as GeoCircle).conic!;
      expect((k.ww / k.xx).re.abs(), lessThan(20));
      final world = (moved.byId('k')! as GeoCircle).worldConic!;
      expect((world.ww / world.xx).re, greaterThan(1000));
      for (final id in ['P', 'Q', 'R', 'X']) {
        expect(
          _at(moved, id).distanceTo(_at(still, id)),
          lessThan(1e-9),
          reason: id,
        );
      }
    });

    test('tells its listeners once, and not at all for the same origin', () {
      final c = _figure();
      var told = 0;
      c.addListener(() => told++);
      c.moveKernelOrigin(_origin);
      expect(told, 1);
      c.moveKernelOrigin(_origin);
      expect(told, 1);
    });

    test('a text reads coordinates of the world', () {
      final still = _figure();
      final moved = _figure()..moveKernelOrigin(_origin);
      final text = (moved.byId('t')! as GeoText).renderedText;
      expect(text, (still.byId('t')! as GeoText).renderedText);
      expect(text, startsWith('${_at(still, 'P').x.toStringAsFixed(2)} '));
    });

    test('a glued point is on its host as the kernel writes it', () {
      final c = _figure()..moveKernelOrigin(_origin);
      final p = c.byId('P')! as PointOnObject;
      final (form, shift) = p.kernelLine!;
      expect(
        form.distanceTo(Vec2(p.projPoint!.x.re, p.projPoint!.y.re)),
        lessThan(1e-12),
      );
      expect(shift, isNot(0));
      final q = c.byId('Q')! as PointOnObject;
      expect(q.kernelLine, isNull);
      expect(q.kernelCircle!.radius, 2);
      expect(q.kernelCircle!.center.distanceTo(const Vec2(3.25, 0.5)), 0);
      expect(p.kernelCircle, isNull);
      // At the world's origin the forms are the world's own.
      final plain = _figure();
      final p0 = plain.byId('P')! as PointOnObject;
      expect(identical(p0.kernelLine!.$1, (p0.curve as GeoLine).line), isTrue);
      expect(p0.kernelLine!.$2, 0);
    });

    test('two circles that do not meet keep the order of their conjugate '
        'pair, and come together at the same crossing', () {
      final still = _figure();
      final moved = _figure()..moveKernelOrigin(_origin);
      List<ProjPoint> pair(Construction c) => [
        for (final p in intersectionCandidates(c.byId('k1')!, c.byId('k2')!))
          c.kernelOrigin.projPointToWorld(p).normalized,
      ];
      final a = pair(still);
      final b = pair(moved);
      expect(a, hasLength(2));
      expect(a.first.isReal(), isFalse);
      for (var i = 0; i < 2; i++) {
        expect(a[i].closeTo(b[i], 1e-9), isTrue, reason: 'candidate $i');
      }
      // Draw the first circle out to the second.
      for (final c in [still, moved]) {
        final h = c.byId('H')! as FreePoint;
        final session = DragSession.start(c, h, h.position!)!;
        for (var i = 1; i <= 12; i++) {
          session.update(Vec2(31 + 2 * i / 12, -30));
        }
        session.end()?.apply(c);
      }
      expect(_at(still, 'Y').distanceTo(_at(moved, 'Y')), lessThan(1e-9));
    });
  });

  group('a drag beside an origin lands where it does from the world', () {
    for (final (id, to) in [
      ('A', const Vec2(35.2, -19.4)),
      ('P', const Vec2(41.6, -19.3)),
      ('Q', const Vec2(40.3, -23.1)),
      ('R', const Vec2(37.1, -22.2)),
    ]) {
      test(id, () {
        final still = _figure();
        final moved = _figure()..moveKernelOrigin(_origin);
        for (final c in [still, moved]) {
          final target = c.byId(id)! as GeoPoint;
          final from = target.position!;
          final session = DragSession.start(c, target, from)!;
          for (var i = 1; i <= 9; i++) {
            session.update(from.lerp(to, i / 9));
          }
          session.end()?.apply(c);
        }
        expect(differencesBetween(still, moved), isEmpty);
        final a = still.byId(id)!;
        final b = moved.byId(id)!;
        if (a is PointOnObject && b is PointOnObject) {
          expect(b.parameter, closeTo(a.parameter, 1e-9));
        }
        if (a is FreePoint && b is FreePoint) {
          expect(b.chartPosition, a.chartPosition);
        }
      });
    }
  });

  group('the construction puts its origin near the figure', () {
    Construction of(List<Vec2> points, {DocumentKernel? kernel}) {
      final c = Construction(kernel: kernel ?? const DocumentKernel());
      for (var i = 0; i < points.length; i++) {
        c.add(_free('P$i', points[i].x, points[i].y));
      }
      return c;
    }

    test('nothing, one point, or points in one place leave it alone', () {
      for (final points in [
        const <Vec2>[],
        const [Vec2(900, 400)],
        const [Vec2(900, 400), Vec2(900, 400)],
      ]) {
        final c = of(points)..settleKernelOrigin();
        expect(c.kernelOrigin, KernelOrigin.zero, reason: '$points');
      }
    });

    test('a figure within two of its widths of the origin is computed from '
        'the world, as it always was', () {
      // 10 wide, its middle 19 from the origin.
      final c = of(const [Vec2(14, 0), Vec2(24, 0), Vec2(19, 3)])
        ..settleKernelOrigin();
      expect(c.kernelOrigin, KernelOrigin.zero);
      expect((c.byId('P0')! as FreePoint).projPoint, ProjPoint.real(14, 0));
    });

    test('a figure further off takes the origin to its middle, in whole '
        'units', () {
      // 10 wide, its middle 21 from the origin.
      final c = of(const [Vec2(16.2, 0.4), Vec2(26.2, 0.4), Vec2(21, 3)])
        ..settleKernelOrigin();
      expect(c.kernelOrigin, const KernelOrigin(21, 2));
      expect(c.kernelOrigin.x, c.kernelOrigin.x.roundToDouble());
      expect((c.byId('P0')! as FreePoint).position, const Vec2(16.2, 0.4));
    });

    test('a figure smaller than a unit gets a finer grid', () {
      final c = of(const [Vec2(500.31, 200.52), Vec2(500.36, 200.55)])
        ..settleKernelOrigin();
      final o = c.kernelOrigin;
      expect(
        Vec2(o.x, o.y).distanceTo(const Vec2(500.335, 200.535)),
        lessThan(0.05),
      );
      // A power of two, so the origin is written exactly.
      expect(o.x * 32, (o.x * 32).roundToDouble());
    });

    test('an origin that is near enough stays through ordinary edits', () {
      final c = of(const [Vec2(800, 300), Vec2(808, 300), Vec2(804, 306)])
        ..settleKernelOrigin();
      const settled = KernelOrigin(804, 303);
      expect(c.kernelOrigin, settled);
      c
        ..moveFreePoint('P0', const Vec2(797, 296))
        ..settleKernelOrigin();
      expect(c.kernelOrigin, settled);
      c
        ..add(_free('far', 830, 310))
        ..settleKernelOrigin();
      expect(c.kernelOrigin, settled);
      // The whole figure taken far away takes the origin with it.
      for (final id in ['P0', 'P1', 'P2', 'far']) {
        final p = c.byId(id)! as FreePoint;
        c.moveFreePoint(id, p.chartPosition + const Vec2(-3000, 100));
      }
      c.settleKernelOrigin();
      expect(c.kernelOrigin, isNot(settled));
      expect(c.kernelOrigin.x, lessThan(-2000));
    });

    test('glued points count, and derived ones do not', () {
      final c = of(const [Vec2(600, 600)]);
      final centre = c.byId('P0')! as FreePoint;
      final circle = FixedRadiusCircle(id: 'k', center: centre, radius: 4);
      c
        ..add(circle)
        ..add(PointOnObject(id: 'Q', curve: circle, parameter: 0))
        ..settleKernelOrigin();
      // The box of the centre and the glued point: 4 wide, about (602, 600).
      expect(c.kernelOrigin, const KernelOrigin(602, 600));
    });

    test('a hyperbolic plane is centred on the world origin and stays '
        'there', () {
      const hyperbolic = DocumentKernel(metric: FundamentalConic.hyperbolic);
      final c = of(const [Vec2(0.61, 0.2), Vec2(0.62, 0.2)], kernel: hyperbolic)
        ..settleKernelOrigin();
      expect(c.kernelOrigin, KernelOrigin.zero);
      expect(() => c.moveKernelOrigin(_origin), throwsStateError);

      final plane = of(const [Vec2(0.61, 0.2), Vec2(0.62, 0.2)])
        ..settleKernelOrigin();
      expect(plane.kernelOrigin.isZero, isFalse);
      final change = plane.switchKernel(hyperbolic);
      expect(plane.kernelOrigin, KernelOrigin.zero);
      plane.replayKernel(change.from, const {});
      plane.settleKernelOrigin();
      expect(plane.kernelOrigin.isZero, isFalse);
      plane.replayKernel(hyperbolic, const {});
      expect(plane.kernelOrigin, KernelOrigin.zero);
    });

    test('each command, undo and redo ends with the origin near the '
        'figure', () {
      final c = of(const [Vec2(1, 1), Vec2(9, 1), Vec2(5, 6)]);
      final stack = CommandStack(c);
      expect(c.kernelOrigin, KernelOrigin.zero);
      stack.execute(
        MoveFreePointCommand(
          pointId: 'P0',
          from: const Vec2(1, 1),
          to: const Vec2(1, 2),
        ),
      );
      expect(c.kernelOrigin, KernelOrigin.zero);
      stack.execute(
        TranslateObjectsCommand(
          pointIds: [for (final o in c.objects) o.id],
          delta: const Vec2(700, -300),
        ),
      );
      expect(c.kernelOrigin, const KernelOrigin(705, -297));
      stack.undo();
      expect(c.kernelOrigin, KernelOrigin.zero);
      stack.redo();
      expect(c.kernelOrigin, const KernelOrigin(705, -297));
    });
  });

  group('homogeneous values between the kernel and the world', () {
    test('a point and a line keep their incidence', () {
      final p = ProjPoint.real(3, 1);
      final l = ProjPoint.real(3, 1).join(ProjPoint.real(5, 4));
      final pw = _origin.projPointToWorld(p);
      final lw = _origin.projLineToWorld(l);
      expect(pw, ProjPoint.real(40, -20));
      expect(pw.incidence(lw).abs, lessThan(1e-12));
      expect(_origin.projPointToKernel(pw), p);
      expect(_origin.projLineToKernel(lw).closeTo(l), isTrue);
      // A point at infinity is its own image.
      final far = ProjPoint.real(1, 2, 0);
      expect(_origin.projPointToWorld(far), far);
    });

    test('a conic keeps its points', () {
      final k = ConicMatrix.lift(
        (_figure().byId('k')! as GeoCircle).circle!,
        _origin,
      );
      final world = _origin.conicToWorld(k);
      final centre = world.toCircleEq()!.center;
      expect(centre.distanceTo(const Vec2(40.25, -20.5)), lessThan(1e-9));
      expect(world.toCircleEq()!.radius, closeTo(2, 1e-9));
      expect(_origin.conicToKernel(world).closeTo(k), isTrue);
    });

    test('at zero each is the value it was given', () {
      final p = ProjPoint.real(3, 1);
      final l = ProjLine.real(1, 2, 3);
      final k = (_figure().byId('k')! as GeoCircle).conic!;
      const zero = KernelOrigin.zero;
      expect(identical(zero.projPointToWorld(p), p), isTrue);
      expect(identical(zero.projPointToKernel(p), p), isTrue);
      expect(identical(zero.projLineToWorld(l), l), isTrue);
      expect(identical(zero.projLineToKernel(l), l), isTrue);
      expect(identical(zero.conicToWorld(k), k), isTrue);
      expect(identical(zero.conicToKernel(k), k), isTrue);
    });
  });
}

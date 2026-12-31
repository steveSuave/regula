import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/move_free_point_command.dart';
import 'package:regula/domain/commands/set_point_on_object_parameter_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/locus.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/tracing/drag_path.dart';
import 'package:regula/domain/projective/tracing/tracing_flags.dart';
import 'package:regula/domain/tools/drag_session.dart';

/// Phase 113's drag-tracing wiring, default-on since Phase 116: traced
/// previews, per-frame branch adoption, and the gesture's one command
/// carrying the net adoptions. Tests that need the flag off (or a
/// starved budget) set it explicitly; tearDown restores the defaults.
void main() {
  late Construction construction;
  late FreePoint b;
  late FreePoint center;
  late IntersectionPoint p0;
  late IntersectionPoint p1;

  /// A line on the x-axis through a(-10,0) and the draggable b, and a
  /// fixed circle floating at (0,5) with radius 3 — the intersections are
  /// the conjugate pair x = ±4i for as long as b stays on the axis.
  setUp(() {
    construction = Construction();
    final a = FreePoint(id: 'a', position: const Vec2(-10, 0));
    b = FreePoint(id: 'b', position: const Vec2(10, 0));
    center = FreePoint(id: 'c', position: const Vec2(0, 5));
    final line = LineThroughTwoPoints(id: 'l', point1: a, point2: b);
    final circle = FixedRadiusCircle(id: 'k', center: center, radius: 3);
    p0 = IntersectionPoint(
      id: 'p0',
      curve1: line,
      curve2: circle,
      branchIndex: 0,
    );
    p1 = IntersectionPoint(
      id: 'p1',
      curve1: line,
      curve2: circle,
      branchIndex: 1,
    );
    construction
      ..add(a)
      ..add(b)
      ..add(center)
      ..add(line)
      ..add(circle)
      ..add(p0)
      ..add(p1);
  });

  tearDown(() {
    TracingFlags.dragTracing = true;
    TracingFlags.dragStepBudget = null;
  });

  double imSide(IntersectionPoint p) =>
      (p.projPoint!.x / p.projPoint!.w).im.sign;

  test('previews hold branch identity where the static solve relabels — '
      'dragging b past a flips the canonical conjugate order, the traced '
      'root never moves (default on: the flag is never touched)', () {
    final side0 = imSide(p0);
    final side1 = imSide(p1);
    expect(side0, isNot(side1));

    // Slide b along the axis to the far side of a, in several pointer
    // events (each seeds from what the previous one left behind). The
    // carrier never changes and never degenerates — no substep lands b
    // on a — so the roots sit still at ±4i; only their canonical
    // ordering flips when the direction anchor b−a reverses.
    final session = DragSession.start(construction, b, const Vec2(10, 0))!;
    for (var i = 1; i <= 10; i++) {
      session.update(Vec2(10 - 3.0 * i, 0));
      expect(p0.position, isNull);
      expect(imSide(p0), side0);
      expect(imSide(p1), side1);
      expect(p0.tracedBranch.isActive, isFalse);
    }
    expect(b.position, const Vec2(-20, 0));
    // The overlay feed: a smooth frame's counts, not a bail.
    final stats = session.traceStats!;
    expect(stats.accepted, greaterThanOrEqualTo(1));
    expect(stats.detours, 0);
    expect(stats.bailed, isFalse);

    final command = session.end()! as MoveFreePointCommand;
    // The gesture's one command carries the adoption the crossing left
    // behind: each branch re-addressed to its flipped canonical index.
    expect(
      command.branchChanges,
      unorderedEquals(const [
        (id: 'p0', from: 0, to: 1),
        (id: 'p1', from: 1, to: 0),
      ]),
    );
    // Rollback is exact and static: pre-drag state bitwise, the adopted
    // branch indices restored alongside the positions.
    expect(b.position, const Vec2(10, 0));
    expect(p0.branchIndex, 0);
    expect(imSide(p0), side0);

    // The discriminator: the same move resolved statically (without the
    // command's branch changes) lands p0 on the *other* conjugate side,
    // because canonical order follows the flipped direction anchor. If
    // this ever fails, the rig no longer separates continuity from
    // canonical order — fix the rig, not the tracing.
    construction.moveFreePoint('b', const Vec2(-20, 0));
    expect(imSide(p0), -side0);
    expect(imSide(p1), -side1);
  });

  test('commit, undo and redo replay traced identity: applying the '
      'command lands each branch where the trace left it, in both '
      'directions', () {
    final side0 = imSide(p0);
    final side1 = imSide(p1);
    final session = DragSession.start(construction, b, const Vec2(10, 0))!;
    session.update(const Vec2(-20, 0));
    final command = session.end()!;

    command.apply(construction);
    expect(b.position, const Vec2(-20, 0));
    expect(p0.branchIndex, 1);
    expect(imSide(p0), side0);
    expect(imSide(p1), side1);

    command.undo(construction);
    expect(b.position, const Vec2(10, 0));
    expect(p0.branchIndex, 0);
    expect(imSide(p0), side0);
    expect(imSide(p1), side1);

    command.apply(construction);
    expect(p0.branchIndex, 1);
    expect(imSide(p0), side0);
  });

  test('cancel restores the adopted branch indices with the positions', () {
    final side0 = imSide(p0);
    final session = DragSession.start(construction, b, const Vec2(10, 0))!;
    session.update(const Vec2(-20, 0));
    expect(p0.branchIndex, 1);

    session.cancel();
    expect(b.position, const Vec2(10, 0));
    expect(p0.branchIndex, 0);
    expect(imSide(p0), side0);
  });

  test('a bailing frame heals to the adopted branch, not the pre-drag '
      'one: identity crossed in an earlier frame survives the static '
      'solve', () {
    final side0 = imSide(p0);
    final side1 = imSide(p1);
    final session = DragSession.start(construction, b, const Vec2(10, 0))!;
    // Frame 1 crosses a and adopts the flipped indices.
    session.update(const Vec2(-20, 0));
    expect(p0.branchIndex, 1);
    // Frame 2 is forced to bail (budget 0 throws before tracing): the
    // static solve re-selects by the *adopted* index, so each branch
    // stays on its conjugate side instead of jumping back.
    TracingFlags.dragStepBudget = 0;
    session.update(const Vec2(-25, 0));
    expect(b.position, const Vec2(-25, 0));
    expect(imSide(p0), side0);
    expect(imSide(p1), side1);
    session.cancel();
  });

  test('a failing traced frame bails to the static solve', () {
    // Budget 0 makes recomputeAlongPath throw on every frame — the
    // harshest stand-in for an engine failure. The gesture must not
    // notice: previews land statically, the command still commits.
    TracingFlags.dragStepBudget = 0;
    final session = DragSession.start(construction, center, const Vec2(0, 5))!;
    session.update(const Vec2(0, 1));
    expect(center.position, const Vec2(0, 1));
    // Static solve at cy = 1: real intersections at x = ±√8.
    expect(p0.position!.closeTo(Vec2(-2.8284271247461903, 0)), isTrue);
    // The overlay feed records the bail.
    expect(session.traceStats!.bailed, isTrue);
    final command = session.end();
    expect(command, isA<MoveFreePointCommand>());
    expect(center.position, const Vec2(0, 5));
  });

  test('a drag through tangency resolves in one pointer event — the '
      'complex detour crosses it, and the gesture commits like any '
      'other frame', () {
    // One pointer event dragging the circle's center from (0,5) to the
    // far side of the tangency at cy = 3: the controller creeps to the
    // detour trigger, walks the arc (Phase 115), and lands the frame on
    // the static-solve endpoint. Under Phase 114 this frame starved and
    // bailed; either way the gesture never noticed.
    final session = DragSession.start(construction, center, const Vec2(0, 5))!;
    session.update(const Vec2(0, 1));
    expect(center.position, const Vec2(0, 1));
    expect(p0.position!.closeTo(Vec2(-2.8284271247461903, 0)), isTrue);
    expect(p0.tracedBranch.isActive, isFalse);
    // The overlay feed shows the crossing's one detour.
    final stats = session.traceStats!;
    expect(stats.detours, 1);
    expect(stats.bailed, isFalse);
    final command = session.end();
    expect(command, isA<MoveFreePointCommand>());
    expect(center.position, const Vec2(0, 5));
  });

  test('a frame that runs out of budget past the crossing keeps it: the '
      'point lags the pointer, and the next frame catches up (Phase 189)', () {
    // (0,5)→(0,1) crosses the tangency at t = 0.5. Measured regimes
    // (`benchmark/detour_cost_probe.dart`, again for intent 025, whose
    // frame made the crossing cheaper): the pass throws below 62 trials,
    // keeps from 62 to 80, completes from 81 — so 71 is well inside the
    // kept one. (It was 83, 108 and 109, with 96 here.)
    TracingFlags.dragStepBudget = 71;
    const path = DragPath(Vec2(0, 5), Vec2(0, 1));
    final session = DragSession.start(construction, center, const Vec2(0, 5))!;
    session.update(const Vec2(0, 1));
    final first = session.traceStats!;
    expect(first.bailed, isFalse);
    expect(first.detours, 1);
    expect(first.reached, greaterThan(0.5));
    expect(first.reached, lessThan(1));
    // The point lags: it sits where the pass stopped, not at the pointer.
    expect(center.position, path.at(first.reached));
    expect(center.position, isNot(const Vec2(0, 1)));
    // Real, and on the side the one-frame crossing lands on.
    expect(p0.position, isNotNull);
    expect(p0.position!.x, lessThan(0));
    expect(p0.tracedBranch.isActive, isFalse);
    // The next frame walks from the stop to the pointer and catches up.
    session.update(const Vec2(0, 1));
    final second = session.traceStats!;
    expect(second.bailed, isFalse);
    expect(second.reached, 1);
    expect(center.position, const Vec2(0, 1));
    expect(p0.position!.closeTo(Vec2(-2.8284271247461903, 0)), isTrue);
    // One command for the gesture, as ever.
    final command = session.end();
    expect(command, isA<MoveFreePointCommand>());
    expect(center.position, const Vec2(0, 5));
    command!.apply(construction);
    expect(center.position, const Vec2(0, 1));
    expect(p0.position!.x, lessThan(0));
  });

  group('slide-drag tracing (Phase 116b): the Cinderella demo rig', () {
    late Construction demo;
    late PointOnObject c;
    late IntersectionPoint e0;
    late IntersectionPoint e1;
    late double startParameter;

    /// C and D constrained to the line y = 0, equal radius-6 circles
    /// around each, E0/E1 their intersections. Sliding C across D (at
    /// x = −2) flips the canonical circle∩circle order under roots that
    /// never approach each other; at exact coincidence E is undefined.
    setUp(() {
      demo = Construction();
      final a = FreePoint(id: 'a', position: const Vec2(-10, 0));
      final b2 = FreePoint(id: 'b', position: const Vec2(10, 0));
      final line = LineThroughTwoPoints(id: 'l', point1: a, point2: b2);
      demo
        ..add(a)
        ..add(b2)
        ..add(line);
      final form = line.line!;
      c = PointOnObject(
        id: 'C',
        curve: line,
        parameter: form.parameterAt(const Vec2(5, 0)),
      );
      final d = PointOnObject(
        id: 'D',
        curve: line,
        parameter: form.parameterAt(const Vec2(-2, 0)),
      );
      final circleC = FixedRadiusCircle(id: 'kC', center: c, radius: 6);
      final circleD = FixedRadiusCircle(id: 'kD', center: d, radius: 6);
      e0 = IntersectionPoint(
        id: 'E0',
        curve1: circleD,
        curve2: circleC,
        branchIndex: 0,
      );
      e1 = IntersectionPoint(
        id: 'E1',
        curve1: circleD,
        curve2: circleC,
        branchIndex: 1,
      );
      demo
        ..add(c)
        ..add(d)
        ..add(circleC)
        ..add(circleD)
        ..add(e0)
        ..add(e1);
      startParameter = c.parameter;
    });

    double ySide(IntersectionPoint p) => p.position!.y.sign;

    test('previews hold E on its side across the crossing; the command '
        'carries the adoption and replays it under commit/undo/redo', () {
      final side0 = ySide(e0);
      final side1 = ySide(e1);
      expect(side0, isNot(side1));

      final session = DragSession.start(demo, c, const Vec2(5, 0))!;
      for (var x = 3.0; x >= -9; x -= 2) {
        session.update(Vec2(x, 0));
        expect(ySide(e0), side0, reason: 'x = $x');
        expect(ySide(e1), side1, reason: 'x = $x');
      }
      expect(c.position!.closeTo(const Vec2(-9, 0)), isTrue);
      // The rig names the circles in the non-canonical order, so the
      // constructor stored the pair the other way round and renumbered
      // both points onto it (Phase 120c). The sides asserted above are
      // the demo's subject; the indices are their mirror.
      expect(e0.branchIndex, 0);
      expect(session.traceStats!.bailed, isFalse);

      final command = session.end()! as SetPointOnObjectParameterCommand;
      expect(
        command.branchChanges,
        unorderedEquals(const [
          (id: 'E0', from: 1, to: 0),
          (id: 'E1', from: 0, to: 1),
        ]),
      );
      // Rollback exact: parameter and branch indices restored.
      expect(c.parameter, startParameter);
      expect(e0.branchIndex, 1);
      expect(ySide(e0), side0);

      command.apply(demo);
      expect(c.position!.closeTo(const Vec2(-9, 0)), isTrue);
      expect(e0.branchIndex, 0);
      expect(ySide(e0), side0);
      expect(ySide(e1), side1);

      command.undo(demo);
      expect(c.parameter, startParameter);
      expect(e0.branchIndex, 1);
      expect(ySide(e0), side0);

      command.apply(demo);
      expect(ySide(e0), side0);
    });

    test('a preview frame landing exactly on D: E is honestly undefined '
        'for that frame, and seed memory carries identity across it', () {
      final side0 = ySide(e0);
      final session = DragSession.start(demo, c, const Vec2(5, 0))!;
      session.update(const Vec2(-2, 0));
      // The circles coincide bitwise: no discrete intersection exists.
      expect(e0.position, isNull);
      session.update(const Vec2(-9, 0));
      // Re-emerged on its own side — the gesture's seed memory bridged
      // the undefined frame boundary.
      expect(ySide(e0), side0);
      expect(e0.branchIndex, 0);

      session.cancel();
      expect(c.parameter, startParameter);
      expect(e0.branchIndex, 1);
      expect(ySide(e0), side0);
    });

    test('flag off: the same slide relabels statically at the crossing — '
        'the discriminator that pins what tracing fixes', () {
      TracingFlags.dragTracing = false;
      final side0 = ySide(e0);
      final session = DragSession.start(demo, c, const Vec2(5, 0))!;
      session.update(const Vec2(-9, 0));
      expect(ySide(e0), -side0);
      expect(e0.branchIndex, 1);
      session.cancel();
    });
  });

  group('a slot that coasts does not hold the anchor', () {
    // The reported document, reduced. E slides on the y-axis; the
    // perpendicular at E meets a circle of radius 200 about the origin in
    // F and G, which coalesce at E = (0, ±200) and are a conjugate pair
    // beyond. J is the meet of lines IF and GH, I and H being the
    // circle's own two points on the axis — so while F and G are complex
    // J has no candidates and its slot coasts.
    late Construction figure;
    late PointOnObject e;
    late IntersectionPoint f;
    late IntersectionPoint g;

    void build({required bool withJ, bool withLocus = false}) {
      figure = Construction();
      final a = FreePoint(id: 'A', position: const Vec2(0, -300));
      final b = FreePoint(id: 'B', position: const Vec2(0, 300));
      final o = FreePoint(id: 'O', position: Vec2.zero);
      final axis = LineThroughTwoPoints(id: 'axis', point1: a, point2: b);
      final circle = FixedRadiusCircle(id: 'k', center: o, radius: 200);
      e = PointOnObject(id: 'E', curve: axis, parameter: 0);
      final across = PerpendicularLine(id: 'd', through: e, reference: axis);
      f = IntersectionPoint(
        id: 'F',
        curve1: circle,
        curve2: across,
        branchIndex: 0,
      );
      g = IntersectionPoint(
        id: 'G',
        curve1: circle,
        curve2: across,
        branchIndex: 1,
      );
      final h = IntersectionPoint(
        id: 'H',
        curve1: circle,
        curve2: axis,
        branchIndex: 1,
      );
      final i = IntersectionPoint(
        id: 'I',
        curve1: circle,
        curve2: axis,
        branchIndex: 0,
      );
      final lineIF = LineThroughTwoPoints(id: 'e', point1: i, point2: f);
      final lineGH = LineThroughTwoPoints(id: 'f', point1: g, point2: h);
      figure
        ..add(a)
        ..add(b)
        ..add(o)
        ..add(axis)
        ..add(circle)
        ..add(e)
        ..add(across)
        ..add(f)
        ..add(g)
        ..add(h)
        ..add(i)
        ..add(lineIF)
        ..add(lineGH);
      if (withJ) {
        final j = IntersectionPoint(
          id: 'J',
          curve1: lineGH,
          curve2: lineIF,
          branchIndex: 0,
        );
        figure.add(j);
        if (withLocus) {
          figure.add(Locus(id: 'g', driver: e, traced: j));
        }
      }
    }

    /// Slides E from where it is to height [y] in [frames] even steps,
    /// as one gesture.
    void slide(double y, int frames) {
      final from = e.position!;
      final session = DragSession.start(figure, e, from)!;
      for (var k = 1; k <= frames; k++) {
        session.update(Vec2(0, from.y + (y - from.y) * k / frames));
      }
      session.end()?.apply(figure);
    }

    for (final (withJ, withLocus) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      test('out of the circle and back trades F and G once, however many '
          'frames the trip took (${withJ ? 'with' : 'without'} J'
          '${withLocus ? ' and its locus' : ''})', () {
        // A round trip closes one loop about the tangency, so F and G
        // trade (§"A round trip is honest"), and a second trip trades
        // them back. With J in the figure the pass used to report
        // `closing: 0` for every frame that ended outside — J coasting —
        // and the session, reading zero as "the roots met", held its path
        // anchor inside the circle while F and G's adopted branches moved
        // on. Every later frame outside then re-walked the tangency from
        // the stale anchor and traded them again: the outcome was the
        // parity of the number of frames spent outside.
        for (final outward in [1, 2, 3, 4, 7]) {
          for (final inward in [1, 2, 3, 6]) {
            build(withJ: withJ, withLocus: withLocus);
            slide(150, 1);
            final side = f.position!.x.sign;
            expect(g.position!.x.sign, -side);
            for (var trip = 1; trip <= 3; trip++) {
              slide(280, outward);
              expect(f.position, isNull, reason: 'complex outside');
              slide(150, inward);
              final reason = 'trip $trip, $outward frames out, $inward in';
              expect(
                f.position!.x.sign,
                trip.isOdd ? -side : side,
                reason: reason,
              );
              expect(g.position!.x.sign, -f.position!.x.sign, reason: reason);
            }
          }
        }
      });
    }
  });
}

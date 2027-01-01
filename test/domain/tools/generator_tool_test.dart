// Intent 030, stage B: the tools of space that have another operand make
// their point on the side of a cone or a cylinder, and the Generator
// tool draws the line of the side through a point of it.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/side_line_end.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/domain/tools/generator_tool.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/plane_tool.dart';
import 'package:regula/domain/tools/point_and_plane_tool.dart';
import 'package:regula/domain/tools/point_resolution.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';

void main() {
  late Construction c;
  late Cone cone;
  late Cylinder cylinder;
  late Sphere ball;
  late FreePoint apex;
  var ids = 0;
  String newId() => 'n${ids++}';

  /// A right cone of radius 30 and height 80 on the origin, a right
  /// cylinder of the same size on (100, 0), and a sphere of radius 20
  /// about (0, 100, 40).
  setUp(() {
    ids = 0;
    c = Construction();
    final ko = FreePoint(id: 'ko', position: Vec2.zero);
    final kr = FreePoint(id: 'kr', position: const Vec2(30, 0));
    final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
    apex = FreePoint(id: 'ka', position: Vec2.zero, height: 80);
    cone = Cone(id: 'cone', base: kc, apex: apex);
    final yo = FreePoint(id: 'yo', position: const Vec2(100, 0));
    final yr = FreePoint(id: 'yr', position: const Vec2(130, 0));
    final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
    final yt = FreePoint(id: 'yt', position: const Vec2(100, 0), height: 80);
    cylinder = Cylinder(id: 'cyl', base: yc, top: yt);
    final so = FreePoint(id: 'so', position: const Vec2(0, 100), height: 40);
    final sr = FreePoint(id: 'sr', position: const Vec2(20, 100), height: 40);
    ball = Sphere(id: 's', centre: so, through: sr);
    for (final object in <GeoObject>[
      ko,
      kr,
      kc,
      apex,
      cone,
      yo,
      yr,
      yc,
      yt,
      cylinder,
      so,
      sr,
      ball,
    ]) {
      c.add(object);
    }
  });

  const above = Vec3(0, 0, 1);
  final inFront = const Vec3(0, -1, 0.25).normalizedOrNull!;

  DiscSolidShape sideOf(GeoRoundSolid solid) => solid.shape! as DiscSolidShape;

  /// A tap on the pointer's line through [through], seen from
  /// [towardsViewer], on whatever of [hits] the canvas found there.
  ToolInput tap(
    Vec3 through,
    List<GeoObject> hits, {
    Vec3 towardsViewer = above,
    Vec3? ground,
  }) {
    final onGround =
        ground ?? through - towardsViewer * (through.z / towardsViewer.z);
    return ToolInput(
      Vec2(onGround.x, onGround.y),
      hit: hits.firstOrNull,
      extraHits: hits.skip(1).toList(),
      objects: c.objects,
      viewDirection: towardsViewer * -1.0,
      spacePointOn: (plane) => onGround,
      surfacePointOn: (solid) {
        final shape = solid is GeoRoundSolid ? solid.shape : null;
        final inside = shape?.span(through, towardsViewer);
        return inside == null ? null : through + towardsViewer * inside.$2;
      },
    );
  }

  group('resolveSpacePoint on a cone or a cylinder', () {
    test('a tap on the side makes a point of the side', () {
      for (final solid in <GeoRoundSolid>[cone, cylinder]) {
        final on = sideOf(solid).sidePoint(-1.3, 0.4);
        final made = resolveSpacePoint(
          tap(on, [solid], towardsViewer: inFront),
          newId,
        );
        expect(made.refusal, isNull);
        final point = made.resolved!.point as PointOnSide;
        expect(made.resolved!.isNew, isTrue);
        expect(point.solid, same(solid));
        expect(point.spacePosition!.distanceTo(on), lessThan(1e-9));
      }
    });

    test('a tap on a flat end is refused as it was: a point behind the '
        'solid is not what was meant', () {
      final made = resolveSpacePoint(
        tap(const Vec3(103, 4, 0), [cylinder]),
        newId,
      );
      expect(made.resolved, isNull);
      expect(made.refusal, ScopeRefusal.wantsPoint);
    });

    test('so is a side that stands behind the ground of the active plane', () {
      final made = resolveSpacePoint(
        tap(const Vec3(9, 12, 0), [cone], ground: const Vec3(9, 12, 500)),
        newId,
      );
      expect(made.resolved, isNull);
      expect(made.refusal, ScopeRefusal.wantsPoint);
    });

    test('an existing point of the side is taken as it is', () {
      final p = PointOnSide(
        id: 'p',
        solid: cone,
        parameter: SideParameter(0.9, 0.5),
      );
      c.add(p);
      final made = resolveSpacePoint(tap(p.spacePosition!, [p, cone]), newId);
      expect(made.resolved!.point, same(p));
      expect(made.resolved!.isNew, isFalse);
    });
  });

  group('the tools of space take their points on a side', () {
    /// Gives [tool] each of [taps] through the scope, as the notifier
    /// does, applies what it commits and returns every result.
    List<ToolResult> give(Tool tool, List<ToolInput> taps) {
      final scope = PlaneScope();
      final results = <ToolResult>[];
      for (final input in taps) {
        final result = tool.onInput(scope.adapt(input, tool, newId).input!);
        results.add(result);
        if (result case ToolCommitted(:final command)) {
          scope.commit(command).apply(c);
        }
      }
      return results;
    }

    List<PointOnSide> glued() => c.objects.whereType<PointOnSide>().toList();

    ToolInput onTheSide(GeoRoundSolid solid, double angle, double along) => tap(
      sideOf(solid).sidePoint(angle, along),
      [solid],
      towardsViewer: inFront,
    );

    test('Segment: an end on the cone and an end on the cylinder, in one '
        'command', () {
      final before = c.objects.length;
      final tool = TwoPointTool(
        newId: newId,
        build: (id, a, b) => Segment(id: id, point1: a, point2: b),
        scope: ToolScope.space,
      );
      final results = give(tool, [
        onTheSide(cone, -1.3, 0.4),
        onTheSide(cylinder, -1.8, 0.7),
      ]);
      expect(results.last, isA<ToolCommitted>());
      expect(glued().map((point) => point.solid), [cone, cylinder]);
      expect(c.objects.last.parents, glued());
      expect(c.objects, hasLength(before + 3));
      (results.last as ToolCommitted).command.undo(c);
      expect(c.objects, hasLength(before));
    });

    test('Plane: three taps on the cone make the plane through three '
        'points of its side', () {
      final results = give(PlaneTool(newId: newId), [
        onTheSide(cone, -1.3, 0.4),
        onTheSide(cone, -1.9, 0.2),
        onTheSide(cone, -1.0, 0.7),
      ]);
      expect(results.last, isA<ToolCommitted>());
      expect(glued(), hasLength(3));
      expect(c.objects.last, isA<ThreePointPlane>());
      expect(c.objects.last.parents, glued());
      expect(c.objects.last.isDefined, isTrue);
    });

    test('Perpendicular to a plane: the point is on the cylinder', () {
      final plane = ThreePointPlane(
        id: 'wall',
        point1: c.byId('ko')! as GeoPoint,
        point2: c.byId('kr')! as GeoPoint,
        point3: apex,
      );
      c.add(plane);
      final results = give(
        PointAndPlaneTool(newId: newId, build: buildPerpendicularToPlane),
        [
          onTheSide(cylinder, -1.8, 0.7),
          tap(const Vec3(10, 0, 0), [plane]),
        ],
      );
      expect(results.last, isA<ToolCommitted>());
      expect(c.objects.last.parents, [glued().single, plane]);
      expect(c.objects.last.isDefined, isTrue);
    });

    test('a flat end gives these tools no point: a point behind the solid '
        'is not what was meant', () {
      final results = give(PlaneTool(newId: newId), [
        tap(const Vec3(103, 4, 0), [cylinder]),
      ]);
      expect((results.single as ToolRefused).reason, ScopeRefusal.wantsPoint);
      expect(glued(), isEmpty);
    });

    test('a tool of the plane still sees through a side: a circle\'s '
        'centre tapped on the cone is a point of the plane', () {
      final free = c.objects.whereType<FreePoint>().length;
      final tool = TwoPointTool(
        newId: newId,
        build: (id, a, b) => CircleCenterPoint(id: id, center: a, onCircle: b),
      );
      give(tool, [
        onTheSide(cone, -1.3, 0.4),
        tap(const Vec3(300, 300, 0), []),
      ]);
      expect(glued(), isEmpty);
      expect(c.objects.whereType<FreePoint>(), hasLength(free + 2));
    });
  });

  group('onSide', () {
    test('a point glued to the side, the ends of its line, and a cone\'s '
        'apex are on the side by construction; nothing else is', () {
      final p = PointOnSide(
        id: 'p',
        solid: cone,
        parameter: SideParameter(0.9, 0.5),
      );
      final q = PointOnSide(
        id: 'q',
        solid: cylinder,
        parameter: SideParameter(0.9, 0.5),
      );
      final foot = SideLineEnd(id: 'f', point: q, far: false);
      final top = SideLineEnd(id: 't', point: q, far: true);
      expect(onSide(p, cone), isTrue);
      expect(onSide(p, cylinder), isFalse);
      expect(onSide(q, cylinder), isTrue);
      expect(onSide(foot, cylinder), isTrue);
      expect(onSide(top, cylinder), isTrue);
      expect(onSide(top, cone), isFalse);
      expect(onSide(apex, cone), isTrue);
      expect(onSide(apex, cylinder), isFalse);
      // A free point that only happens to sit on the side is not.
      final there = FreePoint(id: 'x', position: const Vec2(15, 0), height: 40);
      expect(onSide(there, cone), isFalse);
    });
  });

  group('SideLineEnd', () {
    test('is on the rim at its point\'s angle, and stays while the point '
        'moves along its line', () {
      final q = PointOnSide(
        id: 'q',
        solid: cylinder,
        parameter: SideParameter(0.9, 0.5),
      );
      final foot = SideLineEnd(id: 'f', point: q, far: false);
      final top = SideLineEnd(id: 't', point: q, far: true);
      c
        ..add(q)
        ..add(foot)
        ..add(top);
      final shape = sideOf(cylinder);
      expect(foot.spacePosition, shape.rim(0.9));
      expect(top.spacePosition, shape.sidePoint(0.9, 1));
      expect(foot.sheet, Sheet.none);
      expect(foot.parents, [q]);
      c.setPointOnSide('q', SideParameter(0.9, 0.1));
      expect(foot.spacePosition, shape.rim(0.9));
      c.setPointOnSide('q', SideParameter(-2, 0.1));
      expect(foot.spacePosition, shape.rim(-2));
      expect(top.spacePosition, shape.sidePoint(-2, 1));
      // It goes with its solid and comes back.
      c.moveFreePoint('yr', const Vec2(100, 0));
      expect(foot.spacePosition, isNull);
      c.moveFreePoint('yr', const Vec2(130, 0));
      expect(foot.spacePosition, shape.rim(-2));
    });

    test('a cone has no far end to make: its line ends at the apex', () {
      final p = PointOnSide(
        id: 'p',
        solid: cone,
        parameter: SideParameter(0.9, 0.5),
      );
      expect(
        () => SideLineEnd(id: 'f', point: p, far: true),
        throwsArgumentError,
      );
      expect(
        SideLineEnd(id: 'f', point: p, far: false).spacePosition,
        sideOf(cone).rim(0.9),
      );
    });
  });

  group('the Generator tool', () {
    /// Gives the tool [input] through the scope, as the notifier does,
    /// and applies what it commits.
    ToolResult give(ToolInput input) {
      final tool = GeneratorTool(newId: newId);
      final scope = PlaneScope();
      final result = tool.onInput(scope.adapt(input, tool, newId).input!);
      if (result case ToolCommitted(:final command)) {
        scope.commit(command).apply(c);
      }
      return result;
    }

    Segment line() => c.objects.whereType<Segment>().last;

    /// Whether [point] is on the segment [line], between its ends.
    void expectOn(Segment line, GeoPoint point) {
      final from = line.point1.spacePosition!;
      final to = line.point2.spacePosition!;
      final at = point.spacePosition!;
      expect((to - from).cross(at - from).norm, lessThan(1e-9));
      final share = (at - from).dot(to - from) / (to - from).normSquared;
      expect(share, inInclusiveRange(-1e-12, 1 + 1e-12));
    }

    test('on a point of a cone\'s side: the line from the rim to the apex '
        'through it, and it follows the point and the cone', () {
      final p = PointOnSide(
        id: 'p',
        solid: cone,
        parameter: SideParameter(0.9, 0.5),
      );
      c.add(p);
      final before = c.objects.length;
      final result = give(tap(p.spacePosition!, [p, cone]));
      expect(result, isA<ToolCommitted>());
      // The foot and the segment: the apex is a point already.
      expect(c.objects, hasLength(before + 2));
      expect(line().point2, same(apex));
      final foot = line().point1 as SideLineEnd;
      expect(foot.far, isFalse);
      expect(foot.spacePosition, sideOf(cone).rim(0.9));
      expectOn(line(), p);

      c.setPointOnSide('p', SideParameter(-2.2, 0.8));
      expectOn(line(), p);
      expect(foot.spacePosition, sideOf(cone).rim(-2.2));
      c.moveFreePoint('ka', const Vec2(40, -25));
      c.moveFreePoint('kr', const Vec2(5, 50));
      expectOn(line(), p);
      // At the apex the line is the one at the angle the point keeps.
      c.setPointOnSide('p', SideParameter(1.1, 1));
      expect(p.spacePosition, apex.spacePosition);
      expect(foot.spacePosition, sideOf(cone).rim(1.1));

      (result as ToolCommitted).command.undo(c);
      expect(c.objects, hasLength(before));
    });

    test('on a point of a cylinder\'s side: the line from rim to rim', () {
      final q = PointOnSide(
        id: 'q',
        solid: cylinder,
        parameter: SideParameter(-0.4, 0.3),
      );
      c.add(q);
      final before = c.objects.length;
      give(tap(q.spacePosition!, [q, cylinder]));
      expect(c.objects, hasLength(before + 3));
      final foot = line().point1 as SideLineEnd;
      final top = line().point2 as SideLineEnd;
      expect(foot.far, isFalse);
      expect(top.far, isTrue);
      expect(
        (top.spacePosition! - foot.spacePosition!).distanceTo(
          sideOf(cylinder).rise,
        ),
        lessThan(1e-12),
      );
      expectOn(line(), q);
      c.setPointOnSide('q', SideParameter(2.9, 0.95));
      c.moveFreePoint('yt', const Vec2(160, 30));
      expectOn(line(), q);
    });

    test('on the bare side: the point, the ends and the line, in one '
        'command', () {
      for (final solid in <GeoRoundSolid>[cone, cylinder]) {
        final before = c.objects.length;
        final on = sideOf(solid).sidePoint(-1.3, 0.4);
        final result = give(tap(on, [solid], towardsViewer: inFront));
        expect(c.objects, hasLength(before + (solid is Cone ? 3 : 4)));
        final point = c.objects.whereType<PointOnSide>().last;
        expect(point.solid, same(solid));
        expect(point.spacePosition!.distanceTo(on), lessThan(1e-9));
        expectOn(line(), point);
        for (final object in c.objects.skip(before)) {
          expect(object.isDefined, isTrue);
        }
        (result as ToolCommitted).command.undo(c);
        expect(c.objects, hasLength(before));
      }
    });

    test('a second line through the same point is not made', () {
      final p = PointOnSide(
        id: 'p',
        solid: cone,
        parameter: SideParameter(0.9, 0.5),
      );
      c.add(p);
      give(tap(p.spacePosition!, [p, cone]));
      final after = c.objects.length;
      final again = give(tap(p.spacePosition!, [p, cone]));
      expect(again, isA<ToolIgnored>());
      expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
      expect(c.objects, hasLength(after));
    });

    test('anything else is refused, with the reason', () {
      final before = c.objects.length;
      for (final input in [
        // A point that is not glued to a side: the apex, a free point.
        tap(apex.spacePosition!, [apex, cone]),
        tap(Vec3.zero, [c.byId('ko')!, cone]),
        // A flat end of the cylinder, and the base of the cone from below.
        tap(const Vec3(103, 4, 0), [cylinder]),
        tap(const Vec3(9, 12, 0), [cone], towardsViewer: const Vec3(0, 0, -1)),
        // A sphere, and bare ground.
        tap(const Vec3(3, 100, 0), [ball]),
        tap(const Vec3(300, 300, 0), []),
      ]) {
        final result = give(input);
        expect(result, isA<ToolRefused>());
        expect((result as ToolRefused).reason, ScopeRefusal.notOnSide);
      }
      expect(c.objects, hasLength(before));
    });

    test('is a tool of space with nothing held between taps', () {
      final tool = GeneratorTool(newId: newId);
      expect(tool.scope, ToolScope.space);
      expect(tool.hasPartialInput, isFalse);
      tool.reset();
    });
  });
}

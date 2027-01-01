// Intent 030: a point glued to the side of a cone or a cylinder, placed
// by the Point tool and moved by a session that ends in one command.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/set_point_on_side_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/side_slide_session.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';

void main() {
  late Construction c;
  late CircleCenterPoint coneBase;
  late Cone cone;
  late Cylinder cylinder;
  var ids = 0;
  String newId() => 'n${ids++}';

  /// A right cone of radius 30 and height 80 on the origin, and a right
  /// cylinder of the same size on (100, 0).
  setUp(() {
    ids = 0;
    c = Construction();
    final ko = FreePoint(id: 'ko', position: Vec2.zero);
    final kr = FreePoint(id: 'kr', position: const Vec2(30, 0));
    coneBase = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
    final ka = FreePoint(id: 'ka', position: Vec2.zero, height: 80);
    cone = Cone(id: 'cone', base: coneBase, apex: ka);
    final yo = FreePoint(id: 'yo', position: const Vec2(100, 0));
    final yr = FreePoint(id: 'yr', position: const Vec2(130, 0));
    final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
    final yt = FreePoint(id: 'yt', position: const Vec2(100, 0), height: 80);
    cylinder = Cylinder(id: 'cyl', base: yc, top: yt);
    for (final object in <GeoObject>[
      ko,
      kr,
      coneBase,
      ka,
      cone,
      yo,
      yr,
      yc,
      yt,
      cylinder,
    ]) {
      c.add(object);
    }
  });

  const above = Vec3(0, 0, 1);
  final inFront = const Vec3(0, -1, 0.25).normalizedOrNull!;

  /// A tap on the pointer's line through [through], seen from
  /// [towardsViewer], on whatever of [hits] the canvas found there.
  ToolInput tap(
    Vec3 through,
    List<GeoObject> hits, {
    Vec3 towardsViewer = above,
    bool saysTheView = true,
    Vec3? ground,
    double reach = 0,
  }) {
    // Where the pointer's line meets the base plane.
    final onGround =
        ground ?? through - towardsViewer * (through.z / towardsViewer.z);
    return ToolInput(
      Vec2(onGround.x, onGround.y),
      hit: hits.firstOrNull,
      extraHits: hits.skip(1).toList(),
      snapThreshold: reach,
      objects: c.objects,
      viewDirection: saysTheView ? towardsViewer * -1.0 : null,
      spacePointOn: (plane) => onGround,
      // As the canvas answers: where the view ray comes into the solid,
      // null where the tap is over none of it.
      surfacePointOn: (solid) {
        final shape = solid is GeoRoundSolid ? solid.shape : null;
        final inside = shape?.span(through, towardsViewer);
        return inside == null ? null : through + towardsViewer * inside.$2;
      },
    );
  }

  ToolResult pointToolOn(ToolInput input) {
    final tool = PointTool(newId: newId);
    final scoped = PlaneScope().adapt(input, tool, newId);
    return tool.onInput(scoped.input!);
  }

  GeoObject made(ToolResult result) {
    final command = (result as ToolCommitted).command as AddObjectCommand;
    command.apply(c);
    return c.objects.last;
  }

  group('the Point tool on the side of a cone or a cylinder', () {
    test('a cone from above: a point under the tap, in one command', () {
      final result = pointToolOn(tap(const Vec3(9, 12, 0), [cone]));
      final glued = made(result) as PointOnSide;
      expect(glued.solid, same(cone));
      // 15 from the axis is half way up.
      expect(
        glued.spacePosition!.distanceTo(const Vec3(9, 12, 40)),
        lessThan(1e-12),
      );
      expect(glued.parameter.along, closeTo(0.5, 1e-15));
      ((result as ToolCommitted).command as AddObjectCommand).undo(c);
      expect(c.objects, hasLength(10));
    });

    test('each solid from in front: the point under the tap, on the part '
        'that faces the viewer', () {
      for (final (solid, angle, along) in [
        (cone, -1.2, 0.3),
        (cone, -2.0, 0.85),
        (cylinder, -1.2, 0.3),
        (cylinder, -1.9, 0.9),
      ]) {
        final shape = solid.shape! as DiscSolidShape;
        final on = shape.sidePoint(angle, along);
        final glued = made(
          pointToolOn(tap(on, [solid], towardsViewer: inFront)),
        ) as PointOnSide;
        expect(glued.solid, same(solid));
        expect(glued.spacePosition!.distanceTo(on), lessThan(1e-9));
        expect(glued.parameter.angle, closeTo(angle, 1e-9));
        expect(glued.parameter.along, closeTo(along, 1e-9));
      }
    });

    test('a tap through the part that faces away lands on the part that '
        'faces the viewer', () {
      final behind = (cylinder.shape! as DiscSolidShape).sidePoint(1.2, 0.3);
      final glued = made(
        pointToolOn(tap(behind, [cylinder], towardsViewer: inFront)),
      ) as PointOnSide;
      expect(glued.spacePosition!.distanceTo(behind), greaterThan(10));
      expect(
        (cylinder.shape! as DiscSolidShape)
            .sideNormal(glued.parameter.angle)
            .dot(inFront),
        greaterThan(0),
      );
    });

    test('a flat end is not the side: the tap is the plane\'s, as it was', () {
      // The far end of the cylinder, from above.
      final onTop = made(pointToolOn(tap(const Vec3(103, 4, 0), [cylinder])));
      expect((onTop as FreePoint).position, const Vec2(103, 4));
      // The base of the cone, from below.
      final under = made(
        pointToolOn(
          tap(const Vec3(9, 12, 0), [
            cone,
          ], towardsViewer: const Vec3(0, 0, -1)),
        ),
      );
      expect((under as FreePoint).position, const Vec2(9, 12));
    });

    test('a tap beside the solid is a free point of the plane', () {
      final beside = made(pointToolOn(tap(const Vec3(50, 40, 0), [cone])));
      expect((beside as FreePoint).position, const Vec2(50, 40));
    });

    test('the base circle within reach takes the point as its own', () {
      final input = tap(const Vec3(30, 0, 0), [coneBase, cone]);
      final glued = made(pointToolOn(input));
      expect(glued, isA<PointOnObject>());
      expect((glued as PointOnObject).curve, same(coneBase));
    });

    test('a curve within reach takes the point before the side does, '
        'also where it is only behind the side: a stroke under the finger '
        'is what was tapped', () {
      // Low on the front of the cone. The pointer's line goes on through
      // it to the base plane just inside the far rim.
      final low = cone.shape!.sidePoint(-1.5707963267948966, 0.17);
      final input = tap(
        low,
        [coneBase, cone],
        towardsViewer: inFront,
        reach: 8,
      );
      expect((input.position - const Vec2(0, 30)).norm, lessThan(8));
      expect(made(pointToolOn(input)), isA<PointOnObject>());
      // Out of reach of it, the side has the tap.
      final higher = cone.shape!.sidePoint(-1.5707963267948966, 0.4);
      final onSide = tap(
        higher,
        [coneBase, cone],
        towardsViewer: inFront,
        reach: 8,
      );
      expect(made(pointToolOn(onSide)), isA<PointOnSide>());
    });

    test('a side behind the ground of the active plane is not what was '
        'tapped', () {
      final input = tap(const Vec3(9, 12, 0), [
        cone,
      ], ground: const Vec3(9, 12, 500));
      expect(made(pointToolOn(input)), isA<FreePoint>());
    });

    test('an input that does not say which way the viewer looks puts no '
        'point on a side', () {
      final input = tap(const Vec3(9, 12, 0), [cone], saysTheView: false);
      expect(made(pointToolOn(input)), isA<FreePoint>());
    });

    test('an existing point of the side under the tap is not doubled: it '
        'is a point of space, and the scope says so', () {
      final p = PointOnSide(
        id: 'p',
        solid: cone,
        parameter: SideParameter(0.9, 0.5),
      );
      c.add(p);
      final scoped = PlaneScope().adapt(
        tap(p.spacePosition!, [p, cone]),
        PointTool(newId: newId),
        newId,
      );
      expect(scoped.input, isNull);
      expect(scoped.refusal, ScopeRefusal.notInPlane);
    });
  });

  group('a tool of space that collects points', () {
    test('Segment: a tap on the cone and one on the cylinder join a point '
        'of each, in one command', () {
      final tool = TwoPointTool(
        newId: newId,
        scope: ToolScope.space,
        build: (id, a, b) => Segment(id: id, point1: a, point2: b),
      );
      final scope = PlaneScope();
      final onCone = (cone.shape! as DiscSolidShape).sidePoint(-1.2, 0.3);
      final onCylinder = (cylinder.shape! as DiscSolidShape).sidePoint(
        -1.9,
        0.9,
      );
      late ToolResult result;
      for (final input in [
        tap(onCone, [cone], towardsViewer: inFront),
        tap(onCylinder, [cylinder], towardsViewer: inFront),
      ]) {
        result = tool.onInput(scope.adapt(input, tool, newId).input!);
      }
      (result as ToolCommitted).command.apply(c);
      final ends = c.objects.whereType<PointOnSide>().toList();
      expect(ends, hasLength(2));
      expect(ends[0].spacePosition!.distanceTo(onCone), lessThan(1e-9));
      expect(ends[1].spacePosition!.distanceTo(onCylinder), lessThan(1e-9));
      expect(c.objects.last.parents, ends);
      result.command.undo(c);
      expect(c.objects, hasLength(10));
    });

    test('a tool of the plane still sees through the side to the plane', () {
      final tool = TwoPointTool(
        newId: newId,
        build: (id, a, b) => CircleCenterPoint(id: id, center: a, onCircle: b),
      );
      final scope = PlaneScope();
      late ToolResult result;
      for (final input in [
        tap(const Vec3(9, 12, 0), [cone]),
        tap(const Vec3(50, 40, 0), []),
      ]) {
        result = tool.onInput(scope.adapt(input, tool, newId).input!);
      }
      (result as ToolCommitted).command.apply(c);
      expect(c.objects.whereType<PointOnSide>(), isEmpty);
    });
  });

  group('SideSlideSession', () {
    late PointOnSide p;

    setUp(() {
      p = PointOnSide(id: 'p', solid: cone, parameter: SideParameter(0.9, 0.5));
      c.add(p);
    });

    test('previews where the canvas says, and ends in one command that '
        'undoes to the bit', () {
      final stored = p.parameter;
      final was = p.spacePosition;
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: -2, along: 0.25);
      final shape = cone.shape!;
      expect(p.spacePosition, shape.sidePoint(-2, 0.25));
      session.update(angle: 1.5, along: 0.75);
      final reached = p.spacePosition!;
      expect(reached, shape.sidePoint(1.5, 0.75));

      final command = session.end()! as SetPointOnSideCommand;
      // The preview is rolled back: the command is what moves the point.
      expect(identical(p.parameter, stored), isTrue);
      expect(p.spacePosition, was);
      expect(identical(command.from, stored), isTrue);
      expect(command.to, SideParameter(1.5, 0.75));

      command.apply(c);
      expect(p.spacePosition, reached);
      command.undo(c);
      expect(identical(p.parameter, stored), isTrue);
      expect(p.spacePosition, was);
    });

    test('what it writes is within a turn and between the ends', () {
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: 7, along: 1.5);
      expect(p.parameter.along, 1);
      expect(p.parameter.angle, inInclusiveRange(-3.2, 3.2));
      session.update(angle: 0.5, along: -0.2);
      expect(p.parameter, SideParameter(0.5, 0));
      session.cancel();
    });

    test('to the apex and away: at the apex the angle is the one it '
        'arrived with, and it leaves along the line it is sent down', () {
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: 0.6, along: 0.9);
      // The canvas reads no angle at the apex.
      session.update(along: 1);
      expect(p.spacePosition, cone.shape!.apex);
      expect(p.parameter, SideParameter(0.6, 1));
      session.update(angle: -2.5, along: 0.7);
      final command = session.end()! as SetPointOnSideCommand;
      expect(command.to, SideParameter(-2.5, 0.7));
    });

    test('a reading that says no share keeps the share', () {
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: 2.2);
      expect(p.parameter, SideParameter(2.2, 0.5));
      session.cancel();
    });

    test('a drag that never moved, or came back to the bit, is no '
        'command', () {
      expect(SideSlideSession.start(c, p)!.end(), isNull);
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: -1, along: 0.1);
      session.update(angle: 0.9, along: 0.5);
      expect(session.end(), isNull);
    });

    test('cancel puts the stored value back, to the bit', () {
      final stored = p.parameter;
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: -1, along: 0.1);
      session.cancel();
      expect(identical(p.parameter, stored), isTrue);
      expect(session.end(), isNull);
    });

    test('the solid does not move, and what rests on the point does', () {
      final apex = c.byId('ka')! as FreePoint;
      final spoke = Segment(id: 'e', point1: apex, point2: p);
      c.add(spoke);
      final shapeWas = cone.shape!;
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: 3, along: 0);
      expect(cone.shape, shapeWas);
      expect(p.spacePosition!.z, 0);
      expect(
        spoke.spaceParameterFrame!.direction
            .cross(p.spacePosition! - apex.spacePosition!)
            .norm,
        lessThan(1e-9),
      );
      session.cancel();
    });

    test('numbers that are none are not written', () {
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: double.nan, along: 0.2);
      session.update(angle: 1, along: double.infinity);
      expect(session.end(), isNull);
    });

    test('a point deleted under the gesture is survived', () {
      final session = SideSlideSession.start(c, p)!;
      session.update(angle: -1, along: 0.1);
      c.removeWithDependents('p');
      session.update(angle: 1, along: 0.2);
      expect(session.end(), isNotNull);
      session.cancel();
    });

    test('a point with no position cannot be grabbed', () {
      c.moveFreePoint('kr', Vec2.zero);
      expect(cone.isDefined, isFalse);
      expect(SideSlideSession.start(c, p), isNull);
    });
  });
}

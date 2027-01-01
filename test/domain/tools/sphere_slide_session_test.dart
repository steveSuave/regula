// Intent 022: a point glued to a sphere, placed by the Point tool and
// moved by a session that ends in one command.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/set_point_on_sphere_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/sphere_slide_session.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';

void main() {
  late Construction c;
  late FreePoint centre;
  late Sphere ball;
  var ids = 0;
  String newId() => 'n${ids++}';

  /// A sphere of radius 5 about (0, 0, 10), seen from above.
  setUp(() {
    ids = 0;
    c = Construction();
    centre = FreePoint(id: 'o', position: Vec2.zero, height: 10);
    final through = FreePoint(id: 'r', position: const Vec2(3, 4), height: 10);
    ball = Sphere(id: 's', centre: centre, through: through);
    c
      ..add(centre)
      ..add(through)
      ..add(ball);
  });

  const down = Vec3(0, 0, -1);

  /// A tap at ([x], [y]) of the base plane, seen from straight above, on
  /// whatever of [hits] the canvas found there.
  ToolInput tap(
    double x,
    double y,
    List<GeoObject> hits, {
    bool placed = true,
    Vec3? view = down,
  }) => ToolInput(
    Vec2(x, y),
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    placed: placed,
    viewDirection: view,
    spacePointOn: (plane) => Vec3(x, y, 0),
    // As the canvas answers: null where the tap is over none of it.
    surfacePointOn: (solid) {
      final sphere = solid is Sphere ? solid.sphere3 : null;
      final meets = sphere?.meetLine(Vec3(x, y, 0), Vec3.unitZ);
      return meets == null ? null : Vec3(x, y, meets.$2);
    },
  );

  ToolResult pointToolOn(ToolInput input) {
    final tool = PointTool(newId: newId);
    final scoped = PlaneScope().adapt(input, tool, newId);
    return tool.onInput(scoped.input!);
  }

  group('the Point tool on a sphere', () {
    test('glues a point under the tap, on the side that faces the '
        'viewer, in one command', () {
      final result = pointToolOn(tap(3, 0, [ball]));
      final command = (result as ToolCommitted).command as AddObjectCommand;
      command.apply(c);
      final glued = c.objects.last as PointOnSphere;
      expect(glued.sphere, same(ball));
      expect(
        glued.spacePosition!.distanceTo(const Vec3(3, 0, 14)),
        lessThan(1e-12),
      );
      command.undo(c);
      expect(c.objects, hasLength(3));
    });

    test('a tap beside it is a free point of the plane, as it was', () {
      final result = pointToolOn(tap(30, 0, [ball]));
      final command = (result as ToolCommitted).command as AddObjectCommand;
      command.apply(c);
      final made = c.objects.last as FreePoint;
      expect(made.position, const Vec2(30, 0));
    });

    test('an existing point of the sphere under the tap is not doubled: '
        'it is a point of space, and the scope says so as for any other', () {
      final p = PointOnSphere.near(
        id: 'p',
        sphere: ball,
        position: const Vec3(3, 0, 14),
      );
      c.add(p);
      final scoped = PlaneScope().adapt(
        tap(3, 0, [p, ball]),
        PointTool(newId: newId),
        newId,
      );
      expect(scoped.input, isNull);
      expect(scoped.refusal, ScopeRefusal.notInPlane);
    });

    test('a sphere behind the ground of the active plane is not what was '
        'tapped', () {
      // Seen from below, the base plane is in front of the sphere.
      final result = pointToolOn(tap(3, 0, [ball], view: Vec3.unitZ));
      final command = (result as ToolCommitted).command as AddObjectCommand;
      command.apply(c);
      expect(c.objects.last, isA<FreePoint>());
    });

    test('a tap that names no point of the plane still names one of the '
        'sphere', () {
      final result = pointToolOn(tap(0, 4, [ball], placed: false));
      final command = (result as ToolCommitted).command as AddObjectCommand;
      command.apply(c);
      final glued = c.objects.last as PointOnSphere;
      expect(
        glued.spacePosition!.distanceTo(const Vec3(0, 4, 13)),
        lessThan(1e-12),
      );
    });

    test('an input that does not say which way the viewer looks gives the '
        'sphere the tap', () {
      final result = pointToolOn(tap(0, 0, [ball], view: null));
      final command = (result as ToolCommitted).command as AddObjectCommand;
      command.apply(c);
      expect(
        (c.objects.last as PointOnSphere).spacePosition,
        const Vec3(0, 0, 15),
      );
    });

    test('no other tool of this stage makes a point there: a segment '
        'tapped on a sphere starts in the plane behind it', () {
      final tool = TwoPointTool(
        newId: newId,
        scope: ToolScope.space,
        build: (id, a, b) => Segment(id: id, point1: a, point2: b),
      );
      final scoped = PlaneScope().adapt(tap(3, 0, [ball]), tool, newId);
      tool.onInput(scoped.input!);
      final result = tool.onInput(
        PlaneScope().adapt(tap(30, 0, []), tool, newId).input!,
      );
      (result as ToolCommitted).command.apply(c);
      expect(c.objects.whereType<PointOnSphere>(), isEmpty);
      expect(c.objects.whereType<FreePoint>(), hasLength(4));
    });
  });

  group('SphereSlideSession', () {
    late PointOnSphere p;

    setUp(() {
      p = PointOnSphere.near(
        id: 'p',
        sphere: ball,
        position: const Vec3(3, 0, 14),
      );
      c.add(p);
    });

    test('previews where the canvas says, and ends in one command that '
        'undoes to the bit', () {
      final stored = p.parameter;
      final was = p.spacePosition;
      final session = SphereSlideSession.start(c, p)!;
      session.update(const Vec3(0, 4, 13));
      expect(
        p.spacePosition!.distanceTo(const Vec3(0, 4, 13)),
        lessThan(1e-12),
      );
      session.update(const Vec3(0, -5, 10));
      final reached = p.spacePosition!;
      expect(reached.distanceTo(const Vec3(0, -5, 10)), lessThan(1e-12));

      final command = session.end()! as SetPointOnSphereCommand;
      // The preview is rolled back: the command is what moves the point.
      expect(identical(p.parameter, stored), isTrue);
      expect(p.spacePosition, was);
      expect(identical(command.from, stored), isTrue);

      command.apply(c);
      expect(p.spacePosition, reached);
      command.undo(c);
      expect(identical(p.parameter, stored), isTrue);
      expect(p.spacePosition, was);
    });

    test('a place off the sphere is read as the point nearest it', () {
      final session = SphereSlideSession.start(c, p)!;
      session.update(const Vec3(0, 0, 900));
      expect(p.spacePosition, const Vec3(0, 0, 15));
      session.cancel();
    });

    test('a drag that never moved, or came back to the bit, is no '
        'command', () {
      expect(SphereSlideSession.start(c, p)!.end(), isNull);
      final session = SphereSlideSession.start(c, p)!;
      final home = p.spacePosition!;
      session.update(const Vec3(0, 4, 13));
      session.update(home);
      expect(session.end(), isNull);
    });

    test('cancel puts the stored value back, to the bit', () {
      final stored = p.parameter;
      final session = SphereSlideSession.start(c, p)!;
      session.update(const Vec3(0, 4, 13));
      session.cancel();
      expect(identical(p.parameter, stored), isTrue);
      expect(session.end(), isNull);
    });

    test('the sphere does not move, and what rests on the point does', () {
      final spoke = Segment(id: 'e', point1: centre, point2: p);
      c.add(spoke);
      final sphereWas = ball.sphere3!;
      final session = SphereSlideSession.start(c, p)!;
      session.update(const Vec3(-5, 0, 10));
      expect(ball.sphere3!.centre, sphereWas.centre);
      expect(ball.sphere3!.radiusSquared, sphereWas.radiusSquared);
      expect(
        spoke.spaceParameterFrame!.direction.normalizedOrNull!.distanceTo(
          const Vec3(-1, 0, 0),
        ),
        lessThan(1e-15),
      );
      session.cancel();
    });

    test('the centre names no direction, and the point stays', () {
      final session = SphereSlideSession.start(c, p)!;
      final was = p.spacePosition;
      session.update(const Vec3(0, 0, 10));
      expect(p.spacePosition, was);
      expect(session.end(), isNull);
    });

    test('a point deleted under the gesture is survived', () {
      final session = SphereSlideSession.start(c, p)!;
      session.update(const Vec3(0, 4, 13));
      c.removeWithDependents('p');
      session.update(const Vec3(0, -4, 13));
      expect(session.end(), isNotNull);
      session.cancel();
    });

    test('a point with no position cannot be grabbed', () {
      c.moveFreePoint('r', Vec2.zero);
      expect(ball.isDefined, isFalse);
      expect(SphereSlideSession.start(c, p), isNull);
    });
  });
}

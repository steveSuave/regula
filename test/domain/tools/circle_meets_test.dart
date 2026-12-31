// Intent 019, stage B: a circle met by a sphere and by a plane, with the
// Intersection tool, and the hidden cut the Section tool shows.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/bifocal_conic.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/plane_trace_line.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_meet_plane.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/plane_frame.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/tangent_plane_tool.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  late IntersectionTool tool;
  var ids = 0;
  String newId() => 'n${ids++}';

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  /// A tap on [hits] whose ray runs through [through], looking along
  /// [view], with [plane] active.
  ToolInput tap(
    List<GeoObject> hits, {
    Vec3 through = Vec3.zero,
    Vec3 view = const Vec3(0, 0, -1),
    GeoPlane? plane,
  }) {
    Vec3? on(PlaneFrame? frame) {
      final along = frame == null ? 0.0 : view.dot(frame.normal);
      return frame == null || along.abs() < 1e-6
          ? null
          : through - view * (frame.heightOf(through) / along);
    }

    final frame = plane == null ? PlaneFrame.base : plane.frame;
    final at = on(frame);
    return ToolInput(
      at == null ? Vec2.zero : frame!.pull(at),
      hit: hits.firstOrNull,
      extraHits: hits.skip(1).toList(),
      objects: c.objects,
      snapThreshold: 1,
      plane: plane,
      placed: at != null,
      spacePointOn: (p) => on(p == null ? PlaneFrame.base : p.frame),
      viewDirection: view,
    );
  }

  /// Applies a committed result, undoes it, applies it again, and says how
  /// many objects it added.
  int apply(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    final before = c.length;
    final command = (result as ToolCommitted).command..apply(c);
    final count = c.length - before;
    command.undo(c);
    expect(c.length, before);
    command.apply(c);
    return count;
  }

  Matcher ignoredFor(ScopeRefusal why) =>
      isA<ToolIgnored>().having((r) => r.why, 'why', why);

  void expectAt(GeoPoint p, double x, double y, [double z = 0]) => expect(
    p.spacePosition!.distanceTo(Vec3(x, y, z)),
    lessThan(1e-9),
    reason: '${p.id} at ${p.spacePosition}',
  );

  List<IntersectionPoint> meets() =>
      c.objects.whereType<IntersectionPoint>().toList();

  late FreePoint o;
  late CircleCenterPoint ring;

  setUp(() {
    ids = 0;
    c = Construction();
    tool = IntersectionTool(newId: newId);
    o = point('o', 0, 0);
    ring = added(
      CircleCenterPoint(id: 'k', center: o, onCircle: point('a', 5, 0)),
    );
  });

  group('a circle and a sphere', () {
    late FixedRadiusSphere ball;

    // Over the base plane it cuts the circle of radius 5 about (6, 0),
    // which crosses the ring at (3, ±4).
    setUp(
      () => ball = added(
        FixedRadiusSphere(id: 'b', centre: point('m', 6, 0, 12), radius: 13),
      ),
    );

    test('the meet nearer the tap, then the other, then nothing', () {
      expect(tool.onInput(tap([ring])), isA<ToolAccepted>());
      final first = tool.onInput(tap([ball], through: const Vec3(3, -3, 0)));
      expect(apply(first), 2);
      expect(tool.hasPartialInput, isFalse);
      expectAt(meets().single, 3, -4);
      final cut = c.objects.whereType<SphereSectionCircle>().single;
      expect(cut.attributes.visible, isFalse);
      expect(cut.plane, isNull);
      // The same place again, the other way round: the other meet, on the
      // cut that is there.
      tool.onInput(tap([ball]));
      expect(
        apply(tool.onInput(tap([ring], through: const Vec3(3, -3, 0)))),
        1,
      );
      expectAt(meets().last, 3, 4);
      tool.onInput(tap([ball]));
      expect(tool.onInput(tap([ring])), ignoredFor(ScopeRefusal.alreadyThere));
      expect(tool.hasPartialInput, isTrue);
    });

    test('each is on the sphere by construction, so a plane can touch it '
        'there', () {
      tool.onInput(tap([ring]));
      apply(tool.onInput(tap([ball])));
      final meet = meets().single;
      expect(onSphere(meet, ball), isTrue);
      final tangent = TangentPlaneTool(newId: newId)..onInput(tap([ball]));
      apply(tangent.onInput(tap([meet])));
      expect(c.objects.whereType<SphereTangentPlane>().single.isDefined, true);
    });

    test('a cut that is there and seen is used, and stays seen', () {
      final cut = added(SphereSectionCircle(id: 'cut', sphere: ball));
      tool.onInput(tap([ring]));
      expect(apply(tool.onInput(tap([ball]))), 1);
      expect(meets().single.parents, contains(cut));
      expect(cut.attributes.visible, isTrue);
    });

    test('the tap is read on the circle, along the view, whatever plane is '
        'active', () {
      final wall = added(
        ThreePointPlane(
          id: 'w',
          point1: point('w1', 0, -9),
          point2: point('w2', 1, -9),
          point3: point('w3', 0, -9, 1),
        ),
      );
      const view = Vec3(0, 0.8, -0.6);
      for (final (y, plane) in [(4.0, wall), (-4.0, null)]) {
        // From in front of the wall, over the meet.
        final eye = Vec3(3, y, 0) - view * 30;
        tool.onInput(tap([ring]));
        apply(
          tool.onInput(tap([ball], through: eye, view: view, plane: plane)),
        );
        expectAt(meets().last, 3, y);
      }
    });

    test('with the plane of the circle edge-on they come in turn', () {
      const level = Vec3(0, 1, 0);
      for (var i = 0; i < 2; i++) {
        tool.onInput(tap([ring], view: level));
        apply(tool.onInput(tap([ball], view: level)));
      }
      expect({for (final p in meets()) p.spacePosition!.y.round()}, {4, -4});
    });

    test('a circle drawn on the sphere is refused, and one with no plane', () {
      final cut = added(SphereSectionCircle(id: 'cut', sphere: ball));
      final other = added(
        FixedRadiusSphere(id: 'b2', centre: point('m2', 0, 0, 12), radius: 13),
      );
      final shared = added(
        SphereMeetPlane(id: 'mp', sphere1: ball, sphere2: other),
      );
      final both = added(SphereMeetCircle(id: 'mc', plane: shared));
      final elsewhere = added(
        FreePoint(id: 'u', position: const Vec2(4, 0), plane: shared),
      );
      final loose = added(
        ThreePointCircle(
          id: 'loose',
          point1: o,
          point2: elsewhere,
          point3: point('v', 0, 4),
        ),
      );
      expect(loose.sheet.exists, isFalse);
      for (final circle in [cut, both, loose]) {
        tool
          ..reset()
          ..onInput(tap([circle]));
        expect(
          tool.onInput(tap([ball])),
          ignoredFor(ScopeRefusal.cannotCombine),
        );
      }
      expect(meets(), isEmpty);
    });

    test('two spheres\' circle meets a circle of its plane on the circle '
        'that is there', () {
      final other = added(
        FixedRadiusSphere(id: 'b2', centre: point('m2', 0, 0, 12), radius: 13),
      );
      final shared = added(
        SphereMeetPlane(id: 'mp', sphere1: ball, sphere2: other),
      );
      final both = added(SphereMeetCircle(id: 'mc', plane: shared));
      final edge = both.circle!.pointAt(1);
      final mine = added(
        FixedRadiusCircle(
          id: 'mine',
          center: added(FreePoint(id: 'mk', position: edge, plane: shared)),
          radius: 2,
        ),
      );
      tool.onInput(tap([mine]));
      expect(apply(tool.onInput(tap([ball]))), 1);
      final at = meets().single.spacePosition!;
      for (final sphere in [ball, other]) {
        expect(at.distanceTo(sphere.spaceCentre!), closeTo(13, 1e-9));
      }
    });

    test('an arc counts through its circle, and an ellipse has up to four '
        'meets', () {
      final arc = added(
        Arc(
          id: 'arc',
          start: point('s', -5, 0),
          via: point('v', -4, 3),
          end: point('e', -3, 4),
        ),
      );
      tool.onInput(tap([arc]));
      apply(tool.onInput(tap([ball], through: const Vec3(3, 4, 0))));
      expectAt(meets().single, 3, 4);
      final ellipse = added(
        BifocalConic(
          id: 'el',
          focus1: point('f1', 2, 0),
          focus2: point('f2', 10, 0),
          point: point('on', 6, 4),
          difference: false,
        ),
      );
      final before = meets().length;
      ToolResult result;
      do {
        tool
          ..reset()
          ..onInput(tap([ellipse]));
        result = tool.onInput(tap([ball]));
        if (result is ToolCommitted) {
          apply(result);
        }
      } while (result is ToolCommitted && meets().length < 9);
      final mine = meets().skip(before).toList();
      expect(mine, hasLength(4));
      for (final p in mine) {
        expect(
          p.spacePosition!.distanceTo(ball.spaceCentre!),
          closeTo(13, 1e-6),
        );
      }
    });

    test('dragged until the circle misses and back, each is where it was, '
        'and undo and redo are to the bit', () {
      for (var i = 0; i < 2; i++) {
        tool.onInput(tap([ring]));
        apply(tool.onInput(tap([ball])));
      }
      final before = [for (final p in meets()) p.spacePosition!];
      final centre = c.byId('m')! as FreePoint;
      final commands = <Command>[];
      void drag(List<Vec2> path) {
        final session = DragSession.start(c, centre, centre.chartPosition)!;
        path.forEach(session.update);
        commands.add(session.end()!..apply(c));
      }

      drag([const Vec2(8, 1), const Vec2(12, 3), const Vec2(20, 4)]);
      expect(meets().any((p) => p.isDefined), isFalse);
      final away = [for (final p in meets()) p.projPoint];
      drag([const Vec2(12, -2), const Vec2(6, 0)]);
      for (final (i, p) in meets().indexed) {
        expect(p.spacePosition!.distanceTo(before[i]), lessThan(1e-9));
      }
      final back = [for (final p in meets()) p.spacePosition];
      commands.last.undo(c);
      expect([for (final p in meets()) p.projPoint], away);
      commands.first.undo(c);
      expect([for (final p in meets()) p.spacePosition], before);
      commands.first.apply(c);
      commands.last.apply(c);
      expect([for (final p in meets()) p.spacePosition], back);
    });

    test('a circle that misses gets both, undefined until it returns', () {
      c.moveFreePoint('m', const Vec2(40, 0));
      for (var i = 0; i < 2; i++) {
        tool.onInput(tap([ring]));
        apply(tool.onInput(tap([ball])));
      }
      tool.onInput(tap([ring]));
      expect(tool.onInput(tap([ball])), ignoredFor(ScopeRefusal.alreadyThere));
      expect(meets().any((p) => p.isDefined), isFalse);
      c.moveFreePoint('m', const Vec2(6, 0));
      expect({for (final p in meets()) p.spacePosition!.y.round()}, {4, -4});
    });

    test('Section shows the hidden cut, in one step, and only once', () {
      tool.onInput(tap([ring]));
      apply(tool.onInput(tap([ball])));
      final cut = c.objects.whereType<SphereSectionCircle>().single;
      final section = SectionTool(newId: newId)..onInput(tap([ball]));
      final result = section.onInput(tap([])) as ToolCommitted;
      result.command.apply(c);
      expect(cut.attributes.visible, isTrue);
      expect(c.objects.whereType<SphereSectionCircle>(), hasLength(1));
      result.command.undo(c);
      expect(cut.attributes.visible, isFalse);
      result.command.apply(c);
      section.onInput(tap([ball]));
      expect(section.onInput(tap([])), ignoredFor(ScopeRefusal.alreadyThere));
    });
  });

  group('a circle and a plane', () {
    late ThreePointPlane wall;

    // Steep, over the line x = 3 of the base plane.
    setUp(
      () => wall = added(
        ThreePointPlane(
          id: 'w',
          point1: point('w1', 3, -8),
          point2: point('w2', 3, 8),
          point3: point('w3', 4, 0, 6),
        ),
      ),
    );

    test('the meet nearer the tap, then the other, then nothing', () {
      tool.onInput(tap([wall]));
      expect(apply(tool.onInput(tap([ring], through: const Vec3(2, 5, 0)))), 2);
      expectAt(meets().single, 3, 4);
      expect(c.objects.whereType<PlaneTraceLine>().single.onto, isNull);
      tool.onInput(tap([ring]));
      expect(apply(tool.onInput(tap([wall], through: const Vec3(2, 5, 0)))), 1);
      expectAt(meets().last, 3, -4);
      tool.onInput(tap([ring]));
      expect(tool.onInput(tap([wall])), ignoredFor(ScopeRefusal.alreadyThere));
      // They are the plane's by construction.
      expect(meets().every((p) => liesIn(p, wall)), isTrue);
    });

    test('a circle of a plane meets another plane, each on the trace in its '
        'own', () {
      final mine = added(
        FixedRadiusCircle(
          id: 'mine',
          center: added(
            FreePoint(id: 'mk', position: const Vec2(8, 1), plane: wall),
          ),
          radius: 3,
        ),
      );
      final level = added(
        ThreePointPlane(
          id: 'l',
          point1: point('l1', 0, 0, 1),
          point2: point('l2', 1, 0, 1),
          point3: point('l3', 0, 1, 1),
        ),
      );
      for (var i = 0; i < 2; i++) {
        tool.onInput(tap([mine]));
        apply(tool.onInput(tap([level])));
      }
      expect(meets(), hasLength(2));
      for (final p in meets()) {
        expect(p.sheet, Sheet.of(wall));
        expect(p.spacePosition!.z, closeTo(1, 1e-9));
        expect(
          p.spacePosition!.distanceTo(
            (c.byId('mk')! as GeoPoint).spacePosition!,
          ),
          closeTo(3, 1e-9),
        );
      }
    });

    test('a point the circle and the plane are both drawn through is not '
        'doubled', () {
      final a = c.byId('a')! as FreePoint;
      final through = added(
        ThreePointPlane(
          id: 't',
          point1: a,
          point2: point('t2', 0, 5.5),
          point3: point('t3', 1, 1, 7),
        ),
      );
      tool.onInput(tap([ring]));
      apply(tool.onInput(tap([through], through: const Vec3(5, 0, 0))));
      final other = meets().single;
      expect(other.position!.distanceTo(a.position!), greaterThan(1));
      expect(other.position!.norm, closeTo(5, 1e-9));
      tool.onInput(tap([ring]));
      expect(
        tool.onInput(tap([through])),
        ignoredFor(ScopeRefusal.alreadyThere),
      );
    });

    test('its own plane, and a plane beside it that is parallel', () {
      final mine = added(
        FixedRadiusCircle(
          id: 'mine',
          center: added(
            FreePoint(id: 'mk', position: const Vec2(8, 1), plane: wall),
          ),
          radius: 3,
        ),
      );
      tool.onInput(tap([mine]));
      expect(tool.onInput(tap([wall])), ignoredFor(ScopeRefusal.cannotCombine));
      tool.reset();
      final lid = added(
        ThreePointPlane(
          id: 'l',
          point1: point('l1', 0, 0, 1),
          point2: point('l2', 1, 0, 1),
          point3: point('l3', 0, 1, 1),
        ),
      );
      // Nothing to show, and there when the plane is tilted.
      tool.onInput(tap([ring]));
      apply(tool.onInput(tap([lid])));
      expect(meets().single.isDefined, isFalse);
      c.setPointHeight('l3', -1);
      expect(meets().single.isDefined, isTrue);
    });
  });
}

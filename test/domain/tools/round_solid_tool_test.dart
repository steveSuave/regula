// Intent 004, milestone 5, stage C: the Cone and Cylinder tools, and
// what the Section tool and a plane target make of their solids.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/delete_objects_command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/circle_center.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/line_solid_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/distance_tool.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/plane_target.dart';
import 'package:regula/domain/tools/round_solid_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(
    String id,
    double x,
    double y, [
    double height = 0,
    GeoPlane? plane,
  ]) => added(
    FreePoint(id: id, position: Vec2(x, y), height: height, plane: plane),
  );

  ToolInput tap(
    List<GeoObject> hits, {
    Vec2 at = Vec2.zero,
    GeoPlane? plane,
    double viewerSide = 1,
    int? face,
    double? spaceParameter,
  }) => ToolInput(
    at,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    snapThreshold: 1,
    plane: plane,
    viewerSide: viewerSide,
    faceUnder: (_) => face,
    spaceParameterOn: spaceParameter == null ? null : (_) => spaceParameter,
  );

  /// Applies a committed result and says how many objects it added.
  int apply(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    final before = c.length;
    (result as ToolCommitted).command.apply(c);
    return c.length - before;
  }

  /// A circle of radius 30 about (10, 20) on the base plane.
  CircleCenterPoint base() => added(
    CircleCenterPoint(
      id: 'base',
      center: point('o', 10, 20),
      onCircle: point('r', 40, 20),
    ),
  );

  setUp(() {
    ids = 0;
    c = Construction();
  });

  group('ConeTool', () {
    late ConeTool tool;

    setUp(() => tool = ConeTool(newId: newId));

    test('is a tool of space', () {
      expect(tool.scope, ToolScope.space);
    });

    test('a circle, then a tap on nothing: a right cone, its apex raised '
        'over the centre by the radius, handed to the selection', () {
      final circle = base();
      expect(tool.onInput(tap([circle])), isA<ToolAccepted>());
      expect(tool.hasPartialInput, isTrue);
      expect(tool.previewObjectIds, ['base']);
      final result = tool.onInput(tap(const [], at: const Vec2(300, 300)));
      expect((result as ToolCommitted).command, isA<MacroCommand>());
      expect(apply(result), 2);
      final cone = c.objects.whereType<Cone>().single;
      final apex = c.objects.whereType<RaisedPoint>().single;
      expect(identical(cone.apex, apex), isTrue);
      expect(identical(apex.foot, circle.center), isTrue);
      expect(apex.height, 30);
      expect(cone.shape!.apex, const Vec3(10, 20, 30));
      expect(tool.takeSelection(), apex.id);
      expect(tool.takeSelection(), isNull);
      expect(tool.hasPartialInput, isFalse);
      // One undo takes all of it away.
      result.command.undo(c);
      expect(c.objects.whereType<Cone>(), isEmpty);
      expect(c.objects.whereType<RaisedPoint>(), isEmpty);
      expect(c.contains('base'), isTrue);
    });

    test('seen from below, it rises downwards: towards the viewer', () {
      final circle = base();
      tool.onInput(tap([circle]));
      apply(tool.onInput(tap(const [], viewerSide: -1)));
      expect(c.objects.whereType<Cone>().single.shape!.apex.z, -30);
    });

    test('a circle, then an existing point: an oblique cone to it, with '
        'nothing to hand over', () {
      final circle = base();
      final a = point('a', 200, 0, 70);
      tool.onInput(tap([circle]));
      expect(apply(tool.onInput(tap([a]))), 1);
      final cone = c.objects.whereType<Cone>().single;
      expect(identical(cone.apex, a), isTrue);
      expect(tool.takeSelection(), isNull);
    });

    test('a centre and a rim point make the circle: three taps, one '
        'command, and the new points come with it', () {
      final o = point('o', 0, 0);
      expect(tool.onInput(tap([o])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, ['o']);
      expect(
        tool.onInput(tap(const [], at: const Vec2(0, 50))),
        isA<ToolAccepted>(),
      );
      expect(tool.previewPositions, [const Vec2(0, 50)]);
      final result = tool.onInput(tap(const [], at: const Vec2(90, 90)));
      // The rim point, the circle, the apex and the cone.
      expect(apply(result), 4);
      final circle = c.objects.whereType<CircleCenterPoint>().single;
      expect(identical(circle.center, o), isTrue);
      expect(circle.circle!.radius, 50);
      final cone = c.objects.whereType<Cone>().single;
      expect(identical(cone.base, circle), isTrue);
      expect(cone.shape!.apex, const Vec3(0, 0, 50));
      (result as ToolCommitted).command.undo(c);
      expect(c.length, 1);
    });

    test('in an active plane: the circle is drawn there and the cone '
        'rises along that plane\'s normal', () {
      final plane = added(
        ThreePointPlane(
          id: 'pl',
          point1: point('p1', 0, 0, 10),
          point2: point('p2', 100, 0, 10),
          point3: point('p3', 0, 100, 60),
        ),
      );
      tool
        ..onInput(tap(const [], at: const Vec2(20, 20), plane: plane))
        ..onInput(tap(const [], at: const Vec2(50, 20), plane: plane));
      apply(tool.onInput(tap(const [], at: const Vec2(99, 99), plane: plane)));
      final cone = c.objects.whereType<Cone>().single;
      expect(cone.base.sheet, Sheet.of(plane));
      final shape = cone.shape!;
      expect(shape.radius, closeTo(30, 1e-9));
      expect(shape.height, closeTo(30, 1e-9));
      expect(shape.rise.cross(shape.normal).norm, lessThan(1e-9));
      expect(c.objects.whereType<RaisedPoint>().single.plane, same(plane));
    });

    test('a point that is not in the active plane cannot be the centre '
        'or the rim, and the reason is said', () {
      final lifted = point('up', 0, 0, 40);
      final refused = tool.onInput(tap([lifted]));
      expect(
        refused,
        isA<ToolRefused>().having(
          (r) => r.reason,
          'reason',
          ScopeRefusal.notInPlane,
        ),
      );
      expect(tool.hasPartialInput, isFalse);
      final o = point('o', 0, 0);
      tool.onInput(tap([o]));
      expect(tool.onInput(tap([lifted])), isA<ToolRefused>());
      // The centre is still held.
      expect(tool.previewObjectIds, ['o']);
    });

    test('the rim on the centre is no circle, and is passed over', () {
      final o = point('o', 0, 0);
      tool.onInput(tap([o]));
      expect(tool.onInput(tap([o])), isA<ToolIgnored>());
      expect(tool.onInput(tap(const [])), isA<ToolIgnored>());
    });

    test('an arc is refused as a base, with its own reason', () {
      final arc = added(
        Arc(
          id: 'arc',
          start: point('p', 30, 0),
          via: point('v', 21, 21),
          end: point('q', 0, 30),
        ),
      );
      expect(
        tool.onInput(tap([arc])),
        isA<ToolRefused>().having(
          (r) => r.reason,
          'reason',
          ScopeRefusal.notAWholeCircle,
        ),
      );
      expect(tool.hasPartialInput, isFalse);
    });

    test('a circle with no centre point gets one, hidden, for the apex '
        'to stand on; a second cone on it uses the same one', () {
      final circle = added(
        ThreePointCircle(
          id: 'circ',
          point1: point('p', 30, 0),
          point2: point('q', 0, 30),
          point3: point('s', -30, 0),
        ),
      );
      tool.onInput(tap([circle]));
      // The centre, the apex and the cone.
      expect(apply(tool.onInput(tap(const []))), 3);
      final centre = c.objects.whereType<CircleCenter>().single;
      expect(centre.attributes.visible, isFalse);
      final apex = c.objects.whereType<RaisedPoint>().single;
      expect(identical(apex.foot, centre), isTrue);
      expect(apex.spacePosition!.z, closeTo(30, 1e-9));
      final cylinders = CylinderTool(newId: newId)..onInput(tap([circle]));
      apply(cylinders.onInput(tap(const [])));
      expect(c.objects.whereType<CircleCenter>(), hasLength(1));
    });

    test('the same cone twice is one cone', () {
      final circle = base();
      final a = point('a', 0, 0, 70);
      tool.onInput(tap([circle]));
      apply(tool.onInput(tap([a])));
      tool.onInput(tap([circle]));
      expect(tool.onInput(tap([a])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isFalse);
      expect(c.objects.whereType<Cone>(), hasLength(1));
    });

    test('the centre or the rim point again is not an apex', () {
      final o = point('o', 0, 0);
      final r = point('r', 30, 0);
      tool
        ..onInput(tap([o]))
        ..onInput(tap([r]));
      expect(tool.onInput(tap([o])), isA<ToolIgnored>());
      expect(tool.onInput(tap([r])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
    });

    test('reset forgets what was held', () {
      tool
        ..onInput(tap([base()]))
        ..reset();
      expect(tool.hasPartialInput, isFalse);
      expect(tool.previewObjectIds, isEmpty);
    });
  });

  group('CylinderTool', () {
    late CylinderTool tool;

    setUp(() => tool = CylinderTool(newId: newId));

    test('a circle, then a tap on nothing: a right cylinder, with its far '
        'end as a plane and the circle drawn there', () {
      final circle = base();
      tool.onInput(tap([circle]));
      final result = tool.onInput(tap(const []));
      // The far centre, the cylinder, the far plane and the far circle.
      expect(apply(result), 4);
      final cylinder = c.objects.whereType<Cylinder>().single;
      final end = c.objects.whereType<FacePlane>().single;
      final far = c.objects.whereType<SolidEndCircle>().single;
      expect(identical(end.solid, cylinder), isTrue);
      expect(end.face, Cylinder.farEnd);
      expect(identical(far.plane, end), isTrue);
      expect(cylinder.volume, closeTo(math.pi * 900 * 30, 1e-9));
      expect(tool.takeSelection(), cylinder.top.id);
      (result as ToolCommitted).command.undo(c);
      expect(c.objects.whereType<Cylinder>(), isEmpty);
      expect(c.objects.whereType<FacePlane>(), isEmpty);
      expect(c.objects.whereType<SolidEndCircle>(), isEmpty);
    });

    test('to an existing point: oblique, and the same one twice is one', () {
      final circle = base();
      final t = point('t', 100, 100, 60);
      tool.onInput(tap([circle]));
      expect(apply(tool.onInput(tap([t]))), 3);
      expect(
        c.objects.whereType<Cylinder>().single.shape!.far,
        t.spacePosition,
      );
      tool.onInput(tap([circle]));
      expect(tool.onInput(tap([t])), isA<ToolIgnored>());
    });
  });

  group('what other tools make of them', () {
    /// A cone on the base plane, and a plane that cuts it aslant.
    (Cone, ThreePointPlane) coneAndPlane() => (
      added(Cone(id: 'cone', base: base(), apex: point('a', 0, 0, 50))),
      added(
        ThreePointPlane(
          id: 'pl',
          point1: point('p1', 0, 0, 10),
          point2: point('p2', 100, 0, 10),
          point3: point('p3', 0, 100, 60),
        ),
      ),
    );

    test('Section and Intersection cut a cone in one filled region, in '
        'either order, and the same cut once', () {
      for (final tool in <Tool>[
        SectionTool(newId: newId),
        IntersectionTool(newId: newId),
      ]) {
        for (final planeFirst in const [true, false]) {
          c = Construction();
          final (cone, plane) = coneAndPlane();
          final taps = planeFirst ? [plane, cone] : [cone, plane];
          expect(tool.onInput(tap([taps[0]])), isA<ToolAccepted>());
          final result = tool.onInput(tap([taps[1]]));
          expect(apply(result), 1);
          final section = c.objects.whereType<RoundSection>().single;
          expect(section.plane, same(plane));
          expect(section.solid, same(cone));
          expect(section.isDefined, isTrue);
          expect(section.attributes.fillAlpha, SectionTool.defaultFillAlpha);
          expect(tool.hasPartialInput, isFalse);

          tool.onInput(tap([taps[1]]));
          expect(tool.onInput(tap([taps[0]])), isA<ToolIgnored>());
          tool.reset();
          (result as ToolCommitted).command.undo(c);
          expect(c.objects.whereType<RoundSection>(), isEmpty);
        }
      }
    });

    test('a plane seen through the solid that is held is the one taken', () {
      final (cone, plane) = coneAndPlane();
      final tool = SectionTool(newId: newId)..onInput(tap([cone]));
      expect(apply(tool.onInput(tap([cone, plane]))), 1);
    });

    test('the base plane, by a tap on bare ground: not of a solid that '
        'stands on it, whose circle is there', () {
      final (cone, plane) = coneAndPlane();
      final tool = SectionTool(newId: newId)..onInput(tap([cone]));
      expect(tool.onInput(tap(const [])), isA<ToolIgnored>());
      expect(c.objects.whereType<RoundSection>(), isEmpty);

      // One that stands in the slanted plane and goes down through the
      // ground.
      final inPlane = added(
        CircleCenterPoint(
          id: 'pc',
          center: point('po', 20, 20, 0, plane),
          onCircle: point('pr', 50, 20, 0, plane),
        ),
      );
      final down = added(
        Cone(id: 'down', base: inPlane, apex: point('da', 20, 20, -80)),
      );
      tool
        ..reset()
        ..onInput(tap([down]));
      // Not while another plane is the active one.
      expect(tool.onInput(tap(const [], plane: plane)), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
      expect(apply(tool.onInput(tap(const []))), 1);
      final section = c.objects.whereType<RoundSection>().single;
      expect(section.plane, isNull);
      expect(section.isDefined, isTrue);
      tool.onInput(tap([down]));
      expect(tool.onInput(tap(const [])), isA<ToolIgnored>());
      // And its own base's plane cuts it in the circle it stands on.
      tool.onInput(tap([down]));
      expect(tool.onInput(tap([plane])), isA<ToolIgnored>());
    });

    test('a cylinder\'s far end: not while its circle is drawn there', () {
      final circle = base();
      final maker = CylinderTool(newId: newId)..onInput(tap([circle]));
      apply(maker.onInput(tap(const [])));
      final cylinder = c.objects.whereType<Cylinder>().single;
      final end = c.objects.whereType<FacePlane>().single;
      final tool = SectionTool(newId: newId)..onInput(tap([cylinder]));
      expect(tool.onInput(tap([end])), isA<ToolIgnored>());
      DeleteObjectsCommand([c.objects.whereType<SolidEndCircle>().single.id])
          .apply(c);
      tool.onInput(tap([cylinder]));
      expect(apply(tool.onInput(tap([end]))), 1);
      expect(
        c.objects.whereType<RoundSection>().single.cut!.area,
        closeTo(math.pi * 900, 1e-9),
      );
    });

    group('Intersection, a line and a solid', () {
      late IntersectionTool tool;
      late LineThroughTwoPoints line;

      setUp(() => tool = IntersectionTool(newId: newId));

      /// A line along x at height 40, through the middle of the cone (of
      /// radius 10 there) or the cylinder.
      GeoRoundSolid solidAndLine({required bool isCone}) {
        final circle = base();
        final top = point('t', 10, 20, 60);
        line = added(
          LineThroughTwoPoints(
            id: 'l',
            point1: point('a', -90, 20, 40),
            point2: point('b', 110, 20, 40),
          ),
        );
        return isCone
            ? added(Cone(id: 's', base: circle, apex: top))
            : added(Cylinder(id: 's', base: circle, top: top));
      }

      double at(double x) => line.spaceParameterOf(Vec3(x, 20, 40))!;
      List<double> made() => [
        for (final m in c.objects.whereType<LineSolidIntersectionPoint>())
          m.spacePosition!.x,
      ];

      for (final (isCone, reach) in [(true, 10.0), (false, 30.0)]) {
        final name = isCone ? 'cone' : 'cylinder';

        test('a line then the $name: the meet nearer the tap, then the '
            'other, then nothing', () {
          final solid = solidAndLine(isCone: isCone);
          for (var i = 0; i < 2; i++) {
            expect(tool.onInput(tap([line])), isA<ToolAccepted>());
            final result = tool.onInput(tap([solid], spaceParameter: at(17)));
            expect(apply(result), 1);
            expect(tool.hasPartialInput, isFalse);
          }
          expect(made()[0], closeTo(10 + reach, 1e-9));
          expect(made()[1], closeTo(10 - reach, 1e-9));
          tool.onInput(tap([line]));
          expect(
            tool.onInput(tap([solid], spaceParameter: at(17))),
            isA<ToolIgnored>(),
          );
          expect(tool.hasPartialInput, isTrue, reason: 'the line is held');
        });

        test('the $name then a line, near the other end', () {
          final solid = solidAndLine(isCone: isCone);
          tool.onInput(tap([solid]));
          apply(tool.onInput(tap([line], spaceParameter: at(-50))));
          expect(made().single, closeTo(10 - reach, 1e-9));
        });
      }

      test('with no reading on the line, the point of the active plane '
          'under the tap chooses', () {
        final solid = solidAndLine(isCone: true);
        tool.onInput(tap([line]));
        apply(tool.onInput(tap([solid], at: const Vec2(70, 5))));
        expect(made().single, closeTo(20, 1e-9));
      });

      test('a line that misses still gets its meet, undefined until it '
          'returns', () {
        final solid = solidAndLine(isCone: true);
        c
          ..setFreePointHeight('a', 90)
          ..setFreePointHeight('b', 90);
        tool.onInput(tap([line]));
        apply(tool.onInput(tap([solid], spaceParameter: 0)));
        final meet = c.objects.whereType<LineSolidIntersectionPoint>().single;
        expect(meet.isDefined, isFalse);
        c
          ..setFreePointHeight('a', 40)
          ..setFreePointHeight('b', 40);
        expect(meet.isDefined, isTrue);
      });

      test('a circle and a cone, and two solids, are nothing', () {
        final solid = solidAndLine(isCone: true);
        tool.onInput(tap([solid]));
        expect(tool.onInput(tap([c.byId('base')!])), isA<ToolIgnored>());
        final other = added(
          Cylinder(
            id: 'other',
            base: c.byId('base')! as CircleCenterPoint,
            top: c.byId('t')! as FreePoint,
          ),
        );
        expect(tool.onInput(tap([other])), isA<ToolIgnored>());
        expect(tool.hasPartialInput, isTrue);
      });
    });

    test('what is made from a section: its area, its perimeter, a point '
        'on it, no solid on it', () {
      final (cone, plane) = coneAndPlane();
      final section = added(RoundSection(id: 's', plane: plane, solid: cone));
      final arc = section.cut!.arcs.first;
      final on = arc.pieces.first.shoulder;
      ToolInput at(Vec2 place) => tap([section], at: place, plane: plane);

      expect(apply(AreaTool(newId: newId).onInput(at(on))), 1);
      expect(
        c.objects.whereType<AreaMeasurement>().single.value,
        closeTo(section.cut!.area, 1e-9),
      );

      // Distance, first tap on the curved edge: the perimeter (intent
      // 020; until then the tap was a point). After a point, a point.
      final distance = DistanceTool(newId: newId);
      expect(apply(distance.onInput(at(on))), 1);
      final around = c.objects.whereType<LengthMeasurement>().single;
      expect(around.subject, same(section));
      expect(around.value, closeTo(section.cut!.perimeter, 1e-12));
      expect(
        distance.onInput(tap([point('q', 200, 200)])),
        isA<ToolAccepted>(),
      );
      final result = distance.onInput(at(on));
      expect(result, isA<ToolCommitted>());
      apply(result);
      expect(c.objects.whereType<LengthMeasurement>(), hasLength(1));
      expect(c.objects.whereType<DistanceMeasurement>(), hasLength(1));
      expect(c.objects.whereType<PointOnObject>().single.curve, same(section));

      expect(
        ConeTool(newId: newId).onInput(at(on)),
        isA<ToolRefused>().having(
          (r) => r.reason,
          'reason',
          ScopeRefusal.notAWholeCircle,
        ),
      );
    });

    test('a plane target: a cone\'s base in a plane is that plane; in '
        'the base plane it is ground; a cylinder\'s far end is its own '
        'plane, the one the tool made', () {
      final plane = added(
        ThreePointPlane(
          id: 'pl',
          point1: point('p1', 0, 0, 10),
          point2: point('p2', 100, 0, 10),
          point3: point('p3', 0, 100, 60),
        ),
      );
      final inPlane = added(
        CircleCenterPoint(
          id: 'pc',
          center: point('po', 20, 20, 0, plane),
          onCircle: point('pr', 50, 20, 0, plane),
        ),
      );
      final tilted = added(
        Cone(id: 'tilted', base: inPlane, apex: point('ta', 0, 0, 200)),
      );
      expect(planeTargetOf(tap([tilted], face: 0), newId), (
        plane: plane,
        isNew: false,
      ));
      // The active plane is not a target of itself.
      expect(
        planeTargetOf(tap([tilted], face: 0, plane: plane), newId),
        isNull,
      );

      final circle = base();
      final cone = added(
        Cone(id: 'cone', base: circle, apex: point('a', 10, 20, 50)),
      );
      expect(planeTargetOf(tap([cone], face: 0), newId), isNull);
      // Over its curved side there is no face.
      expect(planeTargetOf(tap([cone]), newId), isNull);

      final tool = CylinderTool(newId: newId)..onInput(tap([circle]));
      apply(tool.onInput(tap(const [])));
      final cylinder = c.objects.whereType<Cylinder>().single;
      final end = c.objects.whereType<FacePlane>().single;
      expect(planeTargetOf(tap([cylinder], face: Cylinder.farEnd), newId), (
        plane: end,
        isNew: false,
      ));
      expect(planeTargetOf(tap([cylinder], face: 0), newId), isNull);
    });
  });
}

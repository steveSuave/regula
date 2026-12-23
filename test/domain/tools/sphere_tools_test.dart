// Intent 004, milestone 5: the Sphere tool, and the Intersection,
// Section and Volume tools on a sphere.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/sphere_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/volume_tool.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  ToolInput tap(
    List<GeoObject> hits, {
    Vec2 at = Vec2.zero,
    GeoPlane? plane,
    double? spaceParameter,
    bool placed = true,
  }) => ToolInput(
    at,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    snapThreshold: 1,
    plane: plane,
    spaceParameterOn: (_) => spaceParameter,
    placed: placed,
  );

  /// Applies a committed result and says how many objects it added.
  int apply(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    final before = c.length;
    (result as ToolCommitted).command.apply(c);
    return c.length - before;
  }

  setUp(() {
    ids = 0;
    c = Construction();
  });

  group('SphereTool', () {
    late SphereTool tool;

    setUp(() => tool = SphereTool(newId: newId));

    test('is a tool of space', () {
      expect(tool.scope, ToolScope.space);
    });

    test('two existing points, one of them lifted: one sphere, one '
        'command, and one undo takes it away', () {
      final o = point('o', 0, 0, 40);
      final r = point('r', 30, 0);
      expect(tool.onInput(tap([o])), isA<ToolAccepted>());
      final result = tool.onInput(tap([r]));
      final command = (result as ToolCommitted).command;
      expect(command, isA<AddObjectCommand>());
      command.apply(c);
      final sphere = c.objects.whereType<Sphere>().single;
      expect(identical(sphere.centre, o), isTrue);
      expect(identical(sphere.through, r), isTrue);
      expect(sphere.sphere3!.radius, 50);
      expect(tool.hasPartialInput, isFalse);
      command.undo(c);
      expect(c.objects.whereType<Sphere>(), isEmpty);
      expect(c.length, 2);
    });

    test('taps on empty canvas make its two points in the active plane', () {
      expect(
        tool.onInput(tap([], at: const Vec2(10, 20))),
        isA<ToolAccepted>(),
      );
      expect(apply(tool.onInput(tap([], at: const Vec2(13, 24)))), 3);
      final sphere = c.objects.whereType<Sphere>().single;
      expect(sphere.sphere3!.centre.x, 10);
      expect(sphere.sphere3!.radius, 5);
      expect(c.objects.whereType<FreePoint>(), hasLength(2));
    });

    test('the same sphere twice is refused', () {
      final o = point('o', 0, 0);
      final r = point('r', 30, 0);
      tool.onInput(tap([o]));
      apply(tool.onInput(tap([r])));
      tool.onInput(tap([o]));
      expect(tool.onInput(tap([r])), isA<ToolIgnored>());
      expect(c.objects.whereType<Sphere>(), hasLength(1));
      // The other way round is another sphere.
      tool
        ..reset()
        ..onInput(tap([r]));
      apply(tool.onInput(tap([o])));
      expect(c.objects.whereType<Sphere>(), hasLength(2));
    });

    test('a tap with no place in the plane takes points and places none', () {
      final o = point('o', 0, 0, 40);
      final r = point('r', 30, 0);
      expect(tool.onInput(tap([], placed: false)), isNot(isA<ToolAccepted>()));
      expect(tool.hasPartialInput, isFalse);
      expect(tool.onInput(tap([o], placed: false)), isA<ToolAccepted>());
      expect(apply(tool.onInput(tap([r], placed: false))), 1);
    });
  });

  group('on a sphere', () {
    late Sphere sphere;
    late LineThroughTwoPoints line;
    late ThreePointPlane plane;

    setUp(() {
      // Radius 50 about (0, 0, 40); a line through it along x at that
      // height; the level plane at height 80.
      sphere = added(
        Sphere(
          id: 's',
          centre: point('o', 0, 0, 40),
          through: point('r', 30, 0, 80),
        ),
      );
      line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 0, 40),
          point2: point('b', 100, 0, 40),
        ),
      );
      plane = added(
        ThreePointPlane(
          id: 'p',
          point1: point('e', 0, 0, 80),
          point2: point('f', 100, 0, 80),
          point3: point('g', 0, 100, 80),
        ),
      );
    });

    group('IntersectionTool', () {
      late IntersectionTool tool;

      setUp(() => tool = IntersectionTool(newId: newId));

      /// The parameter on [line] of its point at [x].
      double at(double x) => line.spaceParameterOf(Vec3(x, 0, 40))!;

      test('a line then the sphere: the meet nearer the tap, in one '
          'command', () {
        expect(tool.onInput(tap([line])), isA<ToolAccepted>());
        final result = tool.onInput(tap([sphere], spaceParameter: at(45)));
        expect((result as ToolCommitted).command, isA<AddObjectCommand>());
        result.command.apply(c);
        final meet = c.objects.whereType<LineSphereIntersectionPoint>().single;
        expect(meet.spacePosition!.x, closeTo(50, 1e-9));
        expect(tool.hasPartialInput, isFalse);
      });

      test('the sphere then a line, near the other end', () {
        tool.onInput(tap([sphere]));
        apply(tool.onInput(tap([line], spaceParameter: at(-60))));
        final meet = c.objects.whereType<LineSphereIntersectionPoint>().single;
        expect(meet.spacePosition!.x, closeTo(-50, 1e-9));
      });

      test('a second use builds the other, and a third nothing', () {
        for (var i = 0; i < 2; i++) {
          tool.onInput(tap([line]));
          expect(apply(tool.onInput(tap([sphere], spaceParameter: at(45)))), 1);
        }
        final meets = c.objects
            .whereType<LineSphereIntersectionPoint>()
            .toList();
        expect(meets.map((m) => m.branch).toSet(), {0, 1});
        expect(meets[0].spacePosition!.x, closeTo(50, 1e-9));
        expect(meets[1].spacePosition!.x, closeTo(-50, 1e-9));
        tool.onInput(tap([line]));
        expect(
          tool.onInput(tap([sphere], spaceParameter: at(45))),
          isA<ToolIgnored>(),
        );
        expect(tool.hasPartialInput, isTrue, reason: 'the line is still held');
      });

      test('with no reading on the line, the point of the active plane '
          'under the tap chooses', () {
        tool.onInput(tap([line]));
        apply(tool.onInput(tap([sphere], at: const Vec2(70, 5))));
        final meet = c.objects.whereType<LineSphereIntersectionPoint>().single;
        expect(meet.spacePosition!.x, closeTo(50, 1e-9));
      });

      test('a tap with no place takes the first meet that is missing', () {
        tool.onInput(tap([line], placed: false));
        apply(tool.onInput(tap([sphere], placed: false)));
        expect(
          c.objects.whereType<LineSphereIntersectionPoint>().single.branch,
          0,
        );
      });

      test('a line that misses still gets its meet, undefined until it '
          'returns', () {
        c.moveFreePoint('a', const Vec2(-100, 90));
        c.moveFreePoint('b', const Vec2(100, 90));
        tool.onInput(tap([line]));
        apply(tool.onInput(tap([sphere], spaceParameter: 0)));
        final meet = c.objects.whereType<LineSphereIntersectionPoint>().single;
        expect(meet.isDefined, isFalse);
        c.moveFreePoint('a', const Vec2(-100, 0));
        c.moveFreePoint('b', const Vec2(100, 0));
        expect(meet.isDefined, isTrue);
      });

      test('a plane and the sphere, in either order: one circle, once', () {
        tool.onInput(tap([plane]));
        expect(apply(tool.onInput(tap([sphere]))), 1);
        final cut = c.objects.whereType<SphereSectionCircle>().single;
        expect(identical(cut.plane, plane), isTrue);
        expect(cut.circle!.radius, closeTo(30, 1e-9));
        tool.onInput(tap([sphere]));
        expect(tool.onInput(tap([plane])), isA<ToolIgnored>());
        expect(c.objects.whereType<SphereSectionCircle>(), hasLength(1));
      });

      test('the sphere twice, and the sphere with a circle, are nothing', () {
        tool.onInput(tap([sphere]));
        expect(tool.onInput(tap([sphere])), isA<ToolIgnored>());
        tool
          ..reset()
          ..onInput(tap([plane]));
        apply(tool.onInput(tap([sphere])));
        final cut = c.objects.whereType<SphereSectionCircle>().single;
        tool.onInput(tap([sphere]));
        expect(tool.onInput(tap([cut])), isA<ToolIgnored>());
      });

      test('a solid of flat faces is still nothing to it', () {
        final pyramid = added(
          Pyramid(
            id: 'py',
            base: [point('u', 0, 0), point('v', 2, 0), point('w', 0, 2)],
            apex: point('x', 0, 0, 2),
          ),
        );
        expect(tool.onInput(tap([pyramid])), isA<ToolIgnored>());
        expect(tool.hasPartialInput, isFalse);
      });
    });

    group('SectionTool', () {
      late SectionTool tool;

      setUp(() => tool = SectionTool(newId: newId));

      test('a plane and the sphere, in either order, is the circle the '
          'Intersection tool builds', () {
        tool.onInput(tap([sphere]));
        expect(apply(tool.onInput(tap([plane]))), 1);
        final cut = c.objects.whereType<SphereSectionCircle>().single;
        expect(cut.sheet, Sheet.of(plane));
        // The same from the other tool, and the other way round, is
        // refused.
        tool.onInput(tap([plane]));
        expect(tool.onInput(tap([sphere])), isA<ToolIgnored>());
        final other = IntersectionTool(newId: newId)..onInput(tap([sphere]));
        expect(other.onInput(tap([plane])), isA<ToolIgnored>());
        expect(c.objects.whereType<SphereSectionCircle>(), hasLength(1));
      });

      test('with the sphere held, a tap on bare ground in the base plane '
          'cuts it by the base plane, once', () {
        tool.onInput(tap([sphere]));
        expect(apply(tool.onInput(tap([]))), 1);
        final cut = c.objects.whereType<SphereSectionCircle>().single;
        expect(cut.plane, isNull);
        expect(cut.sheet, Sheet.base);
        expect(cut.circle!.radius, closeTo(30, 1e-9));
        tool.onInput(tap([sphere]));
        expect(tool.onInput(tap([])), isA<ToolIgnored>());
      });

      test('bare ground means nothing with another plane active, or with '
          'nothing held', () {
        expect(tool.onInput(tap([])), isA<ToolIgnored>());
        tool.onInput(tap([sphere]));
        expect(tool.onInput(tap([], plane: plane)), isA<ToolIgnored>());
        expect(tool.hasPartialInput, isTrue);
      });
    });

    test('VolumeTool reads it on one tap', () {
      final tool = VolumeTool(newId: newId);
      expect(apply(tool.onInput(tap([sphere]))), 1);
      final volume = c.objects.whereType<VolumeMeasurement>().single;
      expect(identical(volume.solid, sphere), isTrue);
      expect(volume.value, closeTo(sphere.volume!, 0));
    });
  });
}

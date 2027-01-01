// Intent 019, stage A: the tools that make the new spheres, what the
// Midpoint and Intersection tools make of a sphere, the tangent plane, and
// the images of each kind.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/diameter_sphere.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/four_point_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_center.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_meet_plane.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/space/sphere_parameter.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/midpoint_tool.dart';
import 'package:regula/domain/tools/solid_sphere_tool.dart';
import 'package:regula/domain/tools/sphere_tool.dart';
import 'package:regula/domain/tools/tangent_plane_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_images.dart';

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

  ToolInput tap(List<GeoObject> hits, {Vec2 at = Vec2.zero}) => ToolInput(
    at,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    snapThreshold: 1,
  );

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
  Matcher refusedFor(ScopeRefusal reason) =>
      isA<ToolRefused>().having((r) => r.reason, 'reason', reason);

  late FreePoint p1;
  late FreePoint p2;
  late FreePoint p3;
  late FreePoint p4;

  setUp(() {
    ids = 0;
    c = Construction();
    p1 = point('a', 0, 0);
    p2 = point('b', 20, 0);
    p3 = point('c', 0, 20);
    p4 = point('d', 0, 0, 20);
  });

  FourPointSphere four() => added(
    FourPointSphere(id: 's4', point1: p1, point2: p2, point3: p3, point4: p4),
  );

  group('making a sphere', () {
    test('every one is a tool of space', () {
      for (final tool in <ScopedTool>[
        FourPointSphereTool(newId: newId),
        DiameterSphereTool(newId: newId),
        FixedRadiusSphereTool(newId: newId, radius: 2),
        TangentPlaneTool(newId: newId),
        SolidSphereTool(newId: newId, kind: SolidSphereKind.around),
        SolidSphereTool(newId: newId, kind: SolidSphereKind.inside),
      ]) {
        expect(tool.scope, ToolScope.space);
      }
    });

    test('through four points; the same four in any order are refused, and '
        'three stay collected', () {
      final tool = FourPointSphereTool(newId: newId);
      for (final p in [p1, p2, p3]) {
        expect(tool.onInput(tap([p])), isA<ToolAccepted>());
      }
      expect(tool.onInput(tap([p2])), isA<ToolIgnored>());
      expect(apply(tool.onInput(tap([p4]))), 1);
      expect(c.objects.whereType<FourPointSphere>().single.isDefined, isTrue);
      expect(tool.hasPartialInput, isFalse);
      for (final p in [p4, p2, p1]) {
        tool.onInput(tap([p]));
      }
      expect(tool.onInput(tap([p3])), ignoredFor(ScopeRefusal.alreadyThere));
      expect(tool.collectedVertices, [p4, p2, p1]);
      final e = point('e', 5, 9, 3);
      expect(apply(tool.onInput(tap([e]))), 1);
    });

    test('empty ground makes a point, in the same step', () {
      final tool = FourPointSphereTool(newId: newId);
      for (final p in [p1, p2, p4]) {
        tool.onInput(tap([p]));
      }
      expect(apply(tool.onInput(tap([], at: const Vec2(-7, 9)))), 2);
    });

    test('on a diameter, and the same ends the other way round are '
        'refused', () {
      final tool = DiameterSphereTool(newId: newId)..onInput(tap([p1]));
      expect(apply(tool.onInput(tap([p4]))), 1);
      expect(c.objects.whereType<DiameterSphere>().single.sphere3!.radius, 10);
      tool.onInput(tap([p4]));
      expect(tool.onInput(tap([p1])), ignoredFor(ScopeRefusal.alreadyThere));
    });

    test('of a given radius, one tap each; another radius about the same '
        'point is another sphere', () {
      final tool = FixedRadiusSphereTool(newId: newId, radius: 5);
      expect(apply(tool.onInput(tap([p4]))), 1);
      expect(tool.onInput(tap([p4])), ignoredFor(ScopeRefusal.alreadyThere));
      expect(tool.hasPartialInput, isFalse);
      expect(apply(tool.onInput(tap([], at: const Vec2(50, 50)))), 2);
      final wider = FixedRadiusSphereTool(newId: newId, radius: 6);
      expect(apply(wider.onInput(tap([p4]))), 1);
      expect(
        [
          for (final s in c.objects.whereType<FixedRadiusSphere>())
            s.sphere3!.radius,
        ],
        [5, 5, 6],
      );
    });
  });

  group('MidpointTool on a sphere', () {
    late MidpointTool tool;

    setUp(() => tool = MidpointTool(newId: newId));

    test('gives the centre of one through four points, once', () {
      final s = four();
      expect(apply(tool.onInput(tap([s]))), 1);
      final centre = c.objects.whereType<SphereCenter>().single;
      expect(centre.spacePosition, s.spaceCentre);
      expect(tool.onInput(tap([s])), ignoredFor(ScopeRefusal.alreadyThere));
    });

    test('of one on a diameter too, unless its midpoint is drawn', () {
      final s = added(DiameterSphere(id: 's', point1: p1, point2: p4));
      final middle = added(Midpoint(id: 'm', point1: p4, point2: p1));
      expect(tool.onInput(tap([s])), ignoredFor(ScopeRefusal.alreadyThere));
      c.removeWithDependents(middle.id);
      expect(apply(tool.onInput(tap([s]))), 1);
    });

    test('says that a sphere about a point has it already, unless that '
        'point is hidden', () {
      final about = added(Sphere(id: 's', centre: p1, through: p4));
      final stated = added(FixedRadiusSphere(id: 't', centre: p1, radius: 3));
      for (final s in [about, stated]) {
        expect(tool.onInput(tap([s])), ignoredFor(ScopeRefusal.alreadyThere));
      }
      p1.attributes = p1.attributes.copyWith(visible: false);
      expect(apply(tool.onInput(tap([about]))), 1);
    });

    test('with a point collected, a sphere is not a centre', () {
      final s = four();
      expect(tool.onInput(tap([p1])), isA<ToolAccepted>());
      tool.onInput(tap([s]));
      expect(c.objects.whereType<SphereCenter>(), isEmpty);
    });
  });

  group('IntersectionTool on two spheres', () {
    late GeoSphere one;
    late GeoSphere two;
    late IntersectionTool tool;

    setUp(() {
      one = four();
      two = added(FixedRadiusSphere(id: 't', centre: p2, radius: 15));
      tool = IntersectionTool(newId: newId);
    });

    test('a circle and its hidden plane, in one step', () {
      expect(tool.onInput(tap([one])), isA<ToolAccepted>());
      final result = tool.onInput(tap([two]));
      expect((result as ToolCommitted).command, isA<MacroCommand>());
      expect(
        ((result.command as MacroCommand).commands.last as AddObjectCommand)
            .object,
        isA<SphereMeetCircle>(),
      );
      expect(apply(result), 2);
      final plane = c.objects.whereType<SphereMeetPlane>().single;
      final circle = c.objects.whereType<SphereMeetCircle>().single;
      expect(plane.attributes.visible, isFalse);
      expect(circle.attributes.visible, isTrue);
      expect(circle.isDefined, isTrue);
      expect(tool.hasPartialInput, isFalse);
    });

    test('the pair in either order is there already, and a circle that was '
        'deleted comes back on the plane it had', () {
      tool.onInput(tap([one]));
      apply(tool.onInput(tap([two])));
      for (final (a, b) in [(one, two), (two, one)]) {
        tool
          ..reset()
          ..onInput(tap([a]));
        expect(tool.onInput(tap([b])), ignoredFor(ScopeRefusal.alreadyThere));
      }
      final plane = c.objects.whereType<SphereMeetPlane>().single;
      c.removeWithDependents(c.objects.whereType<SphereMeetCircle>().single.id);
      tool
        ..reset()
        ..onInput(tap([two]));
      expect(apply(tool.onInput(tap([one]))), 1);
      expect(
        identical(c.objects.whereType<SphereMeetCircle>().single.plane, plane),
        isTrue,
      );
    });

    test('spheres that are apart still get it, undefined for now', () {
      c.moveFreePoint('b', const Vec2(200, 0));
      final far = added(
        FixedRadiusSphere(id: 'f', centre: point('g', -90, 0), radius: 1),
      );
      tool.onInput(tap([two]));
      apply(tool.onInput(tap([far])));
      final circle = c.objects.whereType<SphereMeetCircle>().single;
      expect(circle.isDefined, isFalse);
      c.moveFreePoint('g', const Vec2(185, 0));
      expect(circle.isDefined, isTrue);
    });

    test('a sphere and a cone are still nothing', () {
      final cone = added(
        Cone(
          id: 'k',
          base: added(CircleCenterPoint(id: 'kb', center: p1, onCircle: p2)),
          apex: p4,
        ),
      );
      tool.onInput(tap([one]));
      expect(tool.onInput(tap([cone])), ignoredFor(ScopeRefusal.cannotCombine));
    });
  });

  group('TangentPlaneTool', () {
    late FourPointSphere s;
    late TangentPlaneTool tool;

    setUp(() {
      s = four();
      tool = TangentPlaneTool(newId: newId);
    });

    test('a sphere and a point of it, in either order, once', () {
      expect(tool.onInput(tap([s])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, ['s4']);
      expect(apply(tool.onInput(tap([p2]))), 1);
      expect(tool.hasPartialInput, isFalse);
      expect(tool.onInput(tap([p3])), isA<ToolAccepted>());
      expect(apply(tool.onInput(tap([s]))), 1);
      expect(
        c.objects.whereType<SphereTangentPlane>().every((p) => p.isDefined),
        isTrue,
      );
      tool.onInput(tap([p3]));
      expect(tool.onInput(tap([s])), ignoredFor(ScopeRefusal.alreadyThere));
    });

    test('a point that only happens to be there is refused with the reason, '
        'and what is held stays', () {
      final there = point('t', 20, 20);
      tool.onInput(tap([s]));
      expect(tool.onInput(tap([there])), refusedFor(ScopeRefusal.notOnSphere));
      expect(tool.previewObjectIds, ['s4']);
      tool
        ..reset()
        ..onInput(tap([there]));
      expect(tool.onInput(tap([s])), refusedFor(ScopeRefusal.notOnSphere));
      expect(tool.previewObjectIds, ['t']);
      expect(c.objects.whereType<SphereTangentPlane>(), isEmpty);
    });

    test('the bare surface, and bare ground, say what is wanted', () {
      tool.onInput(tap([s]));
      for (final hits in [
        [s],
        <GeoObject>[],
      ]) {
        expect(tool.onInput(tap(hits)), refusedFor(ScopeRefusal.notOnSphere));
      }
      expect(tool.hasPartialInput, isTrue);
    });

    test('takes the sphere under one of its circles, and nothing of a line '
        'or of nothing', () {
      final cut = added(SphereSectionCircle(id: 'cut', sphere: s));
      final line = added(LineThroughTwoPoints(id: 'l', point1: p1, point2: p2));
      expect(tool.onInput(tap([line])), isA<ToolIgnored>());
      expect(tool.onInput(tap([])), isA<ToolIgnored>());
      expect(tool.onInput(tap([cut, s])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, ['s4']);
    });
  });

  group('images', () {
    late List<GeoSphere> spheres;
    late List<SphereCenter> centres;
    late GeoPlane mirror;
    late GeoLine axis;

    setUp(() {
      spheres = [
        four(),
        added(DiameterSphere(id: 's2', point1: p1, point2: p4)),
        added(FixedRadiusSphere(id: 's1', centre: p3, radius: 7)),
        added(Sphere(id: 's0', centre: p2, through: p4)),
      ];
      centres = [
        for (final s in spheres) added(SphereCenter(id: 'o${s.id}', sphere: s)),
      ];
      final u = point('u', 40, 3, 5);
      final v = point('v', 55, 9, -4);
      mirror = added(
        ThreePointPlane(
          id: 'w',
          point1: u,
          point2: v,
          point3: point('x', 43, 30, 11),
        ),
      );
      axis = added(LineThroughTwoPoints(id: 'l', point1: u, point2: v));
    });

    TransformImages under(ObjectTransform transform) => TransformImages(
      transform: transform,
      newId: newId,
      objects: c.objects,
      mirrorPlane: mirror,
      axis: axis,
      params: [c.byId('u')! as GeoPoint, c.byId('v')! as GeoPoint],
      angle: 0.7,
      ratio: -1.5,
    );

    for (final transform in ObjectTransform.values.where((t) => t.inSpace)) {
      test('under ${transform.name}: a point glued to a sphere has its image '
          'on the image of the sphere, wherever it is dragged (intent '
          '022)', () {
        final host = spheres.last;
        final glued = added(
          PointOnSphere(
            id: 'g',
            sphere: host,
            parameter: SphereParameter(const Complex(0.5, -0.25), 1),
          ),
        );
        expect(TransformImages.hasImage(transform, glued), isTrue);
        final result = under(transform).build([host, glued]);
        result.added.forEach(c.add);
        final sphere = result.images[0] as GeoSphere;
        final image = result.images[1] as GeoPoint;
        void expectOnIt() => expect(
          image.spacePosition!.distanceTo(sphere.sphere3!.centre),
          closeTo(sphere.sphere3!.radius, 1e-10),
        );
        expectOnIt();
        final was = image.spacePosition!;
        c.setPointOnSphere('g', SphereParameter(const Complex(-0.75, 0.5), 0));
        expect(image.spacePosition, isNot(was));
        expectOnIt();
      });
    }

    for (final transform in ObjectTransform.values.where((t) => t.inSpace)) {
      test('under ${transform.name}: the same kind, its centre the image of '
          'the centre, and once', () {
        for (final s in spheres) {
          expect(TransformImages.hasImage(transform, s), isTrue);
        }
        final result = under(transform).build([...spheres, ...centres]);
        result.added.forEach(c.add);
        expect(result.leftInPlane, 0);
        final scale = transform == ObjectTransform.dilate ? 1.5 : 1.0;
        for (final (i, s) in spheres.indexed) {
          final image = result.images[i] as GeoSphere;
          expect(image.runtimeType, s.runtimeType);
          expect(
            image.sphere3!.radius,
            closeTo(s.sphere3!.radius * scale, 1e-11),
          );
          final centre = result.images[spheres.length + i] as GeoPoint;
          expect(
            image.spaceCentre!.distanceTo(centre.spacePosition!),
            lessThan(1e-11),
            reason: s.id,
          );
        }
        // Dragged, the image follows.
        c.setFreePointHeight('d', 31);
        final moved = result.images.first as GeoSphere;
        expect(
          moved.sphere3!.radius,
          closeTo(spheres.first.sphere3!.radius * scale, 1e-11),
        );
        expect(under(transform).build(spheres).added, isEmpty);
      });
    }

    test('a map of one plane has none', () {
      for (final transform in [
        ObjectTransform.reflectAboutLine,
        ObjectTransform.rotate,
      ]) {
        for (final s in spheres) {
          expect(TransformImages.hasImage(transform, s), isFalse);
        }
      }
    });

    test('two radii about one point have two images', () {
      final other = added(FixedRadiusSphere(id: 's9', centre: p3, radius: 8));
      under(ObjectTransform.translate).build([spheres[2]]).added.forEach(c.add);
      final again = under(ObjectTransform.translate).build([other]);
      expect(again.added, hasLength(1));
      expect((again.added.single as FixedRadiusSphere).radius, 8);
    });
  });
}

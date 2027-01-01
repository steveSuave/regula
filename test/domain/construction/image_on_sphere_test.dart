// Intent 033: the image of a point that is on a sphere by construction
// is on the image of that sphere by construction, when both are images
// under one map.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circumscribed_sphere.dart';
import 'package:regula/domain/construction/objects/diameter_sphere.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/four_point_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/inscribed_sphere.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_meet_plane.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_image.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/tangent_plane_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_images.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'i${ids++}';

  late FreePoint centre;
  late FreePoint tip;
  late ThreePointPlane mirror;
  late Segment axis;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  /// A centre and a vector off every plane, a mirror that leans, and an
  /// axis askew.
  setUp(() {
    ids = 0;
    c = Construction();
    centre = point('o', 150, -40, 30);
    tip = point('to', 200, 10, 90);
    final m = [
      point('m0', 120, -100),
      point('m1', 140, 100),
      point('m2', 160, -100, 150),
    ];
    mirror = added(
      ThreePointPlane(id: 'mirror', point1: m[0], point2: m[1], point3: m[2]),
    );
    axis = added(Segment(id: 'axis', point1: centre, point2: m[1]));
  });

  TransformImages dilation(double ratio, [GeoPoint? about]) => TransformImages(
    transform: ObjectTransform.dilate,
    newId: newId,
    objects: c.objects,
    params: [about ?? centre],
    ratio: ratio,
  );

  final maps = <String, TransformImages Function()>{
    'translate': () => TransformImages(
      transform: ObjectTransform.translate,
      newId: newId,
      objects: c.objects,
      params: [centre, tip],
    ),
    'reflect in a point': () => TransformImages(
      transform: ObjectTransform.reflectAboutPoint,
      newId: newId,
      objects: c.objects,
      params: [centre],
    ),
    'dilate by 2': () => dilation(2),
    'dilate by -1/2': () => dilation(-0.5),
    'reflect in a plane': () => TransformImages(
      transform: ObjectTransform.reflectInPlane,
      newId: newId,
      objects: c.objects,
      mirrorPlane: mirror,
    ),
    'rotate about a line': () => TransformImages(
      transform: ObjectTransform.rotateAboutLine,
      newId: newId,
      objects: c.objects,
      axis: axis,
      angle: 1.1,
    ),
  };

  /// The images of [sources] by [by], added to the construction as the
  /// tool adds them.
  List<GeoObject> imaged(TransformImages by, List<GeoObject> sources) {
    final result = by.build(sources);
    result.added.forEach(c.add);
    return result.images;
  }

  /// Radius 30 about (20, 10, 5): it crosses the base plane.
  Sphere ball() => added(
    Sphere(
      id: 's',
      centre: point('a', 20, 10, 5),
      through: point('b', 50, 10, 5),
    ),
  );

  PointOnSphere glued(GeoSphere sphere, [String id = 'g']) => added(
    PointOnSphere.near(
      id: id,
      sphere: sphere,
      position: sphere.spaceCentre! + const Vec3(3, -4, 12),
    ),
  );

  void expectOn(GeoPoint p, GeoSphere s, {String? reason}) {
    expect(onSphere(p, s), isTrue, reason: reason);
    expect(
      p.spacePosition!.distanceTo(s.spaceCentre!),
      closeTo(s.sphere3!.radius, 1e-9 * (1 + s.sphere3!.radius)),
      reason: reason,
    );
  }

  /// Moves the free points named, at random, [check]ing after each.
  void shaken(List<String> ids, void Function() check) {
    final random = math.Random(7);
    for (var i = 0; i < 60; i++) {
      for (final id in ids) {
        final p = c.byId(id)! as FreePoint;
        c.moveFreePoint(
          id,
          p.chartPosition +
              Vec2(random.nextDouble() * 8 - 4, random.nextDouble() * 8 - 4),
        );
        c.setFreePointHeight(id, p.height + random.nextDouble() * 6 - 3);
      }
      check();
    }
  }

  for (final MapEntry(key: name, value: map) in maps.entries) {
    group(name, () {
      test('the image of a point glued to a sphere is on the image, through '
          'a drag of the sphere and of the map', () {
        final s = ball();
        final g = glued(s);
        final [image as GeoSphere, on as GeoPoint] = imaged(map(), [s, g]);
        expect(image, isNot(same(s)));
        expect(on, isA<SpaceImage>());
        expectOn(on, image);
        shaken(['a', 'b', 'o', 'to', 'm0', 'm2'], () => expectOn(on, image));
        // Not on the source, nor the source's point on the image.
        expect(onSphere(on, s), isFalse);
        expect(onSphere(g, image), isFalse);
      });

      test('so is the image of a line\'s meet, of a point on a cut, of a '
          'crossing on one, of a point on a meet of two, and an adapter of '
          'one', () {
        final s = ball();
        final other = added(
          FixedRadiusSphere(id: 't', centre: s.through, radius: 25),
        );
        final line = added(
          LineThroughTwoPoints(
            id: 'l',
            point1: point('p', -100, 5, 3),
            point2: point('q', 100, 6, 4),
          ),
        );
        final meet = added(
          LineSphereIntersectionPoint(
            id: 'm',
            line: line,
            sphere: s,
            branch: 0,
          ),
        );
        final cut = added(SphereSectionCircle(id: 'cut', sphere: s));
        final onCut = added(PointOnObject(id: 'g', curve: cut, parameter: 1));
        final flat = added(
          LineThroughTwoPoints(
            id: 'k',
            point1: point('u', -100, 7),
            point2: point('v', 100, 9),
          ),
        );
        final crossing = added(
          IntersectionPoint(id: 'x', curve1: flat, curve2: cut, branchIndex: 0),
        );
        final shared = added(
          SphereMeetPlane(id: 'w', sphere1: s, sphere2: other),
        );
        final circle = added(SphereMeetCircle(id: 'k2', plane: shared));
        final onBoth = added(
          PointOnObject(id: 'h', curve: circle, parameter: 2),
        );
        final sources = [meet, onCut, crossing, onBoth];
        final [image as GeoSphere, second as GeoSphere, ...points] = imaged(
          map(),
          [s, other, ...sources],
        );
        for (final (i, p as GeoPoint) in points.indexed) {
          expectOn(p, image, reason: sources[i].id);
        }
        expectOn(points.last as GeoPoint, second);
        for (final p in points.take(3)) {
          expect(onSphere(p as GeoPoint, second), isFalse);
        }
        final adapter = added(
          ChartPoint(id: 'ad', source: points.first as GeoPoint, plane: mirror),
        );
        expect(onSphere(adapter, image), isTrue);
      });

      test('on a diameter, through four points, of a stated radius', () {
        final quad = [
          point('a', 0, 0),
          point('b', 20, 0),
          point('c', 0, 20),
          point('d', 0, 0, 20),
        ];
        final spheres = <GeoSphere>[
          added(DiameterSphere(id: 'ds', point1: quad[0], point2: quad[1])),
          added(
            FourPointSphere(
              id: 'fs',
              point1: quad[0],
              point2: quad[1],
              point3: quad[2],
              point4: quad[3],
            ),
          ),
          added(FixedRadiusSphere(id: 'rs', centre: quad[2], radius: 12.5)),
        ];
        for (final s in spheres) {
          final g = glued(s, 'g${s.id}');
          final [image as GeoSphere, on as GeoPoint] = imaged(map(), [s, g]);
          expectOn(on, image, reason: s.id);
          for (final other in spheres) {
            if (!identical(other, s)) {
              expect(onSphere(on, other), isFalse);
            }
          }
        }
      });

      test('around and inside a pyramid and a prism', () {
        final base = [point('a', 0, 0), point('b', 40, 0), point('c', 10, 30)];
        final solids = <GeoPolyhedron>[
          added(Pyramid(id: 'py', base: base, apex: point('d', 15, 10, 35))),
          added(Prism(id: 'pr', base: base, top: point('e', 0, 0, 25))),
        ];
        for (final solid in solids) {
          for (final s in <GeoSphere>[
            added(CircumscribedSphere(id: 'around${solid.id}', solid: solid)),
            added(InscribedSphere(id: 'inside${solid.id}', solid: solid)),
          ]) {
            if (!s.isDefined) {
              // A prism that is not right has no sphere around it, and
              // this one has none inside it.
              continue;
            }
            final g = glued(s, 'g${s.id}');
            final [image as GeoSphere, on as GeoPoint] = imaged(map(), [s, g]);
            expectOn(on, image, reason: s.id);
          }
        }
      });
    });
  }

  group('the answer is no', () {
    test('when the point and the sphere are images by different maps: '
        'another centre, another ratio, another kind', () {
      final s = ball();
      final g = glued(s);
      final elsewhere = point('o2', -30, 60, 10);
      final [image as GeoSphere] = imaged(dilation(2), [s]);
      for (final other in [
        dilation(2, elsewhere),
        dilation(3),
        maps['reflect in a point']!(),
        maps['translate']!(),
      ]) {
        final [on as GeoPoint] = imaged(other, [g]);
        expect(onSphere(on, image), isFalse);
      }
      final [on as GeoPoint] = imaged(dilation(2), [g]);
      expect(onSphere(on, image), isTrue);
    });

    test('when the sphere is the image of another sphere', () {
      final s = ball();
      final g = glued(s);
      final t = added(
        Sphere(id: 't', centre: point('ta', -40, 0, 8), through: s.through),
      );
      final [on as GeoPoint, image as GeoSphere] = imaged(
        maps['reflect in a plane']!(),
        [g, t],
      );
      expect(onSphere(on, image), isFalse);
    });

    test('when a stated radius was not scaled with the map', () {
      final s = added(
        FixedRadiusSphere(id: 's', centre: point('a', 20, 10, 5), radius: 30),
      );
      final g = glued(s);
      final by = dilation(2);
      final [image as FixedRadiusSphere, on as GeoPoint] = imaged(by, [s, g]);
      expect(image.radius, 60);
      final same = added(
        FixedRadiusSphere(id: 'same', centre: image.centre, radius: 30),
      );
      expect(onSphere(on, image), isTrue);
      expect(onSphere(on, same), isFalse);
    });

    test('for a point that only happens to be where the image is', () {
      final s = ball();
      glued(s);
      final [image as GeoSphere] = imaged(maps['translate']!(), [s]);
      final there = point('t', 0, 0);
      expect(onSphere(there, image), isFalse);
    });
  });

  test('a point of the sphere that the map holds in place is on the image', () {
    final s = ball();
    final g = glued(s);
    // Dilated from a point of itself, the sphere still passes through it.
    final [image as GeoSphere, on as GeoPoint] = imaged(dilation(2, g), [s, g]);
    expect(on, same(g));
    expectOn(g, image);
    shaken(['a', 'b'], () => expectOn(g, image));
    // Not on a sphere dilated from somewhere else.
    final [elsewhere as GeoSphere] = imaged(dilation(2), [s]);
    expect(onSphere(g, elsewhere), isFalse);
  });

  test('isSphereImage asks for the same kind, point for point', () {
    final s = ball();
    final [image as Sphere] = imaged(dilation(2), [s]);
    final by = (image.centre as HomotheticPoint).transformSignature;
    expect(isSphereImage(image, of: s, by: by), isTrue);
    expect(isSphereImage(s, of: image, by: by), isFalse);
    expect(isSphereImage(s, of: s, by: by), isFalse);
    // The same two points, the other way round, are another sphere.
    final turned = added(
      Sphere(id: 'turned', centre: image.through, through: image.centre),
    );
    expect(isSphereImage(turned, of: s, by: by), isFalse);
    final across = added(
      DiameterSphere(id: 'ds', point1: image.centre, point2: image.through),
    );
    expect(isSphereImage(across, of: s, by: by), isFalse);
  });

  test('the Tangent plane tool takes the image point on the image sphere, '
      'and the plane touches through a drag', () {
    final s = ball();
    final g = glued(s);
    final [image as GeoSphere, on as GeoPoint] = imaged(
      maps['reflect in a plane']!(),
      [s, g],
    );
    ToolInput tap(GeoObject hit) =>
        ToolInput(Vec2.zero, hit: hit, objects: c.objects, snapThreshold: 1);
    final tool = TangentPlaneTool(newId: newId)..onInput(tap(on));
    final result = tool.onInput(tap(image));
    expect(result, isA<ToolCommitted>());
    (result as ToolCommitted).command.apply(c);
    final plane = c.objects.last as SphereTangentPlane;
    expect(plane.isDefined, isTrue);
    shaken(['a', 'b', 'm0', 'm2'], () {
      final r = image.sphere3!.radius;
      expect(
        plane.frame!.heightOf(image.spaceCentre!),
        closeTo(-r, 1e-9 * (1 + r)),
      );
      expect(plane.frame!.origin, on.spacePosition);
    });
    // The source's point on the image sphere is still refused.
    final again = TangentPlaneTool(newId: newId)..onInput(tap(g));
    expect(again.onInput(tap(image)), isA<ToolRefused>());
  });
}

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/angle_bisector_line.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/parallel_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_bisector_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/reflected_point.dart';
import 'package:regula/domain/construction/objects/rotated_point.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/stated_radius_circle.dart';
import 'package:regula/domain/construction/objects/tangent_line.dart';
import 'package:regula/domain/math/line_eq.dart';
import 'package:regula/domain/math/rational.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/transform_images.dart';

/// The five transforms this file is about: the ones there were before
/// intent 026 brought the maps that exist only in space.
const _planeTransforms = [
  ObjectTransform.reflectAboutLine,
  ObjectTransform.reflectAboutPoint,
  ObjectTransform.rotate,
  ObjectTransform.translate,
  ObjectTransform.dilate,
];

void main() {
  late int nextId;
  String newId() => 'n${nextId++}';

  setUp(() => nextId = 0);

  group('a point the transform holds in place is its own image', () {
    late FreePoint a;
    late FreePoint b;
    late Segment side;

    setUp(() {
      a = FreePoint(id: 'a', position: const Vec2(1, 1));
      b = FreePoint(id: 'b', position: const Vec2(4, 1));
      side = Segment(id: 'ab', point1: a, point2: b);
    });

    TransformImages about(ObjectTransform transform, GeoPoint center) =>
        TransformImages(
          transform: transform,
          newId: newId,
          objects: [a, b, side],
          params: [center],
          angle: math.pi / 2,
          ratio: -2,
        );

    for (final transform in [
      ObjectTransform.rotate,
      ObjectTransform.reflectAboutPoint,
      ObjectTransform.dilate,
    ]) {
      test('${transform.name}: a side about its own end keeps that end', () {
        final built = about(transform, a).build([side]);

        expect(built.added, hasLength(2));
        final image = built.added.last as Segment;
        expect(built.images.single, same(image));
        expect(image.point1, same(a));
        expect(image.point2, same(built.added.first));
        expect(image.point2.parents.first, same(b));
      });

      test('${transform.name}: the centre itself has nothing to add', () {
        final built = about(transform, a).build([a]);

        expect(built.added, isEmpty);
        expect(built.images.single, same(a));
      });
    }

    test('rotate: the image end is where the rotation puts it', () {
      final built = about(ObjectTransform.rotate, a).build([side]);
      final end = built.added.first as RotatedPoint;
      expect(end.position!.closeTo(const Vec2(1, 4), 1e-12), isTrue);
    });

    test('translate holds nothing: its tail is imaged like any point', () {
      final built = TransformImages(
        transform: ObjectTransform.translate,
        newId: newId,
        objects: [a, b, side],
        params: [a, b],
      ).build([side]);

      // Two image points and the segment.
      expect(built.added, hasLength(3));
    });
  });

  group('reflection in a line', () {
    late FreePoint a;
    late FreePoint b;
    late FreePoint c;
    late LineThroughTwoPoints mirror;

    setUp(() {
      a = FreePoint(id: 'a', position: const Vec2(0, 0));
      b = FreePoint(id: 'b', position: const Vec2(4, 0));
      c = FreePoint(id: 'c', position: const Vec2(1, 3));
      mirror = LineThroughTwoPoints(id: 'ab', point1: a, point2: b);
    });

    TransformImages reflect(List<GeoObject> objects) => TransformImages(
      transform: ObjectTransform.reflectAboutLine,
      newId: newId,
      objects: objects,
      mirror: mirror,
    );

    test('a triangle reflected in its own side: one new corner, two sides', () {
      final ab = Segment(id: 's1', point1: a, point2: b);
      final bc = Segment(id: 's2', point1: b, point2: c);
      final ca = Segment(id: 's3', point1: c, point2: a);
      final objects = [a, b, c, mirror, ab, bc, ca];

      final built = reflect(objects).build([ab, bc, ca]);

      // The image of c, and the two sides that leave the mirror. The side
      // on the mirror is its own image.
      expect(built.added, hasLength(3));
      final image = built.added.first as ReflectedPoint;
      expect(image.position!.closeTo(const Vec2(1, -3), 1e-12), isTrue);
      expect(built.images.first, same(ab));
      final bcImage = built.images[1] as Segment;
      expect(bcImage.point1, same(b));
      expect(bcImage.point2, same(image));
      final caImage = built.images[2] as Segment;
      expect(caImage.point1, same(image));
      expect(caImage.point2, same(a));
    });

    test('a point glued to the mirror is its own image', () {
      final glued = PointOnObject(id: 'g', curve: mirror, parameter: 0.3);

      final built = reflect([a, b, mirror, glued]).build([glued]);

      expect(built.added, isEmpty);
      expect(built.images.single, same(glued));
    });

    test('a point that only happens to lie on the mirror is imaged', () {
      final on = FreePoint(id: 'p', position: const Vec2(2, 0));

      final built = reflect([a, b, mirror, on]).build([on]);

      expect(built.added.single, isA<ReflectedPoint>());
    });
  });

  // Every kind, under every transform, against the transform applied to
  // the source's own value: at rest, and after a drag of a source point.
  group('a curve built again is the image of its source', () {
    const angle = 0.7;
    const ratio = -1.5;

    late Construction construction;
    late FreePoint a;
    late FreePoint b;
    late FreePoint c;
    late FreePoint m1;
    late FreePoint m2;
    late FreePoint o;
    late FreePoint v;
    late LineThroughTwoPoints mirror;

    void fresh() {
      construction = Construction();
      a = FreePoint(id: 'a', position: const Vec2(1, 2));
      b = FreePoint(id: 'b', position: const Vec2(5, 1));
      c = FreePoint(id: 'c', position: const Vec2(3, 6));
      m1 = FreePoint(id: 'm1', position: const Vec2(-1, -2));
      m2 = FreePoint(id: 'm2', position: const Vec2(6, -1));
      o = FreePoint(id: 'o', position: const Vec2(-2, 3));
      v = FreePoint(id: 'v', position: const Vec2(0, 5));
      mirror = LineThroughTwoPoints(id: 'm', point1: m1, point2: m2);
      [a, b, c, m1, m2, o, v, mirror].forEach(construction.add);
    }

    setUp(fresh);

    Vec2 Function(Vec2) mapOf(ObjectTransform transform) {
      final centre = o.position!;
      return switch (transform) {
        ObjectTransform.reflectAboutLine => LineEq.throughPoints(
          m1.position!,
          m2.position!,
        ).reflect,
        ObjectTransform.reflectAboutPoint => (p) => centre * 2 - p,
        ObjectTransform.rotate => (p) => centre + (p - centre).rotated(angle),
        ObjectTransform.translate => (p) => p + (v.position! - centre),
        ObjectTransform.dilate => (p) => centre + (p - centre) * ratio,
        // Maps of space only: transform_space_test.dart.
        ObjectTransform.reflectInPlane ||
        ObjectTransform.rotateAboutLine => throw UnsupportedError('$transform'),
      };
    }

    void expectImage(
      GeoObject source,
      GeoObject image,
      ObjectTransform transform,
      String when,
    ) {
      final map = mapOf(transform);
      final scale = transform == ObjectTransform.dilate ? ratio.abs() : 1.0;
      final reason = '${source.runtimeType} ${transform.name} $when';
      switch (source) {
        case final GeoPolygon polygon:
          final want = polygon.polygonVertices!.map(map).toList();
          final got = (image as GeoPolygon).polygonVertices!;
          expect(got, hasLength(want.length), reason: reason);
          for (var i = 0; i < want.length; i++) {
            expect(got[i].closeTo(want[i], 1e-9), isTrue, reason: reason);
          }
        case final GeoLine line:
          final got = (image as GeoLine).line!;
          for (final t in [0.0, 1.0]) {
            expect(
              got.distanceTo(map(line.line!.pointAt(t))),
              lessThan(1e-9),
              reason: reason,
            );
          }
        case final GeoCircle circle:
          final got = (image as GeoCircle).circle!;
          final from = circle.circle!;
          expect(
            got.center.closeTo(map(from.center), 1e-9),
            isTrue,
            reason: reason,
          );
          expect(
            got.radius,
            closeTo(from.radius * scale, 1e-9),
            reason: reason,
          );
        default:
          fail('no check for $reason');
      }
    }

    TransformImages imagesFor(ObjectTransform transform) => TransformImages(
      transform: transform,
      newId: newId,
      objects: construction.objects,
      mirror: mirror,
      params: transform == ObjectTransform.translate ? [o, v] : [o],
      angle: angle,
      ratio: ratio,
    );

    /// Builds the images of [figure] (already in the construction), adds
    /// them, and checks the image of [figure]'s last object at rest and
    /// after a drag.
    void checkAll(
      List<GeoObject> Function() makeFigure, {
      List<String> alsoInFigure = const [],
    }) {
      for (final transform in _planeTransforms) {
        fresh();
        final figure = makeFigure()..forEach(construction.add);
        for (final id in alsoInFigure) {
          figure.add(construction.byId(id)!);
        }
        final last = figure[figure.length - 1 - alsoInFigure.length];
        figure
          ..remove(last)
          ..add(last);
        final built = imagesFor(transform).build(figure);
        built.added.forEach(construction.add);
        expect(built.images, hasLength(figure.length));
        expectImage(figure.last, built.images.last, transform, 'at rest');
        construction.moveFreePoint('a', const Vec2(2.5, -0.5));
        expectImage(figure.last, built.images.last, transform, 'after a drag');
      }
    }

    test('polygon', () {
      checkAll(
        () => [
          Polygon(id: 'p', vertices: [a, b, c]),
        ],
      );
    });

    test('perpendicular bisector', () {
      checkAll(
        () => [PerpendicularBisectorLine(id: 'l', point1: a, point2: b)],
      );
    });

    test('angle bisector', () {
      checkAll(() => [AngleBisectorLine(id: 'l', arm1: b, vertex: a, arm2: c)]);
    });

    test('circle of a fixed radius', () {
      checkAll(() => [FixedRadiusCircle(id: 'k', center: a, radius: 2.5)]);
    });

    test('parallel to a line of the figure', () {
      checkAll(() {
        final ab = Segment(id: 'ab', point1: a, point2: b);
        return [ab, ParallelLine(id: 'l', through: c, reference: ab)];
      });
    });

    test('perpendicular to a line of the figure', () {
      checkAll(() {
        final ab = LineThroughTwoPoints(id: 'ab', point1: a, point2: b);
        return [ab, PerpendicularLine(id: 'l', through: c, reference: ab)];
      });
    });

    test('a parallel to a parallel, given out of order', () {
      checkAll(() {
        final ab = Segment(id: 'ab', point1: a, point2: b);
        final first = ParallelLine(id: 'l1', through: c, reference: ab);
        final second = PerpendicularLine(
          id: 'l2',
          through: a,
          reference: first,
        );
        construction
          ..add(ab)
          ..add(first);
        return [second];
      }, alsoInFigure: ['l1', 'ab']);
    });

    for (final branch in [0, 1]) {
      test('tangent from a point outside, branch $branch', () {
        checkAll(() {
          final k = FixedRadiusCircle(id: 'k', center: b, radius: 1.5);
          return [k, TangentLine(id: 't', point: a, circle: k, branch: branch)];
        });
      });
    }

    test('tangent at a point the circle is drawn through', () {
      checkAll(() {
        final k = CircleCenterPoint(id: 'k', center: a, onCircle: c);
        return [k, TangentLine(id: 't', point: c, circle: k, branch: 0)];
      });
    });

    test('tangents from many points, round and through the circle', () {
      // The branch rule is the one that is not a plain rebuild: wherever
      // the source tangent is real its image must be the image of that
      // line, and where it is not, neither is the image.
      final random = math.Random(27);
      var real = 0;
      for (var i = 0; i < 60; i++) {
        final at = Vec2(
          5 + (random.nextDouble() - 0.5) * 8,
          1 + (random.nextDouble() - 0.5) * 8,
        );
        for (final transform in _planeTransforms) {
          for (final branch in [0, 1]) {
            fresh();
            final k = FixedRadiusCircle(id: 'k', center: b, radius: 1.5);
            final t = TangentLine(id: 't', point: a, circle: k, branch: branch);
            construction
              ..add(k)
              ..add(t);
            final built = imagesFor(transform).build([k, t]);
            built.added.forEach(construction.add);
            construction.moveFreePoint('a', at);
            final image = built.images.last as TangentLine;
            if (t.line == null) {
              expect(image.line, isNull, reason: '$at ${transform.name}');
            } else {
              real++;
              expectImage(t, image, transform, 'point at $at');
            }
          }
        }
      }
      expect(real, greaterThan(300));
    });

    test('circle of a stated radius', () {
      checkAll(
        () => [
          StatedRadiusCircle(
            id: 'k',
            center: a,
            radius: Rational.fromInts(5, 2),
          ),
        ],
      );
    });
  });

  group('the new kinds', () {
    late FreePoint a;
    late FreePoint b;
    late FreePoint c;
    late FreePoint o;

    setUp(() {
      a = FreePoint(id: 'a', position: const Vec2(1, 2));
      b = FreePoint(id: 'b', position: const Vec2(5, 1));
      c = FreePoint(id: 'c', position: const Vec2(3, 6));
      o = FreePoint(id: 'o', position: const Vec2(-2, 3));
    });

    TransformImages rotate(List<GeoObject> objects) => TransformImages(
      transform: ObjectTransform.rotate,
      newId: newId,
      objects: objects,
      params: [o],
      angle: 1,
    );

    test('a polygon: one image per corner, in order, with its fill', () {
      final polygon = Polygon(
        id: 'p',
        vertices: [a, b, c],
        attributes: const ObjectAttributes(fillAlpha: 0.25),
      );

      final built = rotate([a, b, c, o, polygon]).build([polygon]);

      expect(built.added, hasLength(4));
      final image = built.added.last as Polygon;
      expect([for (final v in image.vertices) v.parents.first], [a, b, c]);
      expect(image.attributes.fillAlpha, 0.25);
    });

    test('the same polygon again adds nothing', () {
      final polygon = Polygon(id: 'p', vertices: [a, b, c]);
      final objects = <GeoObject>[a, b, c, o, polygon];
      final first = rotate(objects).build([polygon]);
      objects.addAll(first.added);

      final again = rotate(objects).build([polygon]);

      expect(again.added, isEmpty);
      expect(again.images.single, same(first.images.single));
    });

    test('a fixed radius of another size is another circle', () {
      final small = FixedRadiusCircle(id: 'k1', center: a, radius: 1);
      final large = FixedRadiusCircle(id: 'k2', center: a, radius: 2);
      final objects = <GeoObject>[a, o, small, large];
      objects.addAll(rotate(objects).build([small]).added);

      final built = rotate(objects).build([large]);

      // The centre's image is there already; the circle is new.
      expect(built.added.single, isA<FixedRadiusCircle>());
    });

    test('a stated radius stays stated under an isometry, not a dilation', () {
      final stated = StatedRadiusCircle(
        id: 'k',
        center: a,
        radius: Rational.fromInts(3, 2),
      );

      final turned = rotate([a, o, stated]).build([stated]).images.single;
      expect((turned as StatedRadiusCircle).radius, Rational.fromInts(3, 2));

      final dilated = TransformImages(
        transform: ObjectTransform.dilate,
        newId: newId,
        objects: [a, o, stated],
        params: [o],
        ratio: -2,
      ).build([stated]).images.single;
      expect((dilated as FixedRadiusCircle).radius, 3);
    });
  });

  group('what has an image', () {
    final a = FreePoint(id: 'a', position: const Vec2(0, 0));
    final b = FreePoint(id: 'b', position: const Vec2(4, 0));
    final c = FreePoint(id: 'c', position: const Vec2(1, 3));
    final ab = Segment(id: 'ab', point1: a, point2: b);
    final parallel = ParallelLine(id: 'l', through: c, reference: ab);
    final onParallel = PerpendicularLine(
      id: 'l2',
      through: a,
      reference: parallel,
    );
    final k = CircleCenterPoint(id: 'k', center: a, onCircle: b);
    const rotate = ObjectTransform.rotate;

    test('a parallel alone has none; with its line in the figure, one', () {
      expect(TransformImages.hasImage(rotate, parallel), isFalse);
      expect(
        TransformImages.hasImage(rotate, parallel, figure: {parallel}),
        isFalse,
      );
      expect(
        TransformImages.hasImage(rotate, parallel, figure: {ab, parallel}),
        isTrue,
      );
    });

    test('a chain needs every link in the figure', () {
      expect(
        TransformImages.hasImage(
          rotate,
          onParallel,
          figure: {parallel, onParallel},
        ),
        isFalse,
      );
      expect(
        TransformImages.hasImage(
          rotate,
          onParallel,
          figure: {ab, parallel, onParallel},
        ),
        isTrue,
      );
    });

    test('a tangent needs its circle in the figure', () {
      final tangent = TangentLine(id: 't', point: c, circle: k, branch: 0);
      expect(TransformImages.hasImage(rotate, tangent), isFalse);
      expect(
        TransformImages.hasImage(rotate, tangent, figure: {k, tangent}),
        isTrue,
      );
    });

    test('a tangent at a point glued to the circle has none', () {
      final glued = PointOnObject(id: 'g', curve: k, parameter: 1);
      final atGlued = TangentLine(id: 't', point: glued, circle: k, branch: 0);
      final atDefining = TangentLine(id: 't2', point: b, circle: k, branch: 0);
      expect(
        TransformImages.hasImage(rotate, atGlued, figure: {k, atGlued}),
        isFalse,
      );
      expect(
        TransformImages.hasImage(rotate, atDefining, figure: {k, atDefining}),
        isTrue,
      );
    });

    test('measurements and sectors under a line reflection have none', () {
      final sector = Sector(id: 's', center: a, start: b, end: c);
      expect(TransformImages.hasImage(rotate, sector), isTrue);
      expect(
        TransformImages.hasImage(ObjectTransform.reflectAboutLine, sector),
        isFalse,
      );
      expect(
        TransformImages.hasImage(
          rotate,
          DistanceMeasurement(id: 'd', point1: a, point2: b),
        ),
        isFalse,
      );
    });
  });
}

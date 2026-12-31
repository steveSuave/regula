// Intent 026, stage 4: rotate about a line. Through the notifier and the
// command stack.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/axis_rotated_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/space_image.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/space_transform.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_object_tool.dart';

void main() {
  late ProviderContainer container;
  late Construction c;
  late ToolNotifier notifier;
  var nextId = 0;
  String newId() => 'n${nextId++}';

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double z = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: z));

  void edgesOf(GeoPolyhedron solid, List<GeoPoint> corners) {
    for (final (i, j) in solid.edges) {
      added(
        Segment(
          id: '${solid.id}-$i-$j',
          point1: corners[i],
          point2: corners[j],
        ),
      );
    }
  }

  // A regular tetrahedron of side 2 on the base plane, and its altitude
  // from the foot up to the apex.
  late List<FreePoint> triangle;
  late FreePoint apex;
  late FreePoint foot;
  late Pyramid tetrahedron;
  late LineThroughTwoPoints altitude;
  // A line askew to everything.
  late LineThroughTwoPoints askew;

  const above = Vec3(0, 0, -1);
  const below = Vec3(0, 0, 1);

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    c = container.read(constructionProvider).construction;
    notifier = container.read(toolProvider.notifier);
    nextId = 0;
    triangle = [
      point('a', 0, 0),
      point('b', 2, 0),
      point('c', 1, math.sqrt(3)),
    ];
    foot = point('g', 1, math.sqrt(3) / 3);
    apex = point('o', 1, math.sqrt(3) / 3, 2 * math.sqrt(2 / 3));
    tetrahedron = added(Pyramid(id: 't', base: triangle, apex: apex));
    edgesOf(tetrahedron, [...triangle, apex]);
    altitude = added(
      LineThroughTwoPoints(id: 'altitude', point1: foot, point2: apex),
    );
    askew = added(
      LineThroughTwoPoints(
        id: 'askew',
        point1: point('s1', -2, 1, 0.5),
        point2: point('s2', 3, 4, 2),
      ),
    );
  });

  ToolResult tap(List<GeoObject> hits, {Vec3? view = above}) =>
      notifier.handleInput(
        ToolInput(
          const Vec2(-7, -7),
          hit: hits.firstOrNull,
          extraHits: hits.skip(1).toList(),
          objects: c.objects,
          viewDirection: view,
        ),
      );

  void pick(double angle) => notifier.activate(
    TransformObjectTool.rotateAboutLine(newId: newId, angle: angle),
  );

  /// What one turn of [source] by [angle] about [axis] adds.
  List<GeoObject> turned(
    GeoObject source,
    double angle,
    GeoLine axis, {
    Vec3? view = above,
  }) {
    pick(angle);
    final before = c.objects.toSet();
    expect(tap([source]), isA<ToolAccepted>());
    expect(tap([axis], view: view), isA<ToolCommitted>());
    return c.objects.where((o) => !before.contains(o)).toList();
  }

  SpaceTransform about(GeoLine axis, double angle) {
    final line = axis.spaceLine!;
    return SpaceTransform.rotation(
      line.anchor!,
      line.direction.normalizedOrNull!,
      angle,
    );
  }

  void close(Vec3? actual, Vec3 expected, [String? reason]) {
    expect(actual, isNotNull, reason: reason);
    expect(actual!.distanceTo(expected), lessThan(1e-9), reason: reason);
  }

  void drag() {
    c.moveFreePoint('a', const Vec2(-0.5, 0.25));
    c.moveFreePoint('g', const Vec2(1.25, 0.5));
    c.moveFreePoint('s2', const Vec2(2, 5));
    c.setPointHeight('s1', 1.5);
  }

  const third = 2 * math.pi / 3;

  group('a point turned about a line', () {
    test('is where the rotation puts it, through a drag, and has no '
        'sheet', () {
      final image = turned(triangle[0], 0.7, askew).single as AxisRotatedPoint;
      expect(image.sheet, Sheet.none);
      expect(image.projPoint, isNull);
      expect(image.isDefined, isTrue);
      for (final again in [false, true]) {
        if (again) drag();
        close(
          image.spacePosition,
          about(askew, image.angle).apply(triangle[0].spacePosition!),
        );
      }
      expect(image.imageOf, same(triangle[0]));
      expect(
        image.transformSignature,
        TransformSignature(SpaceTransformKind.axisRotation, [
          askew,
        ], image.angle),
      );
    });

    test('is undefined while the line has no direction, and a real turn '
        'about a line a hair long', () {
      final image = turned(triangle[0], 0.7, askew).single as AxisRotatedPoint;
      c.setPointHeight('s2', 0.5);
      c.moveFreePoint('s2', const Vec2(-2, 1));
      expect(image.isDefined, isFalse);
      c.moveFreePoint('s2', const Vec2(-2 + 1e-7, 1));
      expect(image.isDefined, isTrue);
      close(
        image.spacePosition,
        about(askew, image.angle).apply(triangle[0].spacePosition!),
      );
    });

    test('round-trips through the save format with its angle', () {
      final image = turned(triangle[0], 0.7, askew).single as AxisRotatedPoint;
      final encoded = jsonEncode(
        encodeDocument(c, viewport: const ViewportState()),
      );
      expect(encoded, contains('"AxisRotatedPoint"'));
      final decoded = decodeDocument(
        jsonDecode(encoded) as Map<String, dynamic>,
      ).construction;
      final again = decoded.byId(image.id)! as AxisRotatedPoint;
      expect(again.axis.id, 'askew');
      expect(again.angle, image.angle);
      close(again.spacePosition, image.spacePosition!);
    });

    test('a point on the axis by construction is its own image', () {
      pick(1);
      final count = c.objects.length;
      tap([apex]);
      expect(tap([altitude]), isA<ToolIgnored>());
      expect(c.objects.length, count);
    });
  });

  group('the turn\'s sense is as the viewer saw it', () {
    // From above, the base runs a, b, c anticlockwise about the foot.
    Vec3 imageOfA(Vec3? view, GeoLine axis) {
      final image =
          turned(triangle[0], third, axis, view: view).single
              as AxisRotatedPoint;
      return image.spacePosition!;
    }

    test('anticlockwise from above takes a to b, and from below to c', () {
      close(imageOfA(above, altitude), triangle[1].spacePosition!);
      close(imageOfA(below, altitude), triangle[2].spacePosition!);
    });

    test('whichever way the line itself runs', () {
      final down = added(
        LineThroughTwoPoints(id: 'down', point1: apex, point2: foot),
      );
      close(imageOfA(above, down), triangle[1].spacePosition!);
      close(imageOfA(below, down), triangle[2].spacePosition!);
    });

    test('the stored sign is about the line\'s own direction', () {
      double stored(GeoPoint source, Vec3? view) =>
          (turned(source, third, altitude, view: view).single
                  as AxisRotatedPoint)
              .angle;
      // The altitude runs up, at a viewer above.
      expect(stored(triangle[0], above), third);
      expect(stored(triangle[0], below), -third);
      // Side-on, and with no view to speak of: the line's own direction.
      expect(stored(triangle[1], const Vec3(1, 0, 0)), third);
      expect(stored(triangle[2], null), third);
    });

    test('and turning the camera afterwards changes nothing', () {
      final image =
          turned(triangle[0], third, altitude).single as AxisRotatedPoint;
      final at = image.spacePosition!;
      // Nothing in the construction reads a view: another gesture seen
      // from the other side leaves the first where it was.
      turned(triangle[1], third, altitude, view: below);
      close(image.spacePosition, at);
    });
  });

  group('the intent\'s fixtures', () {
    test('3. a regular tetrahedron turned 120° about an altitude: each '
        'image corner on a source corner', () {
      final before = c.objects.toSet();
      final built = turned(tetrahedron, third, altitude);
      final image = built.whereType<Pyramid>().single;
      // The apex is on the axis: three new corners, and all six edges.
      expect(built.whereType<AxisRotatedPoint>(), hasLength(3));
      expect(built.whereType<GeoPoint>(), hasLength(3));
      expect(built.whereType<Segment>(), hasLength(6));
      expect(built.whereType<ImagePlane>(), isEmpty);
      expect(identical(image.apex, apex), isTrue);
      final corners = image.spaceVertices!;
      final from = tetrahedron.spaceVertices!;
      close(corners[0], from[1]);
      close(corners[1], from[2]);
      close(corners[2], from[0]);
      close(corners[3], from[3]);
      expect(image.volume, closeTo(tetrahedron.volume!, 1e-9));
      // No longer regular: still the rotation of what it is now.
      drag();
      final map = about(altitude, third);
      for (var i = 0; i < 4; i++) {
        close(
          image.spaceVertices![i],
          map.apply(tetrahedron.spaceVertices![i]),
          'corner $i',
        );
      }
      expect(image.volume, closeTo(tetrahedron.volume!, 1e-9));
      container.read(commandStackProvider.notifier).undo();
      expect(c.objects.toSet(), before);
    });

    test('5. turned by an angle and back, every corner is where it '
        'began', () {
      final once = turned(tetrahedron, 0.9, askew).whereType<Pyramid>().single;
      final back = turned(once, -0.9, askew).whereType<Pyramid>().single;
      for (final again in [false, true]) {
        if (again) drag();
        for (var i = 0; i < 4; i++) {
          close(
            back.spaceVertices![i],
            tetrahedron.spaceVertices![i],
            'corner $i',
          );
        }
      }
    });
  });

  test('every kind of object of space, against the rotation', () {
    final square = [
      point('q0', 5, 0),
      point('q1', 7, 0),
      point('q2', 7, 2),
      point('q3', 5, 2),
    ];
    final tip = point('tip', 6, 1, 3);
    final pyramid = added(Pyramid(id: 'py', base: square, apex: tip));
    edgesOf(pyramid, [...square, tip]);
    final top = added(RaisedPoint(id: 'top', foot: square[0], height: 2));
    final far = [
      top,
      for (var i = 1; i < 4; i++)
        added(
          TranslatedPoint(
            id: 'far$i',
            point: square[i],
            vectorFrom: square[0],
            vectorTo: top,
          ),
        ),
    ];
    final cube = added(Prism(id: 'cube', base: square, top: top));
    edgesOf(cube, [...square, ...far]);
    final ball = added(Sphere(id: 'ball', centre: tip, through: square[0]));
    final wall = added(
      ThreePointPlane(
        id: 'wall',
        point1: square[0],
        point2: square[1],
        point3: tip,
      ),
    );
    const angle = 1.1;
    final sphere = turned(ball, angle, askew).whereType<Sphere>().single;
    final plane = turned(wall, angle, askew).single as ImagePlane;
    final builtPyramid = turned(pyramid, angle, askew);
    final solid = builtPyramid.whereType<Pyramid>().single;
    // A base of four: its plane is the image of the base plane.
    final basePlane = builtPyramid.whereType<ImagePlane>().single;
    expect(basePlane.attributes.visible, isFalse);
    expect(solid.plane, same(basePlane));
    final prism = turned(cube, angle, askew).whereType<Prism>().single;
    for (final again in [false, true]) {
      if (again) {
        drag();
        c.moveFreePoint('q2', const Vec2(8, 3));
      }
      final map = about(askew, angle);
      close(sphere.sphere3!.centre, map.apply(ball.sphere3!.centre));
      expect(sphere.sphere3!.radius, closeTo(ball.sphere3!.radius, 1e-9));
      for (final at in [Vec2.zero, const Vec2(1, 2)]) {
        close(plane.frame!.lift(at), map.apply(wall.frame!.lift(at)));
      }
      for (final (image, source) in [(solid, pyramid), (prism, cube)]) {
        expect(image.isDefined, isTrue, reason: source.id);
        final corners = image.spaceVertices!;
        final from = source.spaceVertices!;
        for (var i = 0; i < from.length; i++) {
          close(corners[i], map.apply(from[i]), '${source.id} corner $i');
        }
        expect(image.volume, closeTo(source.volume!, 1e-9));
      }
    }
  });

  group('the axis', () {
    test('is a line: anything else is refused, and the object is still '
        'held', () {
      pick(1);
      tap([tetrahedron]);
      for (final hits in [
        <GeoObject>[],
        <GeoObject>[apex],
        <GeoObject>[tetrahedron],
      ]) {
        expect(tap(hits), isA<ToolRefused>());
        expect(notifier.lastRefusal, ScopeRefusal.wantsLine);
      }
      expect(container.read(toolProvider).tool!.hasPartialInput, isTrue);
      // A point drawn over the line does not hide it.
      expect(tap([foot, altitude]), isA<ToolCommitted>());
    });

    test('may be an edge of the solid being turned: its two corners '
        'stay', () {
      final edge = c.byId('t-0-1')! as Segment;
      final built = turned(tetrahedron, math.pi / 2, edge);
      final image = built.whereType<Pyramid>().single;
      expect(built.whereType<AxisRotatedPoint>(), hasLength(2));
      expect(identical(image.base[0], triangle[0]), isTrue);
      expect(identical(image.base[1], triangle[1]), isTrue);
      expect(image.volume, closeTo(tetrahedron.volume!, 1e-9));
      // The edge itself is not made again.
      expect(built.whereType<Segment>(), hasLength(5));
    });

    test('a line turned about itself is ignored', () {
      pick(1);
      tap([askew]);
      expect(tap([askew]), isA<ToolIgnored>());
    });

    test('with a selection, the first tap is the axis', () {
      container.read(selectionProvider.notifier).selectMany(['t', 'o']);
      pick(third);
      final tool = container.read(toolProvider).tool! as TakesSelection;
      expect(tool.figureSize, 2);
      final before = c.objects.toSet();
      expect(tap([askew]), isA<ToolCommitted>());
      final built = c.objects.where((o) => !before.contains(o)).toList();
      expect(built.whereType<Pyramid>(), hasLength(1));
      expect(built.whereType<AxisRotatedPoint>(), hasLength(4));
      expect(container.read(toolProvider).tool, isNull);
      container.read(commandStackProvider.notifier).undo();
      expect(c.objects.toSet(), before);
    });
  });

  test('what is drawn in a plane has no image under a turn about a line', () {
    final circle = added(
      CircleCenterPoint(
        id: 'circle',
        center: triangle[0],
        onCircle: triangle[1],
      ),
    );
    pick(1);
    final count = c.objects.length;
    expect(tap([circle]), isA<ToolRefused>());
    expect(notifier.lastRefusal, ScopeRefusal.noImageInMirror);
    expect(c.objects.length, count);
  });
}

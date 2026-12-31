// Intent 026, stage 3: reflect in a plane. Through the notifier and the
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
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/plane_reflected_point.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/space_image.dart';
import 'package:regula/domain/construction/space_incidence.dart';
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

  late List<FreePoint> square;
  late FreePoint apex;
  late Pyramid pyramid;
  late List<FreePoint> floor;
  late RaisedPoint top;
  late List<GeoPoint> far;
  late Prism cube;
  late ThreePointPlane wall;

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

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    c = container.read(constructionProvider).construction;
    notifier = container.read(toolProvider.notifier);
    nextId = 0;
    square = [
      point('q0', 0, 0),
      point('q1', 2, 0),
      point('q2', 2, 2),
      point('q3', 0, 2),
    ];
    apex = point('apex', 1, 1, 3);
    pyramid = added(Pyramid(id: 'py', base: square, apex: apex));
    edgesOf(pyramid, [...square, apex]);
    floor = [
      point('f0', 5, 0),
      point('f1', 7, 0),
      point('f2', 7, 2),
      point('f3', 5, 2),
    ];
    top = added(RaisedPoint(id: 'top', foot: floor.first, height: 2));
    far = [
      top,
      for (var i = 1; i < 4; i++)
        added(
          TranslatedPoint(
            id: 'far$i',
            point: floor[i],
            vectorFrom: floor.first,
            vectorTo: top,
          ),
        ),
    ];
    cube = added(Prism(id: 'cube', base: floor, top: top));
    edgesOf(cube, [...floor, ...far]);
    wall = added(
      ThreePointPlane(
        id: 'wall',
        point1: point('w1', -1, 4, 0),
        point2: point('w2', 3, 5, 0),
        point3: point('w3', 0, 4, 3),
      ),
    );
  });

  ToolResult tap(List<GeoObject> hits, {GeoPlane? plane, int? face}) =>
      notifier.handleInput(
        ToolInput(
          const Vec2(-7, -7),
          hit: hits.firstOrNull,
          extraHits: hits.skip(1).toList(),
          objects: c.objects,
          plane: plane,
          faceUnder: (_) => face,
        ),
      );

  void pick() =>
      notifier.activate(TransformObjectTool.reflectInPlane(newId: newId));

  /// What one reflection of [source] in the wall adds.
  List<GeoObject> mirrored(GeoObject source) {
    pick();
    final before = c.objects.toSet();
    expect(tap([source]), isA<ToolAccepted>());
    expect(tap([wall]), isA<ToolCommitted>());
    return c.objects.where((o) => !before.contains(o)).toList();
  }

  SpaceTransform inWall() =>
      SpaceTransform.reflection(wall.frame!.origin, wall.frame!.normal);

  void close(Vec3? actual, Vec3 expected, [String? reason]) {
    expect(actual, isNotNull, reason: reason);
    expect(actual!.distanceTo(expected), lessThan(1e-9), reason: reason);
  }

  void drag() {
    c.moveFreePoint('q1', const Vec2(3, -0.5));
    c.moveFreePoint('f2', const Vec2(8, 3));
    c.moveFreePoint('w2', const Vec2(4, 7));
    c.setPointHeight('w1', 1);
  }

  group('a point mirrored in a plane', () {
    test('is where the reflection puts it, through a drag, and has no '
        'sheet', () {
      final image = mirrored(apex).single as PlaneReflectedPoint;
      expect(image.sheet, Sheet.none);
      expect(image.projPoint, isNull);
      expect(image.position, isNull);
      expect(image.isDefined, isTrue);
      close(image.spacePosition, inWall().apply(apex.spacePosition!));
      drag();
      close(image.spacePosition, inWall().apply(apex.spacePosition!));
      expect(image, isA<SpaceImage>());
      expect(image.imageOf, same(apex));
      expect(
        image.transformSignature,
        TransformSignature(SpaceTransformKind.planeReflection, [wall]),
      );
    });

    test('is undefined while the mirror is, and comes back', () {
      final image = mirrored(apex).single as PlaneReflectedPoint;
      c.setPointHeight('w3', 0);
      c.moveFreePoint('w3', const Vec2(7, 6));
      expect(wall.isDefined, isFalse);
      expect(image.isDefined, isFalse);
      c.setPointHeight('w3', 3);
      expect(image.isDefined, isTrue);
    });

    test('round-trips through the save format', () {
      final image = mirrored(apex).single as PlaneReflectedPoint;
      final encoded = jsonEncode(
        encodeDocument(c, viewport: const ViewportState()),
      );
      expect(encoded, contains('"PlaneReflectedPoint"'));
      final decoded = decodeDocument(
        jsonDecode(encoded) as Map<String, dynamic>,
      ).construction;
      final again = decoded.byId(image.id)! as PlaneReflectedPoint;
      expect(again.point.id, 'apex');
      expect(again.mirror.id, 'wall');
      close(again.spacePosition, image.spacePosition!);
    });

    test('a point in the mirror by construction is its own image', () {
      pick();
      final count = c.objects.length;
      tap([c.byId('w1')!]);
      expect(tap([wall]), isA<ToolIgnored>());
      expect(c.objects.length, count);
    });
  });

  test('every kind of object of space, against the reflection', () {
    final ball = added(Sphere(id: 'ball', centre: apex, through: square[0]));
    final other = added(
      ThreePointPlane(
        id: 'other',
        point1: square[0],
        point2: square[1],
        point3: apex,
      ),
    );
    final sphere = mirrored(ball).whereType<Sphere>().single;
    final plane = mirrored(other).single as ImagePlane;
    final solid = mirrored(pyramid).whereType<Pyramid>().single;
    final prism = mirrored(cube).whereType<Prism>().single;
    for (final again in [false, true]) {
      if (again) drag();
      final map = inWall();
      close(sphere.sphere3!.centre, map.apply(ball.sphere3!.centre));
      expect(sphere.sphere3!.radius, closeTo(ball.sphere3!.radius, 1e-9));
      for (final at in [Vec2.zero, const Vec2(1, 2)]) {
        close(plane.frame!.lift(at), map.apply(other.frame!.lift(at)));
      }
      for (final (image, source) in [(solid, pyramid), (prism, cube)]) {
        expect(image.isDefined, isTrue);
        final corners = image.spaceVertices!;
        final from = source.spaceVertices!;
        for (var i = 0; i < from.length; i++) {
          close(corners[i], map.apply(from[i]), '${source.id} corner $i');
        }
        expect(image.volume, closeTo(source.volume!, 1e-9));
      }
    }
  });

  test('what is drawn in a plane has no image in a mirror yet', () {
    final circle = added(
      CircleCenterPoint(id: 'circle', center: square[0], onCircle: square[1]),
    );
    pick();
    final count = c.objects.length;
    expect(tap([circle]), isA<ToolRefused>());
    expect(notifier.lastRefusal, ScopeRefusal.noImageInMirror);
    expect(container.read(toolProvider).tool!.hasPartialInput, isFalse);
    // In a figure it is left out, and a figure of nothing else is refused.
    container.read(selectionProvider.notifier).selectMany(['circle']);
    pick();
    expect(tap([wall]), isA<ToolRefused>());
    expect(notifier.lastRefusal, ScopeRefusal.noImageInMirror);
    expect(c.objects.length, count);
  });

  group('the mirror', () {
    test('is a plane: anything else is refused, and the object is still '
        'held', () {
      pick();
      tap([pyramid]);
      for (final hits in [
        <GeoObject>[],
        <GeoObject>[apex],
        <GeoObject>[c.byId('py-0-1')!],
      ]) {
        expect(tap(hits), isA<ToolRefused>());
        expect(notifier.lastRefusal, ScopeRefusal.wantsPlane);
      }
      expect(container.read(toolProvider).tool!.hasPartialInput, isTrue);
      expect(tap([wall]), isA<ToolCommitted>());
    });

    test('may be the active plane', () {
      pick();
      tap([apex]);
      expect(tap([wall], plane: wall), isA<ToolCommitted>());
    });

    test('a plane mirrored in itself is ignored', () {
      pick();
      tap([wall]);
      expect(tap([wall]), isA<ToolIgnored>());
    });

    test('a face of a solid: its plane is made by the same command, and '
        'goes with one undo', () {
      pick();
      tap([apex]);
      final count = c.objects.length;
      expect(tap([cube], face: 2), isA<ToolCommitted>());
      final face = c.objects.whereType<FacePlane>().single;
      expect(face.solid, same(cube));
      expect(face.face, 2);
      final image = c.objects.whereType<PlaneReflectedPoint>().single;
      expect(image.mirror, same(face));
      // Face 2 is the side over the first base edge: the plane y = 0.
      close(image.spacePosition, const Vec3(1, -1, 3));
      container.read(commandStackProvider.notifier).undo();
      expect(c.objects.length, count);
      // A second mirror in the same face uses the same plane.
      container.read(commandStackProvider.notifier).redo();
      pick();
      tap([square[2]]);
      expect(tap([cube], face: 2), isA<ToolCommitted>());
      expect(c.objects.whereType<FacePlane>(), hasLength(1));
    });

    test('with a selection, the first tap is the mirror', () {
      container.read(selectionProvider.notifier).selectMany([
        'py',
        'apex',
        'py-0-4',
      ]);
      pick();
      final tool = container.read(toolProvider).tool! as TakesSelection;
      expect(tool.figureSize, 3);
      final before = c.objects.toSet();
      expect(tap([wall]), isA<ToolCommitted>());
      final built = c.objects.where((o) => !before.contains(o)).toList();
      expect(built.whereType<Pyramid>(), hasLength(1));
      expect(built.whereType<PlaneReflectedPoint>(), hasLength(5));
      expect(container.read(toolProvider).tool, isNull);
      expect(container.read(selectionProvider), hasLength(3));
      container.read(commandStackProvider.notifier).undo();
      expect(c.objects.toSet(), before);
    });
  });

  group('the intent\'s fixtures', () {
    test('1. a cube mirrored in a face: a prism of the same volume, and '
        'the four corners of that face are their own images', () {
      pick();
      tap([cube]);
      final before = c.objects.toSet();
      expect(tap([cube], face: 2), isA<ToolCommitted>());
      final built = c.objects.where((o) => !before.contains(o)).toList();
      final image = built.whereType<Prism>().single;
      // Two base corners mirrored, and their two far corners.
      expect(built.whereType<PlaneReflectedPoint>(), hasLength(2));
      expect(built.whereType<TranslatedPoint>(), hasLength(2));
      expect(built.whereType<GeoPoint>(), hasLength(4));
      // The four edges of the shared face are not made again.
      expect(built.whereType<Segment>(), hasLength(8));
      expect(identical(image.base[0], floor[0]), isTrue);
      expect(identical(image.base[1], floor[1]), isTrue);
      expect(identical(image.top, top), isTrue);
      final face = built.whereType<FacePlane>().single;
      for (final again in [false, true]) {
        if (again) {
          c.moveFreePoint('f1', const Vec2(8, 1));
          c.moveFreePoint('f3', const Vec2(4.5, 3));
          c.setPointHeight('top', 3);
        }
        expect(image.isDefined, isTrue);
        expect(image.volume, closeTo(cube.volume!, 1e-9));
        final map = SpaceTransform.reflection(
          face.frame!.origin,
          face.frame!.normal,
        );
        final corners = image.spaceVertices!;
        final from = cube.spaceVertices!;
        for (var i = 0; i < 8; i++) {
          close(corners[i], map.apply(from[i]), 'corner $i');
        }
        // The shared face: corners 0, 1, 5 and 4 did not move.
        for (final i in [0, 1, 4, 5]) {
          close(corners[i], from[i], 'shared corner $i');
        }
      }
      container.read(commandStackProvider.notifier).undo();
      expect(c.objects.toSet(), before);
    });

    test('2. a square pyramid mirrored in its base: one new point, and '
        'the two solids share the base', () {
      pick();
      tap([pyramid]);
      final before = c.objects.toSet();
      expect(tap([pyramid], face: 0), isA<ToolCommitted>());
      final built = c.objects.where((o) => !before.contains(o)).toList();
      final image = built.whereType<Pyramid>().single;
      final tip = built.whereType<GeoPoint>().single;
      expect(tip, isA<PlaneReflectedPoint>());
      expect(built.whereType<Segment>(), hasLength(4));
      expect(built.whereType<ImagePlane>(), isEmpty);
      expect(image.plane, isNull, reason: 'the base did not move');
      for (var i = 0; i < 4; i++) {
        expect(identical(image.base[i], square[i]), isTrue);
      }
      for (final again in [false, true]) {
        if (again) {
          c.moveFreePoint('q1', const Vec2(3, -0.5));
          c.moveFreePoint('apex', const Vec2(0.5, 1.5));
        }
        expect(image.isDefined, isTrue);
        expect(image.volume, closeTo(pyramid.volume!, 1e-9));
        final at = apex.spacePosition!;
        close(tip.spacePosition, Vec3(at.x, at.y, -at.z));
      }
      // An octahedron's eight faces: four sides each, on one base.
      expect(image.faces.length - 1 + pyramid.faces.length - 1, 8);
    });

    test('5. mirrored twice in one plane, every corner is where it '
        'began', () {
      final once = mirrored(pyramid).whereType<Pyramid>().single;
      final twice = mirrored(once).whereType<Pyramid>().single;
      for (final again in [false, true]) {
        if (again) drag();
        final back = twice.spaceVertices!;
        final from = pyramid.spaceVertices!;
        for (var i = 0; i < 5; i++) {
          close(back[i], from[i], 'corner $i');
        }
        expect(twice.isDefined, isTrue);
      }
    });
  });

  test('an image base with corners held and corners moved is known '
      'flat', () {
    // A mirror through one base edge of the pyramid, tilted.
    final hinge = added(
      ThreePointPlane(
        id: 'hinge',
        point1: square[0],
        point2: square[1],
        point3: point('h', 1, 3, 4),
      ),
    );
    pick();
    tap([pyramid]);
    final before = c.objects.toSet();
    expect(tap([hinge]), isA<ToolCommitted>());
    final built = c.objects.where((o) => !before.contains(o)).toList();
    final image = built.whereType<Pyramid>().single;
    final base = built.whereType<ImagePlane>().single;
    expect(image.plane, same(base));
    expect(identical(image.base[0], square[0]), isTrue);
    expect(liesIn(square[0], base), isTrue);
    expect(liesIn(image.base[2], base), isTrue);
    final random = math.Random(3);
    for (var i = 0; i < 10; i++) {
      c.moveFreePoint(
        'q${random.nextInt(4)}',
        Vec2(random.nextDouble() * 3, random.nextDouble() * 3),
      );
      c.setPointHeight('h', 1 + random.nextDouble() * 4);
      expect(image.isDefined, isTrue);
      expect(image.volume, closeTo(pyramid.volume!, 1e-9));
    }
  });
}

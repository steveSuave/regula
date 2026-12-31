// Intent 026, stage 2: translate, reflect in a point and dilate take
// objects of space. Through the notifier and the command stack, which is
// where the scope, one undo and the selection are decided.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/delete_objects_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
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

  // A square pyramid and a right prism on the base plane, a sphere, a
  // tilted plane, and a centre and a vector that are off every plane.
  late List<FreePoint> square;
  late FreePoint apex;
  late Pyramid pyramid;
  late List<FreePoint> floor;
  late RaisedPoint top;
  late List<GeoPoint> far;
  late Prism prism;
  late Sphere ball;
  late ThreePointPlane wall;
  late FreePoint centre;
  late FreePoint tip;

  List<Segment> edgesOf(GeoPolyhedron solid, List<GeoPoint> corners) => [
    for (final (i, j) in solid.edges)
      added(
        Segment(
          id: '${solid.id}-$i-$j',
          point1: corners[i],
          point2: corners[j],
        ),
      ),
  ];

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
      point('f1', 8, 0),
      point('f2', 8, 2),
      point('f3', 5, 2),
    ];
    top = added(RaisedPoint(id: 'top', foot: floor.first, height: 4));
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
    prism = added(Prism(id: 'prism', base: floor, top: top));
    edgesOf(prism, [...floor, ...far]);
    ball = added(
      Sphere(id: 'ball', centre: point('bc', -4, 0, 1), through: square[0]),
    );
    wall = added(
      ThreePointPlane(
        id: 'wall',
        point1: square[0],
        point2: square[1],
        point3: apex,
      ),
    );
    centre = point('o', 3, -5, 2);
    tip = point('tip', 4, -3, 5);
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

  final tools = <String, TransformObjectTool Function()>{
    'translate': () => TransformObjectTool.translate(newId: newId),
    'reflect in a point': () =>
        TransformObjectTool.reflectAboutPoint(newId: newId),
    'dilate by 2': () => TransformObjectTool.dilate(newId: newId, ratio: 2),
    'dilate by -1/2': () =>
        TransformObjectTool.dilate(newId: newId, ratio: -0.5),
  };

  SpaceTransform mapOf(String name) => switch (name) {
    'translate' => SpaceTransform.translation(
      tip.spacePosition! - centre.spacePosition!,
    ),
    'reflect in a point' => SpaceTransform.pointReflection(
      centre.spacePosition!,
    ),
    'dilate by 2' => SpaceTransform.homothety(centre.spacePosition!, 2),
    _ => SpaceTransform.homothety(centre.spacePosition!, -0.5),
  };

  /// Picks the tool, taps [source] and then the centre or the vector;
  /// answers what the one command added.
  List<GeoObject> transform(String name, GeoObject source) {
    notifier.activate(tools[name]!());
    final before = c.objects.toSet();
    expect(tap([source]), isA<ToolAccepted>(), reason: '$name takes it');
    if (name == 'translate') {
      expect(tap([centre]), isA<ToolAccepted>());
      expect(tap([tip]), isA<ToolCommitted>());
    } else {
      expect(tap([centre]), isA<ToolCommitted>());
    }
    return [
      for (final object in c.objects)
        if (!before.contains(object)) object,
    ];
  }

  void close(Vec3? actual, Vec3 expected, [String? reason]) {
    expect(actual, isNotNull, reason: reason);
    expect(actual!.distanceTo(expected), lessThan(1e-9), reason: reason);
  }

  /// Moves a base corner, lifts the centre and moves the vector's tip:
  /// whatever was built must follow.
  void drag() {
    c.moveFreePoint('q1', const Vec2(3, -0.5));
    c.moveFreePoint('f2', const Vec2(9, 3));
    c.setPointHeight('o', -1);
    c.moveFreePoint('tip', const Vec2(0, 2));
  }

  void undoAll(int count) {
    container.read(commandStackProvider.notifier).undo();
    expect(c.objects.length, count, reason: 'one undo takes it all back');
  }

  for (final name in tools.keys) {
    group(name, () {
      test('a lifted point', () {
        final count = c.objects.length;
        final image = transform(name, apex).single as GeoPoint;
        expect(image, isA<SpaceImage>());
        for (final again in [false, true]) {
          if (again) drag();
          close(image.spacePosition, mapOf(name).apply(apex.spacePosition!));
        }
        undoAll(count);
      });

      test('an edge to a lifted point, and a face over lifted points', () {
        final edge = c.byId('py-0-4')! as Segment;
        final built = transform(name, edge);
        expect(built.whereType<Segment>(), hasLength(1));
        final image = built.whereType<Segment>().single;
        final face = added(
          Polygon(id: 'face', vertices: [square[0], square[1], apex]),
        );
        final region = transform(name, face).whereType<Polygon>().single;
        final corner = added(
          VertexAngle(
            id: 'corner',
            arm1: square[1],
            vertex: apex,
            arm2: square[0],
          ),
        );
        final angle = transform(name, corner).whereType<VertexAngle>().single;
        for (final again in [false, true]) {
          if (again) drag();
          final map = mapOf(name);
          close(
            image.point1.spacePosition,
            map.apply(square[0].spacePosition!),
          );
          close(image.point2.spacePosition, map.apply(apex.spacePosition!));
          expect(image.isDefined, isTrue);
          expect(region.isDefined, isTrue);
          final loop = region.spaceVertices!;
          final from = face.spaceVertices!;
          for (var i = 0; i < 3; i++) {
            close(loop[i], map.apply(from[i]));
          }
          expect(angle.measure, closeTo(corner.measure!, 1e-9));
        }
      });

      test('a sphere', () {
        final count = c.objects.length;
        final built = transform(name, ball);
        final image = built.whereType<Sphere>().single;
        // The point it passes through is a corner of the pyramid: one
        // new point for it, one for the centre.
        expect(built, hasLength(3));
        for (final again in [false, true]) {
          if (again) drag();
          final map = mapOf(name);
          close(image.sphere3!.centre, map.apply(ball.sphere3!.centre));
          expect(
            image.sphere3!.radius,
            closeTo(ball.sphere3!.radius * map.scale, 1e-9),
          );
          expect(
            image.volume,
            closeTo(ball.volume! * math.pow(map.scale, 3), 1e-7),
          );
        }
        undoAll(count);
      });

      test('a plane', () {
        final count = c.objects.length;
        final image = transform(name, wall).single as ImagePlane;
        expect(image.source, same(wall));
        expect(image.attributes.visible, isTrue);
        for (final again in [false, true]) {
          if (again) drag();
          final map = mapOf(name);
          for (final at in [Vec2.zero, const Vec2(1, 2), const Vec2(-3, 1)]) {
            close(
              image.frame!.lift(at * map.scale),
              map.apply(wall.frame!.lift(at)),
            );
          }
        }
        undoAll(count);
      });

      test('a pyramid: its corners, its edges, the plane of its base and '
          'the solid', () {
        final count = c.objects.length;
        final built = transform(name, pyramid);
        final image = built.whereType<Pyramid>().single;
        expect(built.whereType<GeoPoint>(), hasLength(5));
        expect(built.whereType<Segment>(), hasLength(8));
        final base = built.whereType<ImagePlane>().single;
        expect(base.source, isNull, reason: 'the image of the base plane');
        expect(base.attributes.visible, isFalse);
        expect(image.plane, same(base));
        expect(built, hasLength(15));
        expect(built.last, same(image), reason: 'the solid last');
        for (final again in [false, true]) {
          if (again) drag();
          final map = mapOf(name);
          expect(image.isDefined, isTrue);
          final corners = image.spaceVertices!;
          final from = pyramid.spaceVertices!;
          for (var i = 0; i < 5; i++) {
            close(corners[i], map.apply(from[i]), 'corner $i');
          }
          expect(
            image.volume,
            closeTo(pyramid.volume! * math.pow(map.scale, 3), 1e-8),
          );
          expect(
            image.surfaceArea,
            closeTo(pyramid.surfaceArea! * math.pow(map.scale, 2), 1e-8),
          );
        }
        // Lift a base corner of the source: neither has a base.
        c.setPointHeight('q2', 1);
        expect(pyramid.isDefined, isFalse);
        expect(image.isDefined, isFalse);
        c.setPointHeight('q2', 0);
        expect(image.isDefined, isTrue);
        undoAll(count);
      });

      test('a prism: its far corners are translations of the image base, '
          'and its faces are planes to work in', () {
        final count = c.objects.length;
        final built = transform(name, prism);
        final image = built.whereType<Prism>().single;
        expect(built.whereType<Segment>(), hasLength(12));
        expect(built.whereType<ImagePlane>(), hasLength(1));
        // Five image points, and three far corners made as the prism
        // tool makes them.
        expect(built.whereType<GeoPoint>(), hasLength(8));
        final corners = built.whereType<TranslatedPoint>().where(
          (p) => identical(p.vectorTo, image.top),
        );
        expect(corners, hasLength(3));
        for (final again in [false, true]) {
          if (again) drag();
          final map = mapOf(name);
          expect(image.isDefined, isTrue);
          final at = image.spaceVertices!;
          final from = prism.spaceVertices!;
          for (var i = 0; i < 8; i++) {
            close(at[i], map.apply(from[i]), 'corner $i');
          }
          expect(
            image.volume,
            closeTo(prism.volume! * math.pow(map.scale, 3), 1e-8),
          );
          // Every edge joins two corners of the image.
          for (final edge in built.whereType<Segment>()) {
            expect(edge.isDefined, isTrue);
            expect(
              at.any((v) => v.distanceTo(edge.point1.spacePosition!) < 1e-9),
              isTrue,
            );
          }
        }
        // The far end is a face whose corners are known to be in it.
        final end = FacePlane(id: 'end', solid: image, face: 1);
        for (final corner in corners) {
          expect(end.frame!.heightOf(corner.spacePosition!), closeTo(0, 1e-9));
        }
        undoAll(count);
      });

      test('the same again adds nothing', () {
        transform(name, pyramid);
        final count = c.objects.length;
        notifier.activate(tools[name]!());
        tap([pyramid]);
        if (name == 'translate') tap([centre]);
        final result = tap([name == 'translate' ? tip : centre]);
        expect(result, isA<ToolIgnored>());
        expect(c.objects.length, count);
      });
    });
  }

  // Stage 2 shipped without this, and the reader refused what the app
  // had saved: an image point of space has parents in no one plane.
  for (final name in tools.keys) {
    test('$name: the images of a pyramid, a prism and a sphere are read '
        'back from a saved document where they were', () {
      final built = [
        ...transform(name, pyramid),
        ...transform(name, prism),
        ...transform(name, ball),
      ];
      final decoded = decodeDocument(
        jsonDecode(
          jsonEncode(encodeDocument(c, viewport: const ViewportState())),
        ) as Map<String, dynamic>,
      ).construction;
      expect(decoded.objects.length, c.objects.length);
      for (final object in built) {
        final again = decoded.byId(object.id)!;
        expect(again.runtimeType, object.runtimeType);
        expect(again.isDefined, object.isDefined, reason: object.id);
        if (object is GeoPoint) {
          close((again as GeoPoint).spacePosition, object.spacePosition!);
        }
        if (object is GeoSolid) {
          expect((again as GeoSolid).volume, closeTo(object.volume!, 1e-9));
        }
      }
    });
  }

  test('a solid dilated by k has its volume times |k| cubed (fixture 4)', () {
    for (final (name, k) in [('dilate by 2', 2.0), ('dilate by -1/2', -0.5)]) {
      final image = transform(name, prism).whereType<Prism>().single;
      expect(
        image.volume,
        closeTo(prism.volume! * (k.abs() * k.abs() * k.abs()), 1e-9),
      );
      drag();
      expect(
        image.volume,
        closeTo(prism.volume! * (k.abs() * k.abs() * k.abs()), 1e-9),
      );
    }
  });

  test('an edge the source does not have is not given to the image', () {
    final count = c.objects.whereType<Segment>().length;
    DeleteObjectsCommand(['py-0-4']).apply(c);
    final built = transform('translate', pyramid);
    expect(built.whereType<Segment>(), hasLength(7));
    expect(c.objects.whereType<Segment>(), hasLength(count - 1 + 7));
  });

  test('two solids on one base plane share the plane of their image '
      'bases', () {
    container.read(selectionProvider.notifier).selectMany(['py', 'prism']);
    notifier.activate(tools['reflect in a point']!());
    final chip = container.read(toolProvider).tool! as TakesSelection;
    expect(chip.figureSize, 2);
    expect(chip.leftOut, 0);
    final before = c.objects.toSet();
    expect(tap([centre]), isA<ToolCommitted>());
    final built = c.objects.where((o) => !before.contains(o)).toList();
    expect(built.whereType<ImagePlane>(), hasLength(1));
    final solids = built.whereType<GeoPolyhedron>().toList();
    expect(solids, hasLength(2));
    expect(solids.every((s) => s.isDefined), isTrue);
    expect(container.read(selectionProvider), {for (final s in solids) s.id});
    expect(container.read(toolProvider).tool, isNull);
    container.read(commandStackProvider.notifier).undo();
    expect(c.objects.toSet(), before);
  });

  test('a figure of space: what has no image is counted, the rest is '
      'built', () {
    final note = added(
      ExpressionText(
        id: 'note',
        content: 'x',
        anchor: Vec2.zero,
        references: const [],
      ),
    );
    container.read(selectionProvider.notifier).selectMany([
      'ball',
      'wall',
      'apex',
      'py-0-4',
      note.id,
    ]);
    notifier.activate(tools['dilate by 2']!());
    final chip = container.read(toolProvider).tool! as TakesSelection;
    expect(chip.figureSize, 4);
    expect(chip.leftOut, 1);
    final before = c.objects.toSet();
    expect(tap([centre]), isA<ToolCommitted>());
    final built = c.objects.where((o) => !before.contains(o)).toList();
    expect(built.whereType<Sphere>(), hasLength(1));
    expect(built.whereType<ImagePlane>(), hasLength(1));
    expect(built.whereType<Segment>(), hasLength(1));
    expect(container.read(selectionProvider), hasLength(4));
  });

  group('the ground, and what a tap for a point may land on', () {
    test('a tap on the active plane\'s patch starts a point, and one on '
        'another plane takes the plane', () {
      notifier.activate(tools['translate']!());
      expect(tap([wall], plane: wall), isA<ToolAccepted>());
      final tool = container.read(toolProvider).tool! as TransformObjectTool;
      expect(tool.previewPositions, hasLength(1));
      expect(tool.previewObjectIds, isEmpty);
      notifier.activate(tools['translate']!());
      expect(tap([wall]), isA<ToolAccepted>());
      expect(
        (container.read(toolProvider).tool! as TransformObjectTool)
            .previewObjectIds,
        ['wall'],
      );
    });

    test('a tap in the face being worked in starts a point there, and '
        'the same solid by another face is taken', () {
      final face = FacePlane(id: 'face', solid: pyramid, face: 1);
      notifier.activate(tools['dilate by 2']!());
      expect(tap([pyramid], plane: face, face: 1), isA<ToolAccepted>());
      var tool = container.read(toolProvider).tool! as TransformObjectTool;
      expect(tool.previewPositions, hasLength(1));
      notifier.activate(tools['dilate by 2']!());
      expect(tap([pyramid], plane: face, face: 2), isA<ToolAccepted>());
      tool = container.read(toolProvider).tool! as TransformObjectTool;
      expect(tool.previewObjectIds, ['py']);
    });

    test('the centre may be a lifted point, an empty tap, a point on an '
        'edge of space; never a point behind a solid', () {
      notifier.activate(tools['reflect in a point']!());
      tap([ball]);
      final count = c.objects.length;
      final refused = tap([pyramid], face: 1);
      expect(refused, isA<ToolRefused>());
      expect(notifier.lastRefusal, ScopeRefusal.wantsPoint);
      expect(c.objects.length, count);
      expect(tap([prism, wall]), isA<ToolRefused>());
      // An empty tap: a new centre in the active plane, and the image.
      expect(tap([]), isA<ToolCommitted>());
      expect(c.objects.whereType<Sphere>(), hasLength(2));
      expect(
        c.objects.whereType<FreePoint>().last.position,
        const Vec2(-7, -7),
      );
    });

    test('an unplaced tap makes no point, and can still take a solid', () {
      notifier.activate(tools['translate']!());
      ToolResult unplaced(List<GeoObject> hits) => notifier.handleInput(
        ToolInput(
          Vec2.zero,
          hit: hits.firstOrNull,
          objects: c.objects,
          placed: false,
        ),
      );
      expect(unplaced([]), isA<ToolIgnored>());
      expect(notifier.lastRefusal, ScopeRefusal.planeEdgeOn);
      expect(container.read(toolProvider).tool!.hasPartialInput, isFalse);
      expect(unplaced([pyramid]), isA<ToolAccepted>());
      expect(unplaced([]), isA<ToolIgnored>());
      expect(unplaced([centre]), isA<ToolAccepted>());
      expect(unplaced([tip]), isA<ToolCommitted>());
    });
  });

  group('what is drawn in a plane', () {
    late CircleCenterPoint circle;
    setUp(() {
      circle = added(
        CircleCenterPoint(id: 'circle', center: square[0], onCircle: square[1]),
      );
    });

    test('an angle drawn in a plane is one of them: it is measured '
        'anticlockwise there and has no sense over points of space', () {
      // Reflex as drawn: from the second corner round to the fourth.
      final angle = added(
        VertexAngle(
          id: 'angle',
          arm1: square[3],
          vertex: square[0],
          arm2: square[1],
        ),
      );
      expect(angle.measure, closeTo(3 * math.pi / 2, 1e-12));
      // In its plane: imaged, and still reflex.
      notifier.activate(tools['reflect in a point']!());
      tap([angle]);
      expect(tap([point('p', -2, -2)]), isA<ToolCommitted>());
      final image = c.objects.whereType<VertexAngle>().last;
      expect(image, isNot(same(angle)));
      expect(image.measure, closeTo(3 * math.pi / 2, 1e-12));
      // Out of it: refused, where it would have been drawn as 90°.
      notifier.activate(tools['reflect in a point']!());
      tap([angle]);
      final count = c.objects.length;
      expect(tap([apex]), isA<ToolRefused>());
      expect(notifier.lastRefusal, ScopeRefusal.staysInPlane);
      expect(c.objects.length, count);
    });

    test('nor by a centre lifted over its own plane', () {
      notifier.activate(tools['dilate by 2']!());
      tap([circle]);
      final count = c.objects.length;
      expect(tap([apex]), isA<ToolRefused>());
      expect(notifier.lastRefusal, ScopeRefusal.staysInPlane);
      expect(c.objects.length, count);
    });

    test('is transformed in its plane as before', () {
      final inPlane = point('p', -2, -2);
      notifier.activate(tools['dilate by 2']!());
      tap([circle]);
      final before = c.objects.toSet();
      expect(tap([inPlane]), isA<ToolCommitted>());
      final built = c.objects.where((o) => !before.contains(o)).toList();
      final image = built.whereType<CircleCenterPoint>().single;
      expect(image.circle!.radius, closeTo(4, 1e-12));
      expect(built, hasLength(3));
    });

    test('is not carried out of it: refused with the reason, in 2D too, '
        'and the circle is still held', () {
      for (final space in [true, false]) {
        container.read(spaceViewProvider.notifier).set(space);
        notifier.activate(tools['dilate by 2']!());
        tap([circle]);
        final count = c.objects.length;
        // A centre placed in another plane is on another sheet.
        final onWall = added(
          FreePoint(id: 'w$space', position: const Vec2(1, 1), plane: wall),
        );
        expect(tap([onWall]), isA<ToolRefused>());
        expect(notifier.lastRefusal, ScopeRefusal.staysInPlane);
        expect(c.objects.length, count + 1);
        expect(container.read(toolProvider).tool!.hasPartialInput, isTrue);
        // A centre in its own plane is still taken.
        expect(tap([square[space ? 2 : 3]]), isA<ToolCommitted>());
      }
    });

    test('in a figure it is left behind, and the rest is built', () {
      final onWall = added(
        FreePoint(id: 'w', position: const Vec2(1, 1), plane: wall),
      );
      container.read(selectionProvider.notifier).selectMany(['circle', 'ball']);
      notifier.activate(tools['reflect in a point']!());
      final before = c.objects.toSet();
      expect(tap([onWall]), isA<ToolCommitted>());
      final built = c.objects.where((o) => !before.contains(o)).toList();
      expect(built.whereType<Sphere>(), hasLength(1));
      expect(built.whereType<CircleCenterPoint>(), isEmpty);
    });
  });

  test('a reflection in a line and a rotation stay tools of the active '
      'plane', () {
    expect(
      TransformObjectTool.reflectAboutLine(newId: newId).scope,
      ToolScope.plane,
    );
    expect(
      TransformObjectTool.rotate(newId: newId, angle: 1).scope,
      ToolScope.plane,
    );
    for (final make in tools.values) {
      expect(make().scope, ToolScope.space);
    }
    notifier.activate(TransformObjectTool.rotate(newId: newId, angle: 1));
    expect(tap([apex]), isA<ToolIgnored>());
    expect(notifier.lastRefusal, ScopeRefusal.notInPlane);
  });
}

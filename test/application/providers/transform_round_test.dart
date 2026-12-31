// Intent 026, stage 5: what is drawn in a plane is carried out of it into
// the image of the plane, and a cone or a cylinder stands on the image of
// its circle. Through the notifier and the command stack.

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
import 'package:regula/domain/construction/objects/angle_bisector_line.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/compass_circle.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/diameter_circle.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/five_point_conic.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/perpendicular_bisector_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/tangent_line.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/conic_matrix.dart';
import 'package:regula/domain/projective/proj_point.dart';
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

  // Five points of the base plane to draw on, in general position.
  late List<FreePoint> p;
  // What the maps are read from, all of it off the base plane.
  late FreePoint centre;
  late FreePoint tail;
  late FreePoint head;
  late ThreePointPlane mirror;
  late LineThroughTwoPoints askew;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    c = container.read(constructionProvider).construction;
    notifier = container.read(toolProvider.notifier);
    nextId = 0;
    p = [
      point('p0', 0, 0),
      point('p1', 2, 0.5),
      point('p2', 1.5, 2),
      point('p3', -0.5, 1.5),
      point('p4', -1, -0.75),
    ];
    centre = point('centre', 4, 1, 2);
    tail = point('tail', 6, 0);
    head = point('head', 7, 1, 3);
    mirror = added(
      ThreePointPlane(
        id: 'mirror',
        point1: point('m1', 3, -2, 0),
        point2: point('m2', 4, 3, 0.5),
        point3: point('m3', 3.5, 0, 4),
      ),
    );
    askew = added(
      LineThroughTwoPoints(
        id: 'askew',
        point1: point('s1', -3, 1, 0.5),
        point2: point('s2', 3, 5, 2),
      ),
    );
  });

  ToolResult tap(List<GeoObject> hits) => notifier.handleInput(
    ToolInput(
      const Vec2(-9, -9),
      hit: hits.firstOrNull,
      extraHits: hits.skip(1).toList(),
      objects: c.objects,
    ),
  );

  const turn = 0.8;

  // Each map of space: its tool, the taps that finish it, and the map.
  final maps =
      <
        String,
        ({
          TransformObjectTool Function() tool,
          List<GeoObject> Function() taps,
          SpaceTransform Function() map,
          double scale,
        })
      >{
        'translate': (
          tool: () => TransformObjectTool.translate(newId: newId),
          taps: () => [tail, head],
          map: () => SpaceTransform.translation(
            head.spacePosition! - tail.spacePosition!,
          ),
          scale: 1,
        ),
        'reflect in a point': (
          tool: () => TransformObjectTool.reflectAboutPoint(newId: newId),
          taps: () => [centre],
          map: () => SpaceTransform.pointReflection(centre.spacePosition!),
          scale: 1,
        ),
        'dilate by 2': (
          tool: () => TransformObjectTool.dilate(newId: newId, ratio: 2),
          taps: () => [centre],
          map: () => SpaceTransform.homothety(centre.spacePosition!, 2),
          scale: 2,
        ),
        'dilate by -1/2': (
          tool: () => TransformObjectTool.dilate(newId: newId, ratio: -0.5),
          taps: () => [centre],
          map: () => SpaceTransform.homothety(centre.spacePosition!, -0.5),
          scale: 0.5,
        ),
        'reflect in a plane': (
          tool: () => TransformObjectTool.reflectInPlane(newId: newId),
          taps: () => [mirror],
          map: () => SpaceTransform.reflection(
            mirror.frame!.origin,
            mirror.frame!.normal,
          ),
          scale: 1,
        ),
        'rotate about a line': (
          tool: () =>
              TransformObjectTool.rotateAboutLine(newId: newId, angle: turn),
          taps: () => [askew],
          map: () => SpaceTransform.rotation(
            askew.spaceLine!.anchor!,
            askew.spaceLine!.direction.normalizedOrNull!,
            turn,
          ),
          scale: 1,
        ),
      };

  /// What the transform [name] of [source] adds.
  List<GeoObject> transform(String name, GeoObject source) {
    final map = maps[name]!;
    notifier.activate(map.tool());
    final before = c.objects.toSet();
    expect(tap([source]), isA<ToolAccepted>(), reason: name);
    final taps = map.taps();
    for (final (i, hit) in taps.indexed) {
      expect(
        tap([hit]),
        i == taps.length - 1 ? isA<ToolCommitted>() : isA<ToolAccepted>(),
        reason: name,
      );
    }
    return c.objects.where((o) => !before.contains(o)).toList();
  }

  /// The same for a selection: the figure, then the taps.
  List<GeoObject> transformFigure(String name, List<GeoObject> figure) {
    final map = maps[name]!;
    container.read(selectionProvider.notifier).selectMany([
      for (final object in figure) object.id,
    ]);
    notifier.activate(map.tool());
    final before = c.objects.toSet();
    final taps = map.taps();
    for (final (i, hit) in taps.indexed) {
      expect(
        tap([hit]),
        i == taps.length - 1 ? isA<ToolCommitted>() : isA<ToolAccepted>(),
        reason: name,
      );
    }
    container.read(selectionProvider.notifier).clear();
    return c.objects.where((o) => !before.contains(o)).toList();
  }

  void close(Vec3? actual, Vec3 expected, [String? reason]) {
    expect(actual, isNotNull, reason: reason);
    expect(actual!.distanceTo(expected), lessThan(1e-8), reason: reason);
  }

  /// A real conic's equation at [at], the matrix scaled to unit size.
  double valueAt(ConicMatrix conic, Vec2 at) =>
      conic.normalized.evaluate(ProjPoint.real(at.x, at.y)).re;

  /// A point of [object]'s sheet, where it is in space.
  Vec3 lifted(GeoObject object, Vec2 at) => object.sheet.frame!.lift(at);

  void drag() {
    c.moveFreePoint('p1', const Vec2(2.5, 0.25));
    c.moveFreePoint('p3', const Vec2(-0.75, 2));
    c.moveFreePoint('centre', const Vec2(4.5, 0.5));
    c.setPointHeight('head', 2);
    c.moveFreePoint('m2', const Vec2(5, 3));
    c.setPointHeight('s1', 1.5);
  }

  /// [image] is [source] carried by [map]: a carrier with the centre and
  /// the radius carried, and the same turn of it drawn; a line through
  /// the images of two of its points.
  void expectCarried(
    GeoObject image,
    GeoObject source,
    SpaceTransform map,
    double scale,
    String reason,
  ) {
    expect(image.isDefined, isTrue, reason: reason);
    expect(image.runtimeType, source.runtimeType, reason: reason);
    expect(image.sheet.plane, isA<ImagePlane>(), reason: reason);
    switch ((image, source)) {
      case (final GeoCircle a, final GeoCircle b) when b.circle != null:
        close(
          lifted(a, a.circle!.center),
          map.apply(lifted(b, b.circle!.center)),
          reason,
        );
        expect(
          a.circle!.radius,
          closeTo(b.circle!.radius * scale, 1e-8),
          reason: reason,
        );
        // The frame is carried with the figure, so an arc starts at the
        // same angle and sweeps the same way, under a mirror too.
        final extent = b.angularExtent;
        if (extent != null) {
          expect(a.angularExtent!.$1, closeTo(extent.$1, 1e-8), reason: reason);
          expect(a.angularExtent!.$2, closeTo(extent.$2, 1e-8), reason: reason);
        }
      case (final GeoCircle a, final GeoCircle b):
        // A conic: the images of five of its points are on the image.
        final from = (b as FivePointConic).points;
        final conic = a.worldConic!;
        for (final point in from) {
          final at = a.sheet.frame!.pull(map.apply(point.spacePosition!));
          expect(valueAt(conic, at).abs(), lessThan(1e-7), reason: reason);
        }
      case (final GeoLine a, final GeoLine b):
        for (final t in [0.0, 1.5]) {
          final on = a.sheet.frame!.pull(
            map.apply(lifted(b, b.line!.pointAt(t))),
          );
          expect(a.line!.distanceTo(on), lessThan(1e-8), reason: reason);
        }
      case (final VertexAngle a, final VertexAngle b):
        expect(a.spaceAngle, isNull, reason: '$reason: read in a plane');
        expect(a.measure, closeTo(b.measure!, 1e-8), reason: reason);
      default:
        fail('$reason: nothing to compare');
    }
  }

  // What is drawn in the base plane, kind by kind. The last three rest on
  // another curve, and are imaged with it in a figure.
  Map<String, List<GeoObject> Function()> drawn() => {
    'a circle by centre and point': () => [
      added(CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1])),
    ],
    'a circle on a diameter': () => [
      added(DiameterCircle(id: 'k', point1: p[0], point2: p[1])),
    ],
    'a compass circle': () => [
      added(
        CompassCircle(
          id: 'k',
          radiusPoint1: p[0],
          radiusPoint2: p[1],
          center: p[2],
        ),
      ),
    ],
    'a circle through three points': () => [
      added(
        ThreePointCircle(id: 'k', point1: p[0], point2: p[1], point3: p[2]),
      ),
    ],
    'a circle of a fixed radius': () => [
      added(FixedRadiusCircle(id: 'k', center: p[1], radius: 1.25)),
    ],
    'an arc': () => [added(Arc(id: 'k', start: p[0], via: p[1], end: p[2]))],
    'a sector': () => [
      added(Sector(id: 'k', center: p[0], start: p[1], end: p[2])),
    ],
    'a conic through five points': () => [
      added(FivePointConic(id: 'k', points: p)),
    ],
    'a perpendicular bisector': () => [
      added(PerpendicularBisectorLine(id: 'k', point1: p[0], point2: p[1])),
    ],
    'an angle bisector': () => [
      added(AngleBisectorLine(id: 'k', arm1: p[1], vertex: p[0], arm2: p[2])),
    ],
    'a reflex angle': () => [
      added(VertexAngle(id: 'k', arm1: p[2], vertex: p[0], arm2: p[1])),
    ],
    'a perpendicular, with its line': () {
      final line = added(Segment(id: 'ref', point1: p[0], point2: p[1]));
      return [
        added(PerpendicularLine(id: 'k', through: p[2], reference: line)),
        line,
      ];
    },
    'a tangent, with its circle': () {
      // Through a point the drag leaves alone, so that the tangent's
      // point stays outside the circle.
      final circle = added(
        CircleCenterPoint(id: 'ref', center: p[0], onCircle: p[4]),
      );
      return [
        added(TangentLine(id: 'k', point: p[2], circle: circle, branch: 1)),
        circle,
      ];
    },
  };

  for (final name in maps.keys) {
    group(name, () {
      for (final kind in drawn().keys) {
        test('$kind is carried into the image of its plane, and follows '
            'a drag', () {
          final figure = drawn()[kind]!();
          final source = figure.first;
          if (source is VertexAngle) {
            expect(source.measure, greaterThan(math.pi));
          }
          final built = figure.length == 1
              ? transform(name, source)
              : transformFigure(name, figure);
          final image = built
              .where((o) => o.runtimeType == source.runtimeType)
              .last;
          // One hidden plane for the sheet, and what reads the image
          // points in it is scaffolding.
          final plane = built.whereType<ImagePlane>().single;
          expect(plane.attributes.visible, isFalse);
          expect(plane.source, isNull);
          expect(image.sheet.plane, same(plane));
          expect(built.whereType<ChartPoint>(), isNotEmpty);
          for (final adapter in built.whereType<ChartPoint>()) {
            expect(adapter.isInternal, isTrue);
            expect(adapter.isDefined, isTrue);
          }
          final map = maps[name]!;
          expectCarried(image, source, map.map(), map.scale, '$name, $kind');
          drag();
          expectCarried(
            image,
            source,
            map.map(),
            map.scale,
            '$name, $kind, dragged',
          );
        });
      }

      test('the same again adds nothing, and one undo takes all of it '
          'back', () {
        final circle = added(
          CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1]),
        );
        final before = c.objects.toSet();
        final built = transform(name, circle);
        expect(built, isNotEmpty);
        final count = c.objects.length;
        final map = maps[name]!;
        notifier.activate(map.tool());
        tap([circle]);
        final taps = map.taps();
        for (final hit in taps.take(taps.length - 1)) {
          tap([hit]);
        }
        expect(tap([taps.last]), isA<ToolIgnored>());
        expect(c.objects.length, count);
        container.read(commandStackProvider.notifier).undo();
        expect(c.objects.toSet(), before);
      });

      test('a cone and a cylinder stand on the image of their circle', () {
        final circle = added(
          CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1]),
        );
        final apex = point('apex', 0.5, 0.25, 3);
        final cone = added(Cone(id: 'cone', base: circle, apex: apex));
        final cylinder = added(Cylinder(id: 'can', base: circle, top: apex));
        final end = added(
          FacePlane(id: 'end', solid: cylinder, face: Cylinder.farEnd),
        );
        final rim = added(SolidEndCircle(id: 'rim', plane: end));
        final map = maps[name]!;

        final builtCone = transform(name, cone);
        final imageCone = builtCone.whereType<Cone>().single;
        // The circle came with it, to be seen, as a pyramid's corners do.
        final imageCircle = builtCone.whereType<CircleCenterPoint>().single;
        expect(imageCircle.attributes.visible, isTrue);
        expect(imageCone.base, same(imageCircle));

        final builtCan = transform(name, cylinder);
        final imageCan = builtCan.whereType<Cylinder>().single;
        // On the circle that is there, with a far end of its own.
        expect(imageCan.base, same(imageCircle));
        expect(builtCan.whereType<CircleCenterPoint>(), isEmpty);
        final imageRim = builtCan.whereType<SolidEndCircle>().single;
        expect(imageRim.plane.solid, same(imageCan));

        final cube = map.scale * map.scale * map.scale;
        for (final again in [false, true]) {
          if (again) drag();
          final carried = map.map();
          for (final (GeoSolid image, GeoSolid source) in [
            (imageCone, cone),
            (imageCan, cylinder),
          ]) {
            expect(image.isDefined, isTrue, reason: source.id);
            expect(
              image.volume,
              closeTo(source.volume! * cube, 1e-7),
              reason: source.id,
            );
            close(
              image.spaceCentre,
              carried.apply(source.spaceCentre!),
              source.id,
            );
          }
          expect(imageRim.isDefined, isTrue);
          expect(
            imageRim.circle!.radius,
            closeTo(rim.circle!.radius * map.scale, 1e-8),
          );
        }
      });

      test('a section of the image is the image of the section', () {
        final circle = added(
          CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1]),
        );
        final apex = point('apex', 0.5, 0.25, 3);
        final cone = added(Cone(id: 'cone', base: circle, apex: apex));
        final cut = added(
          ThreePointPlane(
            id: 'cut',
            point1: point('c1', -3, 0, 1),
            point2: point('c2', 3, 0, 1.5),
            point3: point('c3', 0, 3, 1.25),
          ),
        );
        final section = added(RoundSection(id: 'sec', solid: cone, plane: cut));
        expect(section.conic, isNotNull);
        final imageCone = transform(name, cone).whereType<Cone>().single;
        final imageCut = transform(name, cut).whereType<ImagePlane>().single;
        final image = added(
          RoundSection(id: 'sec2', solid: imageCone, plane: imageCut),
        );
        expect(image.conic, isNotNull);
        // Both planes carry coordinates that correspond, times the scale.
        final scale = maps[name]!.scale;
        final from = section.worldConic!;
        final to = image.worldConic!;
        final ratios = [
          for (final at in [
            const Vec2(0.3, 0.2),
            const Vec2(-1, 0.5),
            const Vec2(2, -1),
          ])
            valueAt(to, at * scale) / valueAt(from, at),
        ];
        expect(ratios[1], closeTo(ratios[0], 1e-6 * ratios[0].abs()));
        expect(ratios[2], closeTo(ratios[0], 1e-6 * ratios[0].abs()));
      });
    });
  }

  test('a circle in a plane of space goes to the image of that plane', () {
    final wall = added(
      ThreePointPlane(
        id: 'wall',
        point1: p[0],
        point2: p[1],
        point3: point('w', 1, 1, 3),
      ),
    );
    final a = added(
      FreePoint(id: 'a', position: const Vec2(0.5, 0.5), plane: wall),
    );
    final b = added(
      FreePoint(id: 'b', position: const Vec2(1.5, 1), plane: wall),
    );
    final circle = added(CircleCenterPoint(id: 'k', center: a, onCircle: b));
    expect(circle.sheet.plane, same(wall));
    final built = transform('rotate about a line', circle);
    final image = built.whereType<CircleCenterPoint>().single;
    final plane = built.whereType<ImagePlane>().single;
    expect(plane.source, same(wall));
    final map = maps['rotate about a line']!.map();
    close(
      lifted(image, image.circle!.center),
      map.apply(lifted(circle, circle.circle!.center)),
    );
    expect(image.circle!.radius, closeTo(circle.circle!.radius, 1e-9));
  });

  test('a point of the circle lifted off its plane: the source and the '
      'image are both gone, and both come back', () {
    final circle = added(
      CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1]),
    );
    final image = transform(
      'reflect in a plane',
      circle,
    ).whereType<CircleCenterPoint>().single;
    c.setPointHeight('p1', 1);
    expect(circle.isDefined, isFalse);
    expect(image.isDefined, isFalse);
    c.setPointHeight('p1', 0);
    expect(circle.isDefined, isTrue);
    expect(image.isDefined, isTrue);
  });

  test('a figure with a circle, its centre and a polygon: all of it, on '
      'one image plane', () {
    final circle = added(
      CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1]),
    );
    final second = added(
      ThreePointCircle(id: 'k2', point1: p[2], point2: p[3], point3: p[4]),
    );
    final side = added(Segment(id: 'side', point1: p[0], point2: p[1]));
    final built = transformFigure('reflect in a point', [
      circle,
      second,
      side,
      p[0],
    ]);
    expect(built.whereType<ImagePlane>(), hasLength(1));
    expect(built.whereType<CircleCenterPoint>(), hasLength(1));
    expect(built.whereType<ThreePointCircle>(), hasLength(1));
    expect(built.whereType<Segment>(), hasLength(1));
    // One adapter per point, shared by whatever reads it.
    expect(built.whereType<ChartPoint>(), hasLength(5));
  });

  test('the image is read back from a saved document', () {
    final circle = added(
      CircleCenterPoint(id: 'k', center: p[0], onCircle: p[1]),
    );
    final apex = point('apex', 0.5, 0.25, 3);
    final cylinder = added(Cylinder(id: 'can', base: circle, top: apex));
    final end = added(
      FacePlane(id: 'end', solid: cylinder, face: Cylinder.farEnd),
    );
    added(SolidEndCircle(id: 'rim', plane: end));
    final built = [for (final name in maps.keys) ...transform(name, cylinder)];
    final decoded = decodeDocument(
      jsonDecode(jsonEncode(encodeDocument(c, viewport: const ViewportState())))
          as Map<String, dynamic>,
    ).construction;
    expect(decoded.objects.length, c.objects.length);
    for (final object in built) {
      final again = decoded.byId(object.id)!;
      expect(again.runtimeType, object.runtimeType);
      expect(again.isDefined, object.isDefined, reason: object.id);
      if (object is GeoSolid) {
        expect((again as GeoSolid).volume, closeTo(object.volume!, 1e-9));
      }
    }
  });
}

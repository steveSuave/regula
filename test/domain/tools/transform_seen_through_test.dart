// Intent 026, requirement 1: a tap on a solid, a sphere or a plane with a
// transform of the active plane never starts a point behind it. The active plane's scope
// says what it passed over, and the tool refuses.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/plane_target.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_object_tool.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  late FreePoint a;
  late FreePoint b;
  late FreePoint d;
  late FreePoint o;
  late Segment ab;
  late Pyramid pyramid;
  late Sphere ball;
  late Cone cone;
  late ThreePointPlane wall;
  late Polygon tilted;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  void build(Construction construction) {
    c = construction;
    a = added(FreePoint(id: 'a', position: Vec2.zero));
    b = added(FreePoint(id: 'b', position: const Vec2(4, 0)));
    d = added(FreePoint(id: 'd', position: const Vec2(0, 4)));
    o = added(FreePoint(id: 'o', position: const Vec2(1, 1), height: 3));
    ab = added(Segment(id: 'ab', point1: a, point2: b));
    pyramid = added(Pyramid(id: 'py', base: [a, b, d], apex: o));
    ball = added(Sphere(id: 'ball', centre: a, through: b));
    final circle = added(FixedRadiusCircle(id: 'circle', center: a, radius: 2));
    cone = added(Cone(id: 'cone', base: circle, apex: o));
    wall = added(ThreePointPlane(id: 'wall', point1: a, point2: b, point3: o));
    tilted = added(Polygon(id: 'tilted', vertices: [a, b, o]));
  }

  ToolInput tap(List<GeoObject> hits, {int? face, GeoPlane? plane}) =>
      ToolInput(
        const Vec2(1, 0.5),
        hit: hits.firstOrNull,
        extraHits: hits.skip(1).toList(),
        objects: c.objects,
        plane: plane,
        faceUnder: (_) => face,
      );

  setUp(() {
    ids = 0;
    build(Construction());
  });

  group('the ground rule', () {
    test('the active plane is ground, another plane is not', () {
      expect(isGroundUnder(wall, tap([wall], plane: wall)), isTrue);
      expect(isGroundUnder(wall, tap([wall])), isFalse);
    });

    test('a solid is ground only by the face that is the active plane', () {
      final face = FacePlane(id: 'f1', solid: pyramid, face: 1);
      expect(
        isGroundUnder(pyramid, tap([pyramid], face: 1, plane: face)),
        isTrue,
      );
      expect(
        isGroundUnder(pyramid, tap([pyramid], face: 2, plane: face)),
        isFalse,
      );
      expect(isGroundUnder(pyramid, tap([pyramid], face: 1)), isFalse);
      expect(isGroundUnder(pyramid, tap([pyramid])), isFalse);
    });

    test('a cone is ground by its base while its circle\'s sheet is the '
        'active one', () {
      expect(isGroundUnder(cone, tap([cone], face: 0)), isTrue);
      expect(isGroundUnder(cone, tap([cone], face: 0, plane: wall)), isFalse);
      expect(isGroundUnder(cone, tap([cone])), isFalse);
    });

    test('a sphere is never ground', () {
      expect(isGroundUnder(ball, tap([ball])), isFalse);
    });
  });

  group('what the scope says it passed over', () {
    // Any tool of the plane. The Point tool is not one to ask about a
    // sphere: it is handed it, to put a point on (intent 022).
    final tool = _PlanarTool();

    GeoObject? seenThrough(ToolInput input) =>
        PlaneScope().adapt(input, tool, newId).input?.seenThrough;

    test('a solid, a sphere, a plane and a region of space', () {
      expect(seenThrough(tap([pyramid], face: 1)), same(pyramid));
      expect(seenThrough(tap([ball])), same(ball));
      expect(seenThrough(tap([wall])), same(wall));
      expect(seenThrough(tap([tilted])), same(tilted));
    });

    test('the best-ranked one, when the tap is on several', () {
      expect(seenThrough(tap([ball, pyramid, wall])), same(ball));
    });

    test('the Point tool is handed a sphere, and is not said to have '
        'passed over it', () {
      final input = PlaneScope()
          .adapt(tap([ball, pyramid]), PointTool(newId: newId), newId)
          .input!;
      expect(input.hits, [ball]);
      expect(input.seenThrough, isNull);
    });

    test('nothing for ground, and what is behind ground is not tapped', () {
      expect(seenThrough(tap([wall], plane: wall)), isNull);
      final face = FacePlane(id: 'f1', solid: pyramid, face: 1);
      expect(seenThrough(tap([pyramid], face: 1, plane: face)), isNull);
      expect(seenThrough(tap([])), isNull);
    });

    test('nothing when something the tool is handed is on top', () {
      final input = PlaneScope().adapt(tap([ab, pyramid]), tool, newId).input!;
      expect(input.seenThrough, isNull);
      expect(input.hits, [ab]);
    });

    test('a solid on top of a line: said, and the line is still handed '
        'over', () {
      final input = PlaneScope().adapt(tap([pyramid, ab]), tool, newId).input!;
      expect(input.seenThrough, same(pyramid));
      expect(input.hits, [ab]);
    });
  });

  group('the transform tools', () {
    // The two that are maps of one plane. The other three take a solid
    // since stage 2: see transform_space_test.dart.
    final tools = <String, TransformObjectTool Function()>{
      'reflect in a line': () =>
          TransformObjectTool.reflectAboutLine(newId: newId),
      'rotate': () => TransformObjectTool.rotate(newId: newId, angle: 1),
    };

    ToolResult through(TransformObjectTool tool, ToolInput input) =>
        tool.onInput(PlaneScope().adapt(input, tool, newId).input!);

    for (final MapEntry(key: name, value: make) in tools.entries) {
      test('$name: a tap on a solid, a sphere or a plane is refused, and '
          'nothing is collected', () {
        final tool = make();
        // A part of a solid is a solid (intent 021).
        final part = PolyhedronPart(
          id: 'part',
          solid: pyramid,
          plane: wall,
          side: 1,
        );
        for (final input in [
          tap([pyramid], face: 1),
          tap([part], face: 1),
          tap([ball]),
          tap([wall]),
          tap([tilted]),
        ]) {
          final result = through(tool, input);
          expect(result, isA<ToolRefused>());
          // Each names its twin in space (requirement 11).
          expect(
            (result as ToolRefused).reason,
            tool.transform == ObjectTransform.rotate
                ? ScopeRefusal.rotateInPlane
                : ScopeRefusal.transformInPlane,
          );
          expect(tool.hasPartialInput, isFalse);
        }
      });

      test('$name: the parameter taps are refused there too', () {
        final tool = make();
        expect(through(tool, tap([a])), isA<ToolAccepted>());
        expect(through(tool, tap([ball])), isA<ToolRefused>());
        expect(tool.previewPositions, isEmpty, reason: 'no point behind it');
      });

      test('$name: an empty tap, the active plane and the face being '
          'worked in still start a point', () {
        expect(through(make(), tap([])), isA<ToolAccepted>());
        expect(through(make(), tap([wall], plane: wall)), isA<ToolAccepted>());
        final face = FacePlane(id: 'f1', solid: pyramid, face: 1);
        final tool = make();
        expect(
          through(tool, tap([pyramid], face: 1, plane: face)),
          isA<ToolAccepted>(),
        );
        expect(tool.previewPositions, hasLength(1));
      });

      test('$name: an edge under the tap is taken, whatever solid is '
          'around it', () {
        final tool = make();
        expect(through(tool, tap([pyramid, ab])), isA<ToolAccepted>());
        expect(tool.previewObjectIds, ['ab']);
      });
    }
  });

  group('through the notifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
      build(container.read(constructionProvider).construction);
    });

    ToolNotifier notifier() => container.read(toolProvider.notifier);

    for (final space in [true, false]) {
      test('the refusal is said, ${space ? 'in 3D' : 'in 2D'}, and nothing '
          'is added', () {
        container.read(spaceViewProvider.notifier).set(space);
        notifier().activate(TransformObjectTool.rotate(newId: newId, angle: 1));
        final before = c.objects.length;
        final result = notifier().handleInput(tap([pyramid], face: 1));
        expect(result, isA<ToolRefused>());
        expect(notifier().lastRefusal, ScopeRefusal.rotateInPlane);
        expect(c.objects.length, before);
        expect(container.read(toolProvider).tool!.hasPartialInput, isFalse);
        notifier().handleInput(tap([a]));
        expect(notifier().lastRefusal, isNull);
      });
    }
  });
}

/// A tool of the active plane that does nothing: what the scope decides
/// for it is what it decides for every tool that predates space.
class _PlanarTool implements Tool {
  @override
  bool get hasPartialInput => false;

  @override
  ToolResult onInput(ToolInput input) => const ToolIgnored();

  @override
  void reset() {}
}

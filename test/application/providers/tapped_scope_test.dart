// Intent 010: the tools that act on an existing object and build nothing
// (Hide, Show/Hide, Delete, Name Points, Copy Style) act on what the tap
// hit, whatever plane is active and however it is seen. Asked of the tool
// notifier, because the active plane's say (`PlaneScope`) is between the
// canvas and the tool.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/copy_style_tool.dart';
import 'package:regula/domain/tools/delete_tool.dart';
import 'package:regula/domain/tools/name_points_tool.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/visibility_tool.dart';

void main() {
  late ProviderContainer container;
  late Construction c;
  late GeoPlane face;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    c = container.read(constructionProvider).construction;
    final a = FreePoint(id: 'a', position: Vec2.zero);
    final b = FreePoint(id: 'b', position: const Vec2(4, 0));
    final d = FreePoint(id: 'd', position: const Vec2(0, 4));
    final o = FreePoint(id: 'o', position: const Vec2(1, 1), height: 3);
    final p = FreePoint(id: 'p', position: const Vec2(4, 0), height: 3);
    final q = FreePoint(id: 'q', position: const Vec2(0, 4), height: 3);
    face = ThreePointPlane(id: 'face', point1: a, point2: b, point3: o);
    for (final object in <GeoObject>[
      a, b, d, o, p, q, //
      Segment(id: 'ab', point1: a, point2: b),
      Segment(id: 'oa', point1: o, point2: a),
      Polygon(id: 'flat', vertices: [a, b, d]),
      Polygon(id: 'lifted', vertices: [o, p, q]),
      Sphere(id: 'sphere', centre: a, through: b),
      Pyramid(id: 'pyramid', base: [a, b, d], apex: o),
      face,
    ]) {
      c.add(object);
    }
  });

  ToolNotifier notifier() => container.read(toolProvider.notifier);
  bool canUndo() => container.read(commandStackProvider).canUndo;
  void undo() => container.read(commandStackProvider.notifier).undo();
  GeoObject at(String id) => c.byId(id)!;

  ToolInput over(List<String> ids, {GeoPlane? plane, bool placed = true}) =>
      ToolInput(
        Vec2.zero,
        hit: ids.isEmpty ? null : at(ids.first),
        extraHits: [for (final id in ids.skip(1)) at(id)],
        objects: c.objects,
        plane: plane,
        placed: placed,
      );

  /// Every object's state that these tools can change, by id.
  Map<String, Object> state() => {
    for (final object in c.objects) object.id: object.attributes,
  };

  // Each tap: what is under it, and the plane it is made in.
  final taps = <String, ToolInput Function()>{
    'a sphere': () => over(['sphere']),
    'a pyramid': () => over(['pyramid']),
    'a plane': () => over(['face']),
    'the active plane': () => over(['face'], plane: face),
    'a segment to a lifted point': () => over(['oa']),
    'a lifted point': () => over(['o']),
    'an object only in the active plane by construction': () =>
        over(['ab'], plane: face),
    'a flat object, the plane edge-on': () => over(['ab'], placed: false),
    'a lifted polygon in front of a flat one': () => over(['lifted', 'flat']),
  };

  for (final MapEntry(key: what, value: tap) in taps.entries) {
    group(what, () {
      test('Hide hides it, and it alone, in one undo step', () {
        final before = state();
        final input = tap();
        final id = input.hit!.id;
        notifier().activate(VisibilityTool.hide());
        expect(notifier().handleInput(input), isA<ToolCommitted>());
        expect(notifier().lastRefusal, isNull);
        expect(at(id).attributes.visible, isFalse);
        expect(state()..remove(id), {...before}..remove(id));
        undo();
        expect(state(), before);
        expect(canUndo(), isFalse);
      });

      test('Show/Hide hides it and brings it back', () {
        final before = state();
        final input = tap();
        notifier().activate(VisibilityTool.showHide());
        notifier().handleInput(input);
        expect(input.hit!.attributes.visible, isFalse);
        notifier().handleInput(input);
        expect(state(), before);
      });

      test('Delete deletes it and what depends on it, in one undo step', () {
        final before = state();
        final input = tap();
        final id = input.hit!.id;
        final doomed = {id, ...c.transitiveDependentsOf(id)};
        notifier().activate(const DeleteTool());
        expect(notifier().handleInput(input), isA<ToolCommitted>());
        expect(notifier().lastRefusal, isNull);
        expect(state().keys.toSet(), before.keys.toSet().difference(doomed));
        undo();
        expect(state(), before);
        expect(canUndo(), isFalse);
      });
    });
  }

  group('Name Points', () {
    final points = <String, ToolInput Function()>{
      'a lifted point': () => over(['o']),
      'a point only in the active plane by construction': () =>
          over(['a'], plane: face),
      'a flat point, the plane edge-on': () => over(['a'], placed: false),
    };
    for (final MapEntry(key: what, value: tap) in points.entries) {
      test('names $what, in one undo step', () {
        final before = state();
        final input = tap();
        notifier().activate(NamePointsTool.alphabet());
        expect(notifier().handleInput(input), isA<ToolCommitted>());
        expect(at(input.hit!.id).attributes.name, 'A');
        undo();
        expect(state(), before);
        expect(canUndo(), isFalse);
      });
    }

    test('ignores what is no point, and says nothing', () {
      final before = state();
      notifier().activate(NamePointsTool.alphabet());
      for (final id in ['oa', 'sphere', 'face', 'lifted']) {
        expect(notifier().handleInput(over([id])), isA<ToolIgnored>());
        expect(notifier().lastRefusal, isNull);
      }
      expect(state(), before);
      expect(canUndo(), isFalse);
    });
  });

  test('an empty tap with the plane edge-on changes nothing and says '
      'nothing', () {
    for (final tool in <Tool>[
      VisibilityTool.hide(),
      VisibilityTool.showHide(),
      const DeleteTool(),
      NamePointsTool.alphabet(),
      CopyStyleTool(at('ab')),
    ]) {
      notifier().activate(tool);
      expect(
        notifier().handleInput(over([], placed: false)),
        isA<ToolIgnored>(),
      );
      expect(notifier().lastRefusal, isNull, reason: '${tool.runtimeType}');
      expect(canUndo(), isFalse);
    }
  });

  test('the scope hands such a tool its input as it is, and adds nothing to '
      'what it commits', () {
    final scope = PlaneScope();
    final input = over(['sphere', 'face', 'oa'], plane: face);
    final adapted = scope.adapt(input, const DeleteTool(), () => 'new');
    expect(adapted.input, same(input));
    expect(adapted.refusal, isNull);
  });
}

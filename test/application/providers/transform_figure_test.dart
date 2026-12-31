import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/domain/commands/delete_objects_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/incenter.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/parallel_line.dart';
import 'package:regula/domain/construction/objects/reflected_point.dart';
import 'package:regula/domain/construction/objects/rotated_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/square_macro_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_object_tool.dart';

/// Intent 027, stage 2: a transform picked with something selected acts
/// on the selection as one figure. Through the notifier and the command
/// stack, which is where one undo and the selection are decided.
void main() {
  late ProviderContainer container;
  late Construction construction;
  late ToolNotifier notifier;
  var nextId = 0;
  String newId() => 'n${nextId++}';

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    construction = container.read(constructionProvider).construction;
    notifier = container.read(toolProvider.notifier);
    nextId = 0;
  });

  ToolInput tapOn(GeoObject hit) => ToolInput(
    hit is GeoPoint ? hit.position! : Vec2.zero,
    hit: hit,
    objects: construction.objects,
  );

  void select(Iterable<GeoObject> objects) => container
      .read(selectionProvider.notifier)
      .selectMany([for (final object in objects) object.id]);

  TakesSelection active() =>
      container.read(toolProvider).tool! as TakesSelection;

  group('a square from the Square tool, turned 45° about a corner', () {
    late GeoPoint corner;
    late List<GeoObject> square;
    late int before;

    setUp(() {
      notifier.activate(SquareMacroTool(newId: newId));
      notifier.handleInput(
        ToolInput(const Vec2(0, 0), objects: construction.objects),
      );
      notifier.handleInput(
        ToolInput(const Vec2(4, 0), objects: construction.objects),
      );
      notifier.deactivate();
      // What a box round it takes: everything that is drawn.
      square = [
        for (final object in construction.objects)
          if (object.attributes.visible && !object.isInternal) object,
      ];
      expect(square.whereType<Segment>(), hasLength(4));
      expect(square.whereType<GeoPoint>(), hasLength(4));
      corner = square.whereType<FreePoint>().first;
      before = construction.objects.length;
    });

    void turn() {
      select(square);
      notifier.activate(
        TransformObjectTool.rotate(newId: newId, angle: math.pi / 4),
      );
    }

    test('four sides and three corners; the fourth is the corner itself', () {
      turn();
      expect(active().figureSize, 8);
      expect(active().leftOut, 0);

      final result = notifier.handleInput(tapOn(corner));

      expect(result, isA<ToolCommitted>());
      expect(construction.objects.length, before + 7);
      final corners = construction.objects.whereType<RotatedPoint>().toList();
      expect(corners, hasLength(3));
      final sides = construction.objects.whereType<Segment>().skip(4).toList();
      expect(sides, hasLength(4));
      expect(
        sides.where((s) => s.parents.any((p) => identical(p, corner))),
        hasLength(2),
        reason: 'the image is closed on the corner it turns about',
      );
      // Every side of the image is as long as the square's.
      for (final side in sides) {
        final ends = side.parents.cast<GeoPoint>();
        expect(
          ends[0].position!.distanceTo(ends[1].position!),
          closeTo(4, 1e-9),
        );
      }
    });

    test('the image is the selection, and the tool steps aside', () {
      turn();
      notifier.handleInput(tapOn(corner));

      expect(container.read(toolProvider).tool, isNull);
      final selected = container.read(selectionProvider);
      expect(selected, hasLength(8));
      expect(selected, contains(corner.id));
      expect(
        selected,
        containsAll([
          for (final p in construction.objects.whereType<RotatedPoint>()) p.id,
        ]),
      );
    });

    test('one undo removes the whole image, and redo brings it back', () {
      turn();
      notifier.handleInput(tapOn(corner));
      final stack = container.read(commandStackProvider.notifier);

      stack.undo();
      expect(construction.objects.length, before);
      stack.redo();
      expect(construction.objects.length, before + 7);
    });

    test('the same transform again adds nothing, and the figure is kept', () {
      turn();
      notifier.handleInput(tapOn(corner));
      turn();

      final again = notifier.handleInput(tapOn(corner));

      expect(again, isA<ToolRefused>());
      expect(notifier.lastRefusal, ScopeRefusal.alreadyThere);
      expect(construction.objects.length, before + 7);
      expect(active().figureSize, 8);
    });

    test('the image follows a drag of the square', () {
      turn();
      notifier.handleInput(tapOn(corner));
      final other = square.whereType<FreePoint>().last;
      expect(other, isNot(same(corner)));

      construction.moveFreePoint(other.id, const Vec2(1, 6));

      final sides = construction.objects.whereType<Segment>().toList();
      final lengths = [
        for (final side in sides)
          (side.parents[0] as GeoPoint).position!.distanceTo(
            (side.parents[1] as GeoPoint).position!,
          ),
      ];
      for (final length in lengths) {
        expect(length, closeTo(lengths.first, 1e-9));
      }
    });
  });

  test('a triangle, its circumcircle and its incentre dilated by −2: the '
      'image circle goes through the image corners, through a drag', () {
    final a = FreePoint(id: 'a', position: const Vec2(0, 0));
    final b = FreePoint(id: 'b', position: const Vec2(6, 0));
    final c = FreePoint(id: 'c', position: const Vec2(2, 5));
    final o = FreePoint(id: 'o', position: const Vec2(-3, 1));
    final sides = [
      Segment(id: 'ab', point1: a, point2: b),
      Segment(id: 'bc', point1: b, point2: c),
      Segment(id: 'ca', point1: c, point2: a),
    ];
    final circle = ThreePointCircle(id: 'k', point1: a, point2: b, point3: c);
    final incentre = Incenter(id: 'i', vertex1: a, vertex2: b, vertex3: c);
    [a, b, c, o, ...sides, circle, incentre].forEach(construction.add);
    final before = construction.objects.length;

    select([a, b, c, ...sides, circle, incentre]);
    notifier.activate(TransformObjectTool.dilate(newId: newId, ratio: -2));
    expect(active().figureSize, 8);
    final result = notifier.handleInput(tapOn(o));

    expect(result, isA<ToolCommitted>());
    // Four points, three sides, one circle.
    expect(construction.objects.length, before + 8);
    final images = construction.objects.whereType<HomotheticPoint>().toList();
    expect(images, hasLength(4));
    final image = construction.objects.whereType<ThreePointCircle>().last;
    final corners = [for (final p in image.parents) p as GeoPoint];
    final centreImage = images.singleWhere(
      (p) => identical(p.parents.first, incentre),
    );

    for (final at in const [
      Vec2(0, 0),
      Vec2(1, -2),
      Vec2(-2, 3),
      Vec2(3, 1),
      Vec2(7, 7),
    ]) {
      construction.moveFreePoint('a', at);
      final k = image.circle!;
      for (final corner in corners) {
        expect(k.distanceTo(corner.position!), lessThan(1e-9), reason: '$at');
      }
      expect(k.radius, closeTo(circle.circle!.radius * 2, 1e-9));
      // The incentre's image is the image of that point.
      final want = o.position! + (incentre.position! - o.position!) * -2.0;
      expect(centreImage.position!.closeTo(want, 1e-9), isTrue, reason: '$at');
    }

    container.read(commandStackProvider.notifier).undo();
    expect(construction.objects.length, before);
  });

  group('what the tool takes of a selection', () {
    late FreePoint a;
    late FreePoint b;
    late FreePoint c;
    late Segment ab;
    late LineThroughTwoPoints mirror;

    setUp(() {
      a = FreePoint(id: 'a', position: const Vec2(0, 2));
      b = FreePoint(id: 'b', position: const Vec2(4, 3));
      c = FreePoint(id: 'c', position: const Vec2(1, 6));
      ab = Segment(id: 'ab', point1: a, point2: b);
      final m1 = FreePoint(id: 'm1', position: const Vec2(-5, 0));
      final m2 = FreePoint(id: 'm2', position: const Vec2(5, 0));
      mirror = LineThroughTwoPoints(id: 'm', point1: m1, point2: m2);
      [a, b, c, ab, m1, m2, mirror].forEach(construction.add);
    });

    TransformObjectTool reflect() =>
        TransformObjectTool.reflectAboutLine(newId: newId);

    test('nothing selected: the first tap picks the object, as before', () {
      notifier.activate(reflect());

      expect(active().figureSize, 0);
      expect(container.read(toolProvider).tool!.hasPartialInput, isFalse);
      expect(notifier.handleInput(tapOn(ab)), isA<ToolAccepted>());
      expect(notifier.handleInput(tapOn(mirror)), isA<ToolCommitted>());
      // The tool stays, and the selection is left alone.
      expect(container.read(toolProvider).tool, isNotNull);
      expect(container.read(selectionProvider), isEmpty);
    });

    test(
      'a selected side brings its ends; a selected point brings nothing',
      () {
        select([ab]);
        notifier.activate(reflect());
        notifier.handleInput(tapOn(mirror));
        expect(construction.objects.whereType<ReflectedPoint>(), hasLength(2));
        expect(construction.objects.whereType<Segment>(), hasLength(2));

        container.read(commandStackProvider.notifier).undo();
        select([a]);
        notifier.activate(reflect());
        notifier.handleInput(tapOn(mirror));
        expect(construction.objects.whereType<ReflectedPoint>(), hasLength(1));
        expect(construction.objects.whereType<Segment>(), hasLength(1));
      },
    );

    test('what has no image is counted, and left out of the image', () {
      final length = DistanceMeasurement(id: 'd', point1: a, point2: b);
      final parallel = ParallelLine(id: 'p', through: c, reference: mirror);
      construction
        ..add(length)
        ..add(parallel);
      // The parallel's line is not selected, so it has no image here.
      select([ab, length, parallel]);

      notifier.activate(reflect());

      expect(active().figureSize, 1);
      expect(active().leftOut, 2);
      final before = construction.objects.length;
      notifier.handleInput(tapOn(mirror));
      // Two ends and the side.
      expect(construction.objects.length, before + 3);
    });

    test('a parallel with its line selected is part of the figure', () {
      final parallel = ParallelLine(id: 'p', through: c, reference: ab);
      construction.add(parallel);
      select([parallel, ab]);

      notifier.activate(reflect());
      expect(active().figureSize, 2);
      notifier.handleInput(tapOn(mirror));

      final image = construction.objects.whereType<ParallelLine>().last;
      expect(image, isNot(same(parallel)));
      expect(
        image.reference,
        same(construction.objects.whereType<Segment>().last),
      );
    });

    test('a selection with nothing that has an image: no figure', () {
      final length = DistanceMeasurement(id: 'd', point1: a, point2: b);
      construction.add(length);
      select([length]);

      notifier.activate(reflect());

      expect(active().figureSize, 0);
      expect(active().leftOut, 0);
      expect(notifier.handleInput(tapOn(ab)), isA<ToolAccepted>());
    });

    test('cancelling drops the figure and the selection; the tool stays', () {
      select([ab, a]);
      notifier.activate(reflect());
      expect(container.read(toolProvider).tool!.hasPartialInput, isTrue);

      notifier.cancelPartialInput();

      expect(active().figureSize, 0);
      expect(container.read(selectionProvider), isEmpty);
      expect(container.read(toolProvider).tool, isA<TransformObjectTool>());
      // And a tap picks an object again.
      expect(notifier.handleInput(tapOn(ab)), isA<ToolAccepted>());
    });

    test('with a figure, a tap that is no mirror is ignored', () {
      select([ab]);
      notifier.activate(reflect());

      expect(notifier.handleInput(tapOn(c)), isA<ToolIgnored>());
      expect(
        notifier.handleInput(
          ToolInput(const Vec2(9, 9), objects: construction.objects),
        ),
        isA<ToolIgnored>(),
      );
      expect(active().figureSize, 1);
    });

    test('a source deleted while the tool holds it is dropped', () {
      select([ab, c]);
      notifier.activate(reflect());
      DeleteObjectsCommand([c.id]).apply(construction);

      final before = construction.objects.length;
      notifier.handleInput(tapOn(mirror));

      expect(construction.objects.length, before + 3);
    });

    test('a translation takes its two taps after the figure', () {
      select([ab]);
      notifier.activate(TransformObjectTool.translate(newId: newId));

      expect(notifier.handleInput(tapOn(a)), isA<ToolAccepted>());
      expect(notifier.handleInput(tapOn(c)), isA<ToolCommitted>());
      final image = construction.objects.whereType<Segment>().last;
      expect(
        (image.parents.first as GeoPoint).position!.closeTo(
          const Vec2(1, 6),
          1e-9,
        ),
        isTrue,
      );
    });

    test('a selected point of another plane is counted, not transformed', () {
      final plane = ThreePointPlane(id: 'pl', point1: a, point2: b, point3: c);
      final inPlane = FreePoint(
        id: 'q',
        position: const Vec2(1, 1),
        plane: plane,
      );
      construction
        ..add(plane)
        ..add(inPlane);
      select([ab, inPlane, plane]);

      notifier.activate(reflect());

      expect(active().figureSize, 1);
      expect(active().leftOut, 2);
    });
  });
}

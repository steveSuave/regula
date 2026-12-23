import 'dart:math' as math;
import 'dart:ui' show Offset, PointerDeviceKind;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:regula/application/providers/attribute_session_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/label_layout.dart';
import 'package:regula/presentation/canvas/marker_handle.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';

import '../../editor_container.dart';
import '../../wide_window.dart';

const _v = Vec2(200, -400);

/// An angle at [_v] from the horizontal to the direction ([dx], [dy]),
/// its second arm's end raised by [height].
VertexAngle _angle({
  double dx = 200,
  double dy = 200,
  double height = 0,
  double radius = 28,
}) => VertexAngle(
  id: 'g',
  arm1: FreePoint(id: 'a', position: _v + const Vec2(300, 0)),
  vertex: FreePoint(id: 'v', position: _v),
  arm2: FreePoint(id: 'b', position: _v + Vec2(dx, dy), height: height),
  attributes: ObjectAttributes(angleMarkerRadius: radius),
);

CanvasViewport _camera({double tilt = 0, double rotation = 0}) =>
    CanvasViewport(ViewportState(tilt: tilt, rotation: rotation, scale: 1.5));

Matcher _near(Offset other) => predicate<Offset>(
  (offset) => (offset - other).distance < 1e-9,
  'is at $other',
);

void main() {
  group('MarkerHandle', () {
    test('sits on the rim where it meets the second arm', () {
      final camera = _camera();
      final handle = MarkerHandle.of(_angle(), camera)!;
      final vertex = camera.worldToScreen(_v);
      expect(handle.vertex, _near(vertex));
      expect(
        handle.grip,
        _near(vertex + Offset(math.sqrt1_2, -math.sqrt1_2) * 28),
      );
    });

    test('is the square\'s corner on the arm for a right angle', () {
      final camera = _camera();
      final handle = MarkerHandle.of(_angle(dx: 0), camera)!;
      expect(
        handle.grip,
        _near(camera.worldToScreen(_v) + const Offset(0, -0.7 * 28)),
      );
    });

    test('is on the drawn marker of an angle of space', () {
      for (final angle in [
        _angle(height: 90),
        // A right angle of space: the arm leaves the plane square to it.
        _angle(dx: 0, dy: 100, height: 100),
      ]) {
        expect(angle.angle, isNull);
        final camera = _camera(tilt: 1, rotation: 0.3);
        final marker = spaceAngleMarker(camera, angle)!;
        expect(
          MarkerHandle.of(angle, camera)!.grip,
          _near(camera.spaceToScreen(marker.last)),
        );
      }
    });

    test('the grip stays under the pointer along the arm, at any tilt', () {
      for (final height in [0.0, 80.0]) {
        for (final tilt in [0.0, 0.6, 1.2]) {
          final camera = _camera(tilt: tilt, rotation: 0.4);
          final angle = _angle(height: height);
          final handle = MarkerHandle.of(angle, camera)!;
          final start = handle.grip + const Offset(5, -3);
          final travel = handle.perRadius * 30;
          expect(handle.radiusAt(start, start: start), 28);
          expect(handle.radiusAt(start + travel, start: start), 58);
          angle.attributes = angle.attributes.copyWith(angleMarkerRadius: 58);
          expect(
            MarkerHandle.of(angle, camera)!.grip,
            _near(handle.grip + travel),
          );
        }
      }
    });

    test('the radius keeps to the slider\'s range and steps', () {
      final handle = MarkerHandle.of(_angle(), _camera())!;
      const start = Offset.zero;
      expect(
        handle.radiusAt(handle.perRadius * 500, start: start),
        maxMarkerRadius,
      );
      expect(
        handle.radiusAt(handle.perRadius * -500, start: start),
        minMarkerRadius,
      );
      expect(handle.radiusAt(handle.perRadius * 3.3, start: start), 31.5);
    });

    test('uses the first arm when the second is seen end-on, and is absent '
        'when both are', () {
      // Edge-on along the base plane, a direction runs into the screen
      // when it is the camera's up.
      final camera = _camera(tilt: math.pi / 2);
      final second = _angle(dx: 0);
      final handle = MarkerHandle.of(second, camera)!;
      expect(handle.perRadius.dx, closeTo(0.7, 1e-9));

      final both = VertexAngle(
        id: 'g',
        arm1: FreePoint(id: 'a', position: _v + const Vec2(0, 100)),
        vertex: FreePoint(id: 'v', position: _v),
        arm2: FreePoint(id: 'b', position: _v + const Vec2(10, 100)),
      );
      expect(MarkerHandle.of(both, camera), isNull);
    });

    test('leaves the vertex reachable under a small marker', () {
      final handle = MarkerHandle.of(_angle(radius: 10), _camera())!;
      expect(handle.grabs(handle.grip), isTrue);
      expect(handle.grabs(handle.vertex), isFalse);
      expect(handle.grabs(handle.grip + const Offset(20, -10)), isTrue);
      expect(handle.grabs(handle.grip + const Offset(30, -10)), isFalse);
    });

    test('is for one selected, visible, defined angle', () {
      final angle = _angle();
      final construction = Construction();
      for (final point in angle.parents) {
        construction.add(point);
      }
      construction.add(angle);
      MarkerHandle? of(Set<String> ids) =>
          MarkerHandle.forSelection(construction, ids, _camera());
      expect(of({'g'}), isNotNull);
      expect(of({}), isNull);
      expect(of({'a'}), isNull);
      expect(of({'a', 'g'}), isNull);
      angle.attributes = angle.attributes.copyWith(visible: false);
      expect(of({'g'}), isNull);
      angle.attributes = angle.attributes.copyWith(visible: true);
      construction.moveFreePoint('b', _v);
      expect(angle.isDefined, isFalse);
      expect(of({'g'}), isNull);
    });
  });

  group('on the canvas', () {
    late ProviderContainer container;
    late VertexAngle angle;
    late Offset origin;

    CanvasViewport camera() => CanvasViewport(container.read(viewportProvider));
    bool canUndo() => container.read(commandStackProvider).canUndo;
    MarkerHandle handle() => MarkerHandle.of(angle, camera())!;
    double radius() => angle.attributes.angleMarkerRadius;

    Future<void> pumpEditor(
      WidgetTester tester, {
      double height = 0,
      ViewportState? space,
    }) async {
      useWideTestWindow(tester);
      container = await editorContainer();
      angle = _angle(height: height);
      final construction = container.read(constructionProvider).construction;
      for (final point in angle.parents) {
        construction.add(point);
      }
      construction.add(angle);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EditorScreen()),
        ),
      );
      if (space != null) {
        container.read(spaceViewProvider.notifier).set(true);
        container.read(viewportProvider.notifier).set(space);
      }
      container.read(selectionProvider.notifier).select('g');
      await tester.pump();
      origin = tester.getTopLeft(find.byType(GeometryCanvas));
    }

    for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
      for (final (name, height, space) in [
        ('the plan view', 0.0, null),
        ('the space view', 0.0, const ViewportState(tilt: 0.9)),
        ('an angle of space', 90.0, const ViewportState(tilt: 0.9)),
      ]) {
        testWidgets('dragging the grip resizes the marker: one command, one '
            'undo ($name, $kind)', (tester) async {
          await pumpEditor(tester, height: height, space: space);
          final positions = [
            for (final p in angle.parents.cast<FreePoint>()) p.spacePosition,
          ];
          final grabbed = handle();
          final drag = await tester.startGesture(
            origin + grabbed.grip,
            kind: kind,
          );
          final seen = <double>{};
          for (var i = 0; i < 8; i++) {
            await drag.moveBy(grabbed.perRadius * 5);
            await tester.pump();
            seen.add(radius());
            expect(canUndo(), isFalse);
          }
          // Touch moves nothing until the drag is past the slop.
          expect(seen.length, greaterThan(2));
          await drag.up();
          await tester.pump();
          expect(radius(), 68);
          expect(container.read(selectionProvider), {'g'});
          expect(container.read(attributeSessionProvider), isNull);
          expect([
            for (final p in angle.parents.cast<FreePoint>()) p.spacePosition,
          ], positions);

          container.read(commandStackProvider.notifier).undo();
          expect(radius(), 28);
          expect(canUndo(), isFalse);
        });
      }
    }

    testWidgets('a second finger cancels the resize', (tester) async {
      await pumpEditor(tester);
      final grabbed = handle();
      final drag = await tester.startGesture(origin + grabbed.grip);
      await drag.moveBy(grabbed.perRadius * 20);
      await drag.moveBy(grabbed.perRadius * 20);
      await tester.pump();
      expect(radius(), 68);
      final second = await tester.startGesture(origin + const Offset(600, 200));
      await second.moveBy(const Offset(40, 0));
      await second.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(radius(), 28);
      await second.up();
      await drag.up();
      await tester.pumpAndSettle();
      expect(canUndo(), isFalse);
    });

    testWidgets('a tap or a hold on the grip keeps the selection', (
      tester,
    ) async {
      await pumpEditor(tester);
      await tester.tapAt(origin + handle().grip);
      await tester.pump();
      expect(container.read(selectionProvider), {'g'});
      await tester.longPressAt(origin + handle().grip);
      await tester.pump();
      expect(container.read(selectionProvider), {'g'});
      expect(canUndo(), isFalse);
    });

    testWidgets('the marker away from the grip still moves the points', (
      tester,
    ) async {
      await pumpEditor(tester);
      container
          .read(constructionProvider)
          .construction
          .setAttributes('g', const ObjectAttributes(angleMarkerRadius: 100));
      await tester.pump();
      // On the rim, near the first arm.
      final at =
          camera().worldToScreen(_v) +
          Offset(math.cos(0.1), -math.sin(0.1)) * 100;
      expect(handle().grabs(at), isFalse);
      final drag = await tester.startGesture(origin + at);
      await drag.moveBy(const Offset(30, 0));
      await drag.moveBy(const Offset(30, 0));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(radius(), 100);
      expect((angle.vertex as FreePoint).position!.x, closeTo(_v.x + 60, 1e-6));
    });

    testWidgets('the label can still be dragged', (tester) async {
      await pumpEditor(tester);
      container
          .read(constructionProvider)
          .construction
          .setAttributes('g', angle.attributes.copyWith(showValue: true));
      await tester.pump();
      final before = angle.attributes;
      final label = labelScreenRect(angle, camera())!;
      final drag = await tester.startGesture(origin + label.center);
      await drag.moveBy(const Offset(20, 0));
      await drag.moveBy(const Offset(20, 0));
      await drag.up();
      await tester.pump();
      expect(angle.attributes.labelDx, greaterThan(before.labelDx));
      expect(canUndo(), isTrue);
      expect(radius(), 28);
    });

    testWidgets('there is no grip under a tool or with two selected', (
      tester,
    ) async {
      await pumpEditor(tester);
      final grip = handle().grip;
      container.read(selectionProvider.notifier).selectMany(['g', 'a']);
      await tester.pump();
      await tester.dragFrom(origin + grip, const Offset(40, -40));
      await tester.pump();
      expect(radius(), 28);

      container.read(selectionProvider.notifier).select('g');
      container
          .read(toolProvider.notifier)
          .activate(PointTool(newId: () => 'new'));
      await tester.pump();
      await tester.dragFrom(origin + grip, const Offset(40, -40));
      await tester.pump();
      expect(radius(), 28);
    });
  });
}

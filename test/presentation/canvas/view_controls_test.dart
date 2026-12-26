import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/active_plane_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/orbit_hint_provider.dart';
import 'package:regula/application/providers/preferences_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/active_plane_chip.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/space_view.dart';

import '../../editor_container.dart';

/// Intent 009: the controls along the canvas's top edge.
void main() {
  late ProviderContainer container;

  Future<void> pumpEditor(WidgetTester tester, Size screen) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    container = await editorContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
  }

  final theSwitch = find.byKey(const ValueKey('view-switch'));
  final views = find.byKey(const ValueKey('views'));
  final select = find.byKey(const ValueKey('box-select'));
  final compass = find.byKey(const ValueKey('compass-button'));
  // The chip's ink and not its slot, which is as wide as the row allows.
  final chip = find.descendant(
    of: find.byType(ActivePlaneChip),
    matching: find.byType(Material),
  );

  final hint = find.ancestor(
    of: find.text('Drag empty space to turn the figure'),
    matching: find.byType(Material),
  );

  Future<void> press(WidgetTester tester, String label) async {
    // A checked menu item's label ignores pointers; its row takes them.
    await tester.tap(find.text(label), warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  void rotate(double rotation) {
    final now = container.read(viewportProvider);
    container
        .read(viewportProvider.notifier)
        .set(
          ViewportState(
            pan: now.pan,
            panZ: now.panZ,
            scale: now.scale,
            tilt: now.tilt,
            rotation: rotation,
          ),
        );
  }

  for (final (name, screen) in const [
    ('wide', Size(1280, 800)),
    ('phone', Size(400, 800)),
    ('narrow phone', Size(360, 640)),
  ]) {
    group(name, () {
      testWidgets('nothing pressed or appearing moves the switch or, on '
          'entering 3D, the compass', (tester) async {
        await pumpEditor(tester, screen);
        final corner = tester.getRect(theSwitch);
        expect(
          corner.right,
          tester.getRect(find.byType(GeometryCanvas)).right - 12,
        );
        rotate(0.5);
        await tester.pump();
        final needle = tester.getRect(compass);
        await press(tester, '3D');
        expect(tester.getRect(theSwitch), corner);
        expect(tester.getRect(compass), needle);
        for (final view in SpaceViewPreset.values) {
          if (find.byTooltip('Views').evaluate().isNotEmpty) {
            await press(tester, 'Views');
          }
          await press(tester, view.label);
          expect(tester.getRect(theSwitch), corner, reason: view.label);
        }
        await press(tester, '2D');
        expect(tester.getRect(theSwitch), corner);
      });

      testWidgets('with everything showing no two parts overlap, and each '
          'is a full touch target', (tester) async {
        await pumpEditor(tester, screen);
        final stack = container.read(commandStackProvider.notifier);
        final a = FreePoint(id: 'a', position: const Vec2(100, -300));
        final b = FreePoint(id: 'b', position: const Vec2(250, -300));
        final c = FreePoint(
          id: 'c',
          position: const Vec2(200, -400),
          height: 90,
        );
        final plane = ThreePointPlane(
          id: 'p',
          point1: a,
          point2: b,
          point3: c,
          attributes: const ObjectAttributes(
            name: 'a plane with a very long name indeed',
          ),
        );
        for (final object in [a, b, c, plane]) {
          stack.execute(AddObjectCommand(object));
        }
        await tester.pump();
        await press(tester, '3D');
        rotate(-2.9);
        container.read(activePlaneProvider.notifier).set('p');
        await tester.pump();
        expect(tester.takeException(), isNull);

        final canvas = tester.getRect(find.byType(GeometryCanvas));
        final parts = [
          for (final part in [chip, compass, theSwitch, views, select, hint])
            tester.getRect(part.first),
        ];
        for (var i = 0; i < parts.length; i++) {
          // All but the hint, the last, are pressed.
          if (i < parts.length - 1) {
            expect(parts[i].height, greaterThanOrEqualTo(48));
            expect(parts[i].width, greaterThanOrEqualTo(48));
          }
          expect(canvas.expandToInclude(parts[i]), canvas);
          for (var j = 0; j < i; j++) {
            expect(parts[i].overlaps(parts[j]), isFalse, reason: '$i on $j');
          }
        }

        // The chip still goes back to the base plane, its name cut or not.
        await tester.tap(chip.first);
        await tester.pump();
        expect(container.read(activePlaneProvider), isNull);
      });

      testWidgets('a press on a part never reaches the canvas; one between '
          'the parts does', (tester) async {
        await pumpEditor(tester, screen);
        container
            .read(toolProvider.notifier)
            .activate(PointTool(newId: () => 'new'));
        await tester.pump();
        int count() =>
            container.read(constructionProvider).construction.objects.length;

        await tester.tapAt(
          tester.getCenter(find.text('2D')),
          kind: PointerDeviceKind.touch,
        );
        await tester.pump();
        expect(count(), 0, reason: 'the half already on does nothing');
        await press(tester, '3D');
        expect(count(), 0);

        final canvas = tester.getRect(find.byType(GeometryCanvas));
        await tester.tapAt(canvas.topLeft + const Offset(40, 30));
        await tester.pump();
        expect(count(), 1);
      });
    });
  }

  group('the hint on turning the figure', () {
    /// A drag from the hint itself, which must not get in its own way.
    Future<TestGesture> dragFromHint(WidgetTester tester) async {
      final gesture = await tester.startGesture(tester.getCenter(hint.first));
      await gesture.moveBy(const Offset(0, 40));
      await gesture.moveBy(const Offset(60, 30));
      await tester.pump();
      return gesture;
    }

    testWidgets('shows in 3D until one orbit by touch, even one that starts '
        'on it, and never again on the device', (tester) async {
      await pumpEditor(tester, const Size(400, 800));
      expect(hint, findsNothing);
      await press(tester, '3D');
      expect(hint, findsWidgets);
      await press(tester, '2D');
      expect(hint, findsNothing);
      await press(tester, '3D');
      expect(hint, findsWidgets);

      final before = container.read(viewportProvider).rotation;
      final gesture = await dragFromHint(tester);
      expect(container.read(viewportProvider).rotation, isNot(before));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await press(tester, '2D');
      await press(tester, '3D');
      expect(hint, findsNothing);

      // A restart: a new container over the same store.
      final again = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            container.read(sharedPreferencesProvider),
          ),
        ],
      );
      addTearDown(again.dispose);
      expect(again.read(orbitHintProvider), isFalse);
    });

    testWidgets('a cancelled orbit, a tap and a chosen view leave it', (
      tester,
    ) async {
      await pumpEditor(tester, const Size(1280, 800));
      await press(tester, '3D');
      await press(tester, 'Front');
      await tester.tapAt(const Offset(300, 400));
      await tester.pump();
      final gesture = await dragFromHint(tester);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(hint, findsWidgets);
    });
  });

  testWidgets('a view is marked exactly at its angles, and turning the '
      'figure clears it', (tester) async {
    await pumpEditor(tester, const Size(1280, 800));
    // Read from the ink, which is what the user sees.
    List<String> marked() => [
      for (final view in SpaceViewPreset.values)
        if (tester
                .widget<Semantics>(
                  find
                      .ancestor(
                        of: find.text(view.label),
                        matching: find.byWidgetPredicate(
                          (w) =>
                              w is Semantics && w.properties.selected != null,
                        ),
                      )
                      .first,
                )
                .properties
                .selected ??
            false)
          view.label,
    ];
    await press(tester, '3D');
    expect(marked(), isEmpty, reason: 'entering keeps the 2D azimuth');
    for (final view in SpaceViewPreset.values) {
      await press(tester, view.label);
      expect(marked(), [view.label]);
    }
    rotate(0.3);
    await tester.pump();
    expect(marked(), isEmpty);
  });

  testWidgets('a canvas with no room drops the chip, then the compass, and '
      'never overflows', (tester) async {
    for (final width in const [280.0, 200.0, 150.0, 100.0]) {
      await pumpEditor(tester, Size(width, 640));
      container.read(spaceViewProvider.notifier).set(true);
      rotate(math.pi / 3);
      await tester.pump();
      // The app bar scrolls and the canvas has no other fixed-width part.
      expect(tester.takeException(), isNull, reason: '$width');
      expect(theSwitch, width >= 120 ? findsOneWidget : findsNothing);
      expect(compass, width >= 184 ? findsOneWidget : findsNothing);
    }
  });
}

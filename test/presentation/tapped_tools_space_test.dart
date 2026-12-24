import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/active_plane_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/delete_tool.dart';
import 'package:regula/domain/tools/name_points_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/visibility_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/space_view.dart';

import '../editor_container.dart';

/// Intent 010 on the canvas: Hide, Show/Hide, Delete and Name Points act
/// on the object under the tap in the space view, at a wide window and at
/// a phone's.
void main() {
  late ProviderContainer container;

  Construction figure() => container.read(constructionProvider).construction;
  bool visible(String id) => figure().byId(id)!.attributes.visible;
  bool canUndo() => container.read(commandStackProvider).canUndo;

  Future<void> undo(WidgetTester tester) async {
    container.read(commandStackProvider.notifier).undo();
    await tester.pumpAndSettle();
  }

  /// Three corners on the base plane and an apex over them.
  final a = Vec3(80, -480, 0);
  final b = Vec3(300, -480, 0);
  final d = Vec3(190, -300, 0);
  final o = Vec3(190, -420, 150);
  Vec3 middle(List<Vec3> points) =>
      points.reduce((sum, p) => sum + p) / points.length.toDouble();

  Future<void> pumpEditor(
    WidgetTester tester,
    Size screen,
    List<GeoObject> Function(List<FreePoint> corners) build,
  ) async {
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
    final corners = [
      for (final (id, at) in [('a', a), ('b', b), ('d', d), ('o', o)])
        FreePoint(id: id, position: Vec2(at.x, at.y), height: at.z),
    ];
    for (final object in [...corners, ...build(corners)]) {
      figure().add(object);
    }
    await tester.pump();
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
  }

  Future<void> use(WidgetTester tester, Tool tool) async {
    container.read(toolProvider.notifier).activate(tool);
    await tester.pumpAndSettle();
  }

  Future<void> tapAt(WidgetTester tester, Vec3 place) async {
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final view = CanvasViewport(container.read(viewportProvider));
    await tester.tapAt(origin + view.spaceToScreen(place));
    await tester.pumpAndSettle();
  }

  for (final (name, screen) in const [
    ('wide', Size(1280, 800)),
    ('phone', Size(400, 800)),
  ]) {
    group(name, () {
      testWidgets('a tap inside a solid hides it, and Show/Hide brings it '
          'back', (tester) async {
        await pumpEditor(
          tester,
          screen,
          (p) => [
            Pyramid(id: 'py', base: [p[0], p[1], p[2]], apex: p[3]),
          ],
        );
        final inside = middle([a, b, o]);

        await use(tester, VisibilityTool.hide());
        await tapAt(tester, inside);
        expect(visible('py'), isFalse);
        expect(['a', 'b', 'd', 'o'].every(visible), isTrue);

        // Hidden, Hide no longer reaches it.
        await undo(tester);
        expect(visible('py'), isTrue);
        expect(canUndo(), isFalse);
        await tapAt(tester, inside);
        await tapAt(tester, inside);
        expect(visible('py'), isFalse);

        await use(tester, VisibilityTool.showHide());
        await tapAt(tester, inside);
        expect(visible('py'), isTrue);
      });

      testWidgets('a tap on a plane asks before taking what depends on it', (
        tester,
      ) async {
        await pumpEditor(tester, screen, (p) {
          final face = ThreePointPlane(
            id: 'face',
            point1: p[0],
            point2: p[1],
            point3: p[3],
          );
          return [
            face,
            FreePoint(
              id: 'in',
              position: const Vec2(20, 20),
              plane: face,
              attributes: const ObjectAttributes(name: 'Kept'),
            ),
          ];
        });
        final onPatch = middle([a, b, o]);
        await use(tester, const DeleteTool());

        await tapAt(tester, onPatch);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.textContaining('Kept'), findsWidgets);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(figure().contains('face'), isTrue);
        expect(canUndo(), isFalse);

        await tapAt(tester, onPatch);
        await tester.tap(find.byKey(const ValueKey('confirm-delete')));
        await tester.pumpAndSettle();
        expect(figure().contains('face'), isFalse);
        expect(figure().contains('in'), isFalse);
        expect(figure().contains('o'), isTrue);

        await undo(tester);
        expect(figure().contains('face'), isTrue);
        expect(figure().contains('in'), isTrue);
        expect(canUndo(), isFalse);
      });

      testWidgets('the polygon the dialog asks about is the one deleted', (
        tester,
      ) async {
        // A flat triangle, and one over it that is lifted at one corner
        // and has its area measured.
        await pumpEditor(tester, screen, (p) {
          final lifted = Polygon(id: 'lifted', vertices: [p[0], p[1], p[3]]);
          return [
            Polygon(id: 'flat', vertices: [p[0], p[1], p[2]]),
            lifted,
            AreaMeasurement(
              id: 'area',
              subject: lifted,
              attributes: const ObjectAttributes(name: 'Measured'),
            ),
          ];
        });
        // Where the lifted one's picture lies over the flat one's.
        final view = CanvasViewport(container.read(viewportProvider));
        final both = view.spaceToScreen(a * 0.45 + b * 0.45 + o * 0.1);
        final under = view.pickBasePlane(both)!;
        expect(under.y, greaterThan(a.y), reason: 'over the flat one too');

        await use(tester, const DeleteTool());
        await tapAt(tester, a * 0.45 + b * 0.45 + o * 0.1);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('Measured'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('confirm-delete')));
        await tester.pumpAndSettle();
        expect(figure().contains('lifted'), isFalse);
        expect(figure().contains('area'), isFalse);
        expect(figure().contains('flat'), isTrue);
      });

      testWidgets('deleting the active plane returns to the base plane', (
        tester,
      ) async {
        await pumpEditor(
          tester,
          screen,
          (p) => [
            ThreePointPlane(
              id: 'face',
              point1: p[0],
              point2: p[1],
              point3: p[3],
            ),
          ],
        );
        container.read(activePlaneProvider.notifier).set('face');
        await tester.pumpAndSettle();
        expect(find.text('In a plane'), findsOneWidget);

        // Hidden first: it is still the plane being worked in.
        await use(tester, VisibilityTool.hide());
        await tapAt(tester, middle([a, b, o]));
        expect(visible('face'), isFalse);
        expect(find.text('In a plane'), findsOneWidget);
        await undo(tester);

        await use(tester, const DeleteTool());
        await tapAt(tester, middle([a, b, o]));
        expect(figure().contains('face'), isFalse);
        expect(find.text('In a plane'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Name Points names a lifted apex, and a corner while a '
          'face is active', (tester) async {
        await pumpEditor(
          tester,
          screen,
          (p) => [
            ThreePointPlane(
              id: 'face',
              point1: p[0],
              point2: p[1],
              point3: p[3],
            ),
          ],
        );
        await use(tester, NamePointsTool.alphabet());
        await tapAt(tester, o);
        expect(figure().byId('o')!.attributes.name, 'A');
        container.read(activePlaneProvider.notifier).set('face');
        await tester.pumpAndSettle();
        await tapAt(tester, a);
        expect(figure().byId('a')!.attributes.name, 'B');
        expect(tester.takeException(), isNull);
      });

      testWidgets('in the Front view a segment hides, and a tap on nothing '
          'gives no message', (tester) async {
        await pumpEditor(
          tester,
          screen,
          (p) => [
            Segment(id: 'ab', point1: p[0], point2: p[1]),
            Segment(id: 'oa', point1: p[3], point2: p[0]),
          ],
        );
        final menu = find.byTooltip('Views');
        if (menu.evaluate().isNotEmpty) {
          await tester.tap(menu);
          await tester.pumpAndSettle();
        }
        await tester.tap(
          find.text(SpaceViewPreset.front.label),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        await use(tester, VisibilityTool.hide());
        await tapAt(tester, middle([o, o, a]));
        expect(visible('oa'), isFalse);
        // Not the middle: from the front, d is over it.
        await tapAt(tester, middle([a, a, a, b]));
        expect(visible('ab'), isFalse);
        await tapAt(tester, b + const Vec3(0, 0, 100));
        expect(find.textContaining('edge-on'), findsNothing);
      });
    });
  }
}

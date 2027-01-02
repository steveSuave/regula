import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/object_ids.dart';
import 'package:regula/application/providers/active_plane_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/delete_objects_command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/commands/set_geometry_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/document_kernel.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/arc_angle.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/bifocal_conic.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circle_segment.dart';
import 'package:regula/domain/construction/objects/compass_circle.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/dihedral_angle.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/five_point_conic.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/focal_conic.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_angle.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_plane_angle.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/parallel_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/point_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/reflected_point.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/segment_ratio_point.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/spherical_triangle.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/ck_measure.dart';
import 'package:regula/domain/projective/conic_shape.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/domain/tools/angle_tool.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/delete_tool.dart';
import 'package:regula/domain/tools/distance_tool.dart';
import 'package:regula/domain/tools/great_circle_arc_tool.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/line_distance_tool.dart';
import 'package:regula/domain/tools/plane_tool.dart';
import 'package:regula/domain/tools/point_and_line_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/round_solid_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/solid_tool.dart';
import 'package:regula/domain/tools/sphere_tool.dart';
import 'package:regula/domain/tools/spherical_triangle_tool.dart';
import 'package:regula/domain/tools/three_point_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';
import 'package:regula/domain/tools/visibility_tool.dart';
import 'package:regula/domain/tools/volume_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/active_plane_chip.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/label_layout.dart';
import 'package:regula/presentation/canvas/lift_handle.dart';
import 'package:regula/presentation/canvas/lifted_point_hint.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/panels/conic_icon.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';
import 'package:regula/presentation/panels/toolbar.dart';

import '../../editor_container.dart';
import '../../wide_window.dart';

/// End-to-end tool flow: activate the point tool, tap the canvas, see
/// free points appear in the construction, undo/redo them. This is the
/// widget-level counterpart of the Phase 5 web smoke test.
void main() {
  late ProviderContainer container;

  Future<void> pumpEditor(WidgetTester tester) async {
    useWideTestWindow(tester);
    container = await editorContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
  }

  int objectCount() => container.read(constructionProvider).construction.length;

  testWidgets('tap with no active tool adds nothing', (tester) async {
    await pumpEditor(tester);

    await tester.tapAt(tester.getCenter(find.byType(GeometryCanvas)));
    await tester.pump();

    expect(objectCount(), 0);
  });

  testWidgets('tapping an angle\'s marker wedge selects the angle', (
    tester,
  ) async {
    await pumpEditor(tester);
    final construction = container.read(constructionProvider).construction;
    final a = FreePoint(id: 'a', position: const Vec2(150, -100));
    final v = FreePoint(id: 'v', position: const Vec2(100, -100));
    final b = FreePoint(id: 'b', position: const Vec2(100, -50));
    construction
      ..add(a)
      ..add(v)
      ..add(b)
      ..add(VertexAngle(id: 'ang', arm1: a, vertex: v, arm2: b));
    await tester.pump();

    // Mid-sweep on the marker arc: 20 px from the vertex at 45°, which is
    // ~20 px from the vertex point — outside even the touch threshold, so
    // only the wedge geometry can claim this tap.
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    await tester.tapAt(origin + const Offset(114.1, 85.9));
    await tester.pump();
    expect(container.read(selectionProvider), {'ang'});

    // The vertex itself still belongs to the point.
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    expect(container.read(selectionProvider), {'v'});
  });

  testWidgets('a tapped line mid-collection is haloed, with no marker on it', (
    tester,
  ) async {
    await pumpEditor(tester);
    final construction = container.read(constructionProvider).construction;
    final a = FreePoint(id: 'a', position: const Vec2(100, -200));
    final b = FreePoint(id: 'b', position: const Vec2(300, -200));
    construction
      ..add(a)
      ..add(b)
      ..add(LineThroughTwoPoints(id: 'l', point1: a, point2: b));
    await tester.pump();

    container
        .read(toolProvider.notifier)
        .activate(IntersectionTool(newId: () => 'unused'));
    await tester.pump();

    // Mid-line, 100 px from either endpoint — only the line claims it.
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    await tester.tapAt(origin + const Offset(200, 200));
    await tester.pump();

    final painter = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(GeometryCanvas),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<GeometryPainter>()
        .single;
    expect(painter.previewObjectIds, {
      'l',
    }, reason: 'the consumed line is haloed like a selection');
    expect(
      painter.previewMarkers,
      isEmpty,
      reason: 'no dot+ring marker on an existing object',
    );
  });

  testWidgets('Show/Hide turns the hidden view on: painter dims hidden in, '
      'taps toggle both directions, other modes never reach hidden', (
    tester,
  ) async {
    await pumpEditor(tester);
    final construction = container.read(constructionProvider).construction;
    final h = FreePoint(
      id: 'h',
      position: const Vec2(150, -150),
      attributes: const ObjectAttributes(visible: false),
    );
    construction.add(h);
    await tester.pump();

    GeometryPainter painter() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(GeometryCanvas),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<GeometryPainter>()
        .single;
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final onHidden = origin + const Offset(150, 150);

    // Move/select mode: the hidden point is unreachable.
    expect(painter().showHidden, isFalse);
    await tester.tapAt(onHidden);
    await tester.pump();
    expect(container.read(selectionProvider), isEmpty);

    // Hide variant: hidden stays unreachable — taps can only ever hide.
    container.read(toolProvider.notifier).activate(VisibilityTool.hide());
    await tester.pump();
    expect(painter().showHidden, isFalse);
    await tester.tapAt(onHidden);
    await tester.pump();
    expect(h.attributes.visible, isFalse);

    // Show/Hide: the painter dims hidden objects in and a tap re-shows…
    container.read(toolProvider.notifier).activate(VisibilityTool.showHide());
    await tester.pump();
    expect(painter().showHidden, isTrue);
    await tester.tapAt(onHidden);
    await tester.pump();
    expect(h.attributes.visible, isTrue);

    // …and the next tap re-hides.
    await tester.tapAt(onHidden);
    await tester.pump();
    expect(h.attributes.visible, isFalse);

    // Deactivating the tool drops the hidden view with it.
    container.read(toolProvider.notifier).deactivate();
    await tester.pump();
    expect(painter().showHidden, isFalse);
  });

  testWidgets('Hide-tool tap hides the hit object; one undo restores', (
    tester,
  ) async {
    await pumpEditor(tester);
    final construction = container.read(constructionProvider).construction;
    final p = FreePoint(id: 'p', position: const Vec2(100, -100));
    construction.add(p);
    await tester.pump();

    container.read(toolProvider.notifier).activate(VisibilityTool.hide());
    await tester.pump();

    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    expect(p.attributes.visible, isFalse);

    container.read(commandStackProvider.notifier).undo();
    expect(p.attributes.visible, isTrue, reason: 'one tap = one undo step');
  });

  testWidgets('point tool: tap to add points, tap a point again is ignored, '
      'undo/redo round-trips', (tester) async {
    await pumpEditor(tester);

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();

    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 150));
    await tester.pump();
    expect(objectCount(), 2);

    // Same spot again: the hit tester reports the existing point and the
    // point tool refuses to stack a coincident one on top.
    await tester.tapAt(origin + const Offset(200, 150));
    await tester.pump();
    expect(objectCount(), 2);

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 1);

    await tester.tap(find.byIcon(Icons.redo));
    await tester.pump();
    expect(objectCount(), 2);
  });

  testWidgets(
    'centroid tool via the centers menu: three taps commit one undo unit',
    (tester) async {
      await pumpEditor(tester);

      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Centroid'));
      await tester.pumpAndSettle();

      final origin = tester.getTopLeft(find.byType(GeometryCanvas));
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      await tester.tapAt(origin + const Offset(200, 100));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'nothing is committed until the third vertex lands',
      );

      await tester.tapAt(origin + const Offset(150, 200));
      await tester.pump();
      expect(objectCount(), 4, reason: '3 free points + the centroid');

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'the whole construction step is one undo unit',
      );

      await tester.tap(find.byIcon(Icons.redo));
      await tester.pump();
      expect(objectCount(), 4);
    },
  );

  testWidgets(
    'intersection tool via its toolbar button: tap two crossing segments, '
    'get the point where they cross',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      // Two crossing segments via the two-point menu (4 free points + 2
      // segments): horizontal (100,100)–(300,100), vertical (200,40)–(200,160).
      Future<void> buildSegment(Offset from, Offset to) async {
        await tester.tap(find.byIcon(Icons.timeline));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Segment'));
        await tester.pumpAndSettle();
        await tester.tapAt(origin + from);
        await tester.pump();
        await tester.tapAt(origin + to);
        await tester.pump();
      }

      await buildSegment(const Offset(100, 100), const Offset(300, 100));
      await buildSegment(const Offset(200, 40), const Offset(200, 160));
      expect(objectCount(), 6);

      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Intersection of two curves'));
      await tester.pumpAndSettle();

      // Taps land on the segments away from their endpoints and from the
      // crossing, so the hit tester reports the segments themselves.
      await tester.tapAt(origin + const Offset(150, 100));
      await tester.pump();
      expect(objectCount(), 6, reason: 'one curve collected, nothing built');

      await tester.tapAt(origin + const Offset(200, 60));
      await tester.pump();
      expect(objectCount(), 7);

      final objects = container
          .read(constructionProvider)
          .construction
          .objects
          .toList();
      final point = objects.last as IntersectionPoint;
      // Default viewport: world origin at the canvas top-left, y-up.
      expect(point.position!.closeTo(const Vec2(200, -100)), isTrue);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(objectCount(), 6, reason: 'only the intersection point undoes');
    },
  );

  testWidgets(
    'square macro via the shapes menu: two taps commit one undo unit',
    (tester) async {
      await pumpEditor(tester);

      await tester.tap(find.byIcon(Icons.crop_square));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();

      final origin = tester.getTopLeft(find.byType(GeometryCanvas));
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'nothing is committed until the second corner lands',
      );

      await tester.tapAt(origin + const Offset(200, 100));
      await tester.pump();
      expect(
        objectCount(),
        12,
        reason:
            '2 free points + side + 2 perpendiculars + 2 circles + '
            '2 corners + 3 sides',
      );

      // World is y-up at scale 1: screen (100,100)/(200,100) are world
      // A=(100,-100), B=(200,-100), so the square's derived corners sit
      // one side length above at y=0 (left of the A->B direction).
      final corners = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<IntersectionPoint>()
          .toList();
      expect(corners.map((c) => c.position), [
        const Vec2(200, 0),
        const Vec2(100, 0),
      ]);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(objectCount(), 0, reason: 'the whole square is one undo unit');

      await tester.tap(find.byIcon(Icons.redo));
      await tester.pump();
      expect(objectCount(), 12);
    },
  );

  testWidgets(
    'parallelogram macro via the shapes menu: three taps, one undo unit',
    (tester) async {
      await pumpEditor(tester);

      await tester.tap(find.byIcon(Icons.crop_square));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parallelogram'));
      await tester.pumpAndSettle();

      final origin = tester.getTopLeft(find.byType(GeometryCanvas));
      await tester.tapAt(origin + const Offset(100, 200));
      await tester.pump();
      await tester.tapAt(origin + const Offset(200, 200));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'nothing is committed until the third corner lands',
      );

      await tester.tapAt(origin + const Offset(250, 100));
      await tester.pump();
      expect(
        objectCount(),
        10,
        reason: '3 free points + 2 sides + 2 parallels + corner + 2 sides',
      );

      // D = A + (C − B): screen (150, 100).
      final corner = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<IntersectionPoint>()
          .single;
      expect(corner.position!.x, closeTo(150, 1e-9));
      expect(
        corner.position!.y,
        closeTo(-100, 1e-9),
        reason: 'world is y-up: screen y 100 is world y -100',
      );

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'the whole parallelogram is one undo unit',
      );
    },
  );

  testWidgets(
    'trapezium macro via the shapes menu: three corners plus the D pick',
    (tester) async {
      await pumpEditor(tester);

      await tester.tap(find.byIcon(Icons.crop_square));
      await tester.pumpAndSettle();
      final trapeziumItem = find.text('Trapezium');
      await tester.ensureVisible(trapeziumItem);
      await tester.pumpAndSettle();
      await tester.tap(trapeziumItem);
      await tester.pumpAndSettle();

      final origin = tester.getTopLeft(find.byType(GeometryCanvas));
      await tester.tapAt(origin + const Offset(100, 200));
      await tester.pump();
      await tester.tapAt(origin + const Offset(200, 200));
      await tester.pump();
      await tester.tapAt(origin + const Offset(250, 100));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'the third corner does not commit — D is still pending',
      );

      await tester.tapAt(origin + const Offset(120, 80));
      await tester.pump();
      expect(
        objectCount(),
        9,
        reason: '3 free points + 2 sides + parallel + D + 2 sides',
      );

      // D = the 4th tap projected onto the horizontal parallel through C.
      final corner = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<PointOnObject>()
          .single;
      expect(corner.position!.x, closeTo(120, 1e-9));
      expect(
        corner.position!.y,
        closeTo(-100, 1e-9),
        reason: 'projected to C\'s height (y-up world: screen y 100)',
      );

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(objectCount(), 0, reason: 'the whole trapezium is one undo unit');
    },
  );

  testWidgets('undo mid-collection consumes the collected input first', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // Place a point with the point tool.
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    expect(objectCount(), 1);

    // Collect it as a centroid vertex, then undo twice (Phase 59): the
    // first press only drops the pending vertex, the second pops the
    // stack.
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Centroid'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 1, reason: 'the stack was not touched');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);

    // Three fresh taps still work and count from scratch.
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(150, 200));
    await tester.pump();
    expect(objectCount(), 4);
  });

  testWidgets(
    'segment via the two-point menu, then a point constrained onto it',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      await tester.tap(find.byIcon(Icons.timeline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Segment'));
      await tester.pumpAndSettle();

      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'first endpoint is only collected, not committed',
      );
      await tester.tapAt(origin + const Offset(300, 100));
      await tester.pump();
      expect(objectCount(), 3, reason: '2 free points + the segment');

      // Constrain a point onto the segment: the smart Point tool glues a
      // tap near the curve (within the 8 px threshold).
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Point'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(200, 103));
      await tester.pump();
      expect(objectCount(), 4);
      expect(
        container
            .read(constructionProvider)
            .construction
            .objects
            .whereType<PointOnObject>()
            .single
            .position,
        const Vec2(200, -100),
        reason: 'the tap projects onto the segment, not a free point at 103',
      );

      // Away from any curve the same tool drops a free point.
      await tester.tapAt(origin + const Offset(200, 300));
      await tester.pump();
      expect(objectCount(), 5);
    },
  );

  testWidgets('perpendicular via the menu: tap the line, tap empty canvas, one '
      'undo unit', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // A horizontal line to be perpendicular to.
    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Line'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 100));
    await tester.pump();
    expect(objectCount(), 3, reason: '2 free points + the line');

    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perpendicular line'));
    await tester.pumpAndSettle();

    // Tap the line away from its endpoints, then a spot off the line.
    await tester.tapAt(origin + const Offset(200, 102));
    await tester.pump();
    expect(objectCount(), 3, reason: 'the line fills a slot, no commit yet');
    await tester.tapAt(origin + const Offset(150, 250));
    await tester.pump();
    expect(objectCount(), 5, reason: 'new free point + the perpendicular');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 3, reason: 'point + perpendicular undo together');
  });

  testWidgets('angle bisector via the menu: three taps, one undo unit', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angle bisector'));
    await tester.pumpAndSettle();

    await tester.tapAt(origin + const Offset(300, 100)); // arm
    await tester.pump();
    await tester.tapAt(origin + const Offset(100, 100)); // vertex
    await tester.pump();
    expect(objectCount(), 0, reason: 'no commit until the second arm');
    await tester.tapAt(origin + const Offset(100, 300)); // arm
    await tester.pump();
    expect(objectCount(), 4, reason: '3 free points + the bisector');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('angle bisector via two segment taps: one object, no points', (
    tester,
  ) async {
    await pumpEditor(tester);
    final construction = container.read(constructionProvider).construction;
    // Two segments meeting at (100, -100) (screen y 100), like an angle
    // drawn earlier: one going right, one going up.
    final v = FreePoint(id: 'v', position: const Vec2(100, -100));
    final a = FreePoint(id: 'a', position: const Vec2(300, -100));
    final b = FreePoint(id: 'b', position: const Vec2(100, -300));
    construction
      ..add(v)
      ..add(a)
      ..add(b)
      ..add(Segment(id: 's1', point1: v, point2: a))
      ..add(Segment(id: 's2', point1: v, point2: b));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angle bisector'));
    await tester.pumpAndSettle();

    // Mid-segment taps, away from every endpoint.
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    await tester.tapAt(origin + const Offset(200, 100));
    await tester.pump();
    expect(objectCount(), 5, reason: 'the first line fills a slot only');
    await tester.tapAt(origin + const Offset(100, 200));
    await tester.pump();

    expect(objectCount(), 6, reason: 'exactly the bisector — no points');
    final bisector = construction.objects.last;
    expect(objectKindLabel(bisector), 'Angle bisector');
    expect(
      construction.objects.whereType<GeoPoint>().length,
      3,
      reason: 'no glued by-product points on the segments',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 5);
  });

  testWidgets(
    'segment-ratio point via the menu: cancel does nothing, "1/4" builds '
    'the interpolated point',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      // Cancelling the ratio dialog activates nothing.
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Segment-ratio point…'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(objectCount(), 0);

      // Fraction input works; two taps commit one undo unit.
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Segment-ratio point…'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '1/4');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(
        objectCount(),
        0,
        reason: 'first endpoint is only collected, not committed',
      );
      await tester.tapAt(origin + const Offset(300, 100));
      await tester.pump();
      expect(objectCount(), 3, reason: '2 free points + the ratio point');

      // World is y-up with the origin at the canvas top-left, so the taps
      // sit at (100, -100) and (300, -100); t = 1/4 lands at (150, -100).
      final ratioPoint = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<SegmentRatioPoint>()
          .single;
      expect(ratioPoint.ratio, 0.25);
      expect(ratioPoint.position, const Vec2(150, -100));

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(objectCount(), 0);
    },
  );

  testWidgets(
    'three-point circle via the circles menu: three taps, one undo unit, '
    'and the circles icon (not the lines one) is highlighted',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      await tester.tap(find.byIcon(Icons.circle_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Circle through three points'));
      await tester.pumpAndSettle();

      // Both menus activate a ThreePointTool; the highlight must follow
      // the builder, so only the circles icon lights up.
      final theme = Theme.of(tester.element(find.byType(AppBar)));
      // The active tint arrives through the ambient IconTheme (see
      // `_ToolGroup`), so read the effective colour, not the property.
      Color? iconColor(IconData icon) {
        final finder = find.byIcon(icon);
        return tester.widget<Icon>(finder).color ??
            IconTheme.of(tester.element(finder)).color;
      }

      expect(iconColor(Icons.circle_outlined), theme.colorScheme.primary);
      expect(iconColor(Icons.timeline), isNot(theme.colorScheme.primary));

      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      await tester.tapAt(origin + const Offset(300, 100));
      await tester.pump();
      expect(objectCount(), 0, reason: 'no commit until the third point');
      await tester.tapAt(origin + const Offset(100, 300));
      await tester.pump();
      expect(objectCount(), 4, reason: '3 free points + the circle');

      // Right angle at the first tap, so the circumcircle is centered on
      // the hypotenuse midpoint (world is y-up: taps sit at y < 0).
      final circle = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<ThreePointCircle>()
          .single;
      expect(circle.circle!.center.closeTo(const Vec2(200, -200)), isTrue);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(objectCount(), 0);
    },
  );

  testWidgets('compass via the circles menu: radius from the first two taps, '
      'centered on the third', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compass'));
    await tester.pumpAndSettle();

    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(150, 100));
    await tester.pump();
    expect(objectCount(), 0, reason: 'no commit until the center lands');
    await tester.tapAt(origin + const Offset(300, 300));
    await tester.pump();
    expect(objectCount(), 4, reason: '3 free points + the circle');

    final circle = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<CompassCircle>()
        .single;
    expect(circle.circle!.center.closeTo(const Vec2(300, -300)), isTrue);
    expect(circle.circle!.radius, closeTo(50, 1e-9));

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('ray via the two-point menu: two taps, one undo unit', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ray'));
    await tester.pumpAndSettle();

    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 200));
    await tester.pump();
    expect(objectCount(), 3, reason: '2 free points + the ray');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('arc via the circles menu: three taps, one undo unit', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arc'));
    await tester.pumpAndSettle();

    await tester.tapAt(origin + const Offset(100, 100)); // start
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 180)); // via
    await tester.pump();
    expect(objectCount(), 0, reason: 'no commit until the end point');
    await tester.tapAt(origin + const Offset(300, 100)); // end
    await tester.pump();
    expect(objectCount(), 4, reason: '3 free points + the arc');

    final arc = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<Arc>()
        .single;
    expect(arc.isDefined, isTrue);
    expect(arc.circle!.center.closeTo(const Vec2(200, -77.5)), isTrue);
    expect(
      arc.containsAngle(arc.circle!.angleAt(const Vec2(200, -180))),
      isTrue,
      reason: 'the drawn branch passes the via point',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('circle segment via the circles menu: the middle tap picks the '
      'side, and it starts filled', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circle segment'));
    await tester.pumpAndSettle();

    for (final tap in const [
      Offset(300, 200),
      Offset(200, 100),
      Offset(100, 200),
    ]) {
      await tester.tapAt(origin + tap);
      await tester.pump();
    }
    expect(objectCount(), 4, reason: '3 free points + the region');
    final segment = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<CircleSegment>()
        .single;
    expect(segment.circle!.radius, closeTo(100, 1e-9));
    expect(segment.sweep, closeTo(math.pi, 1e-9));
    expect(segment.attributes.fillAlpha, 0.25);

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('sector via the circles menu: center, rim (radius + start), '
      'then the angle point', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sector'));
    await tester.pumpAndSettle();

    await tester.tapAt(origin + const Offset(200, 200)); // center
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 200)); // rim
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 100)); // angle point
    await tester.pump();
    expect(objectCount(), 4, reason: '3 free points + the sector');

    final sector = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<Sector>()
        .single;
    expect(sector.circle!.center.closeTo(const Vec2(200, -200)), isTrue);
    expect(sector.circle!.radius, closeTo(100, 1e-9));
    expect(sector.startAngle, closeTo(0, 1e-9));
    expect(
      sector.sweep,
      closeTo(math.pi / 2, 1e-9),
      reason:
          'the third tap is straight up from the center (world '
          'is y-up), a quarter turn CCW from the rim',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('vertex angle via the angles menu: three taps, one undo unit, '
      'and the angles icon is highlighted', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.square_foot));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angle'));
    await tester.pumpAndSettle();

    // The merged AngleTool — the angles icon must light up, not the
    // lines or circles ones.
    final theme = Theme.of(tester.element(find.byType(AppBar)));
    Color? iconColor(IconData icon) {
      final finder = find.byIcon(icon);
      return tester.widget<Icon>(finder).color ??
          IconTheme.of(tester.element(finder)).color;
    }

    expect(iconColor(Icons.square_foot), theme.colorScheme.primary);
    expect(iconColor(Icons.circle_outlined), isNot(theme.colorScheme.primary));
    expect(iconColor(Icons.timeline), isNot(theme.colorScheme.primary));

    await tester.tapAt(origin + const Offset(300, 100)); // arm
    await tester.pump();
    await tester.tapAt(origin + const Offset(100, 100)); // vertex
    await tester.pump();
    await tester.tapAt(origin + const Offset(100, 10)); // arm
    await tester.pump();
    expect(objectCount(), 4, reason: '3 free points + the angle');

    final angle = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<VertexAngle>()
        .single;
    expect(angle.angle!.vertex.closeTo(const Vec2(100, -100)), isTrue);
    expect(
      angle.angle!.measure,
      closeTo(math.pi / 2, 1e-9),
      reason: 'CCW from the +x arm to the +y arm (world is y-up)',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 0);
  });

  testWidgets('line angle via the angles menu: tap two existing lines, '
      'marks the acute angle at their crossing', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    Future<void> makeLine(Offset from, Offset to) async {
      await tester.tap(find.byIcon(Icons.timeline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Line'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + from);
      await tester.pump();
      await tester.tapAt(origin + to);
      await tester.pump();
    }

    await makeLine(const Offset(100, 100), const Offset(300, 100));
    await makeLine(const Offset(100, 100), const Offset(100, 300));
    expect(
      objectCount(),
      5,
      reason: 'the second line reuses the shared corner point',
    );

    await tester.tap(find.byIcon(Icons.square_foot));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angle'));
    await tester.pumpAndSettle();

    await tester.tapAt(origin + const Offset(200, 100)); // horizontal line
    await tester.pump();
    expect(objectCount(), 5, reason: 'no commit until the second line');
    await tester.tapAt(origin + const Offset(100, 200)); // vertical line
    await tester.pump();
    expect(objectCount(), 6);

    final angle = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<LineAngle>()
        .single;
    expect(angle.angle!.vertex.closeTo(const Vec2(100, -100)), isTrue);
    expect(angle.angle!.measure, closeTo(math.pi / 2, 1e-9));

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 5, reason: 'only the angle is one undo unit');
  });

  testWidgets(
    'move/select mode: tap selects, shift-tap toggles, empty tap clears',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      // Two points, then back to move/select mode.
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Point'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      await tester.tapAt(origin + const Offset(200, 100));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
      await tester.pump();

      final ids = [
        for (final object
            in container.read(constructionProvider).construction.objects)
          object.id,
      ];
      Set<String> selection() => container.read(selectionProvider);

      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(selection(), {ids[0]});

      // A plain click moves the selection rather than growing it.
      await tester.tapAt(origin + const Offset(200, 100));
      await tester.pump();
      expect(selection(), {ids[1]});

      // Shift-click adds…
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(selection(), {ids[0], ids[1]});

      // …and removes.
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      expect(selection(), {ids[1]});
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

      // Empty canvas clears (even a shift-click keeps nothing to toggle).
      await tester.tapAt(origin + const Offset(400, 300));
      await tester.pump();
      expect(selection(), isEmpty);
    },
  );

  testWidgets('long-press toggles an object in the selection — the touch '
      'shift-click; empty-canvas long-press keeps the selection', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // Two points, then back to move/select mode.
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();

    final ids = [
      for (final object
          in container.read(constructionProvider).construction.objects)
        object.id,
    ];
    Set<String> selection() => container.read(selectionProvider);

    Future<void> longPressAt(Offset screen) async {
      final gesture = await tester.startGesture(origin + screen);
      await tester.pump(const Duration(seconds: 1)); // past kLongPressTimeout
      await gesture.up();
      await tester.pump();
    }

    // Tap the first, long-press the second: both selected.
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await longPressAt(const Offset(200, 100));
    expect(selection(), {ids[0], ids[1]});

    // Long-press again removes it (toggle, like shift-click)…
    await longPressAt(const Offset(200, 100));
    expect(selection(), {ids[0]});

    // …and an empty-canvas long-press does NOT clear — that is the plain
    // tap's job; an accidental hold must not drop the selection.
    await longPressAt(const Offset(400, 300));
    expect(selection(), {ids[0]});
  });

  testWidgets('with a tool active a long-press is a slow tap: the tool gets '
      'the input and the selection stays untouched', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // Point tool active: the long-press recognizer must not be in the
    // arena, so a held tap still commits through onTapUp.
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(origin + const Offset(150, 150));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pump();

    expect(objectCount(), 1, reason: 'the slow tap still placed the point');
    expect(container.read(selectionProvider), isEmpty);
  });

  testWidgets('taps while a tool is active never touch the selection', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // A point, selected in move/select mode.
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    final selected = container.read(selectionProvider);
    expect(selected, hasLength(1));

    // Back in the point tool: a tap the tool ignores (the existing
    // point) and one it commits (empty canvas) both leave the
    // selection alone. (`.last`: the open inspector also shows a
    // "Point" kind header, the flyout item is the later one.)
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point').last);
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 200));
    await tester.pump();
    expect(objectCount(), 2);
    expect(container.read(selectionProvider), selected);
  });

  testWidgets('rubber band from empty canvas selects what it encloses; a band '
      'over nothing clears', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();

    final ids = [
      for (final object
          in container.read(constructionProvider).construction.objects)
        object.id,
    ];
    Set<String> selection() => container.read(selectionProvider);

    // Drag up-left from empty canvas across both points.
    final band = await tester.startGesture(origin + const Offset(350, 250));
    await band.moveTo(origin + const Offset(80, 60));
    await tester.pump();
    await band.up();
    await tester.pump();
    expect(selection(), {ids[0], ids[1]});

    // A band over empty space replaces the selection with nothing.
    final empty = await tester.startGesture(origin + const Offset(400, 300));
    await empty.moveTo(origin + const Offset(500, 400));
    await tester.pump();
    await empty.up();
    await tester.pump();
    expect(selection(), isEmpty);
  });

  testWidgets('under view rotation the band selects what is visually '
      'inside it, not its corners\' world box', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    const state = ViewportState(rotation: math.pi / 4);
    container.read(viewportProvider.notifier).set(state);
    await tester.pump();

    // One point on the band's screen strip, one 80 px below it — the
    // second is outside the band on screen but *inside* the world rect
    // its two drag corners span, which a world-rect test would take.
    const viewport = CanvasViewport(state);
    final construction = container.read(constructionProvider).construction;
    construction
      ..add(
        FreePoint(
          id: 'inside',
          position: viewport.screenToWorld(const Offset(200, 120)),
        ),
      )
      ..add(
        FreePoint(
          id: 'below',
          position: viewport.screenToWorld(const Offset(200, 200)),
        ),
      );
    await tester.pump();

    final band = await tester.startGesture(origin + const Offset(100, 100));
    await band.moveTo(origin + const Offset(300, 140));
    await tester.pump();
    await band.up();
    await tester.pump();

    expect(container.read(selectionProvider), {'inside'});
  });

  testWidgets('shift rubber band adds to the selection instead of replacing', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();

    final ids = [
      for (final object
          in container.read(constructionProvider).construction.objects)
        object.id,
    ];

    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    expect(container.read(selectionProvider), {ids[0]});

    // Shift-band around only the second point keeps the first selected.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    final band = await tester.startGesture(origin + const Offset(390, 160));
    await band.moveTo(origin + const Offset(260, 60));
    await tester.pump();
    await band.up();
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

    expect(container.read(selectionProvider), {ids[0], ids[1]});
  });

  testWidgets('drags starting on an object, or with a tool active, do not '
      'rubber band', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();

    // Point tool still active: a drag across the point selects nothing.
    final toolDrag = await tester.startGesture(origin + const Offset(50, 50));
    await toolDrag.moveTo(origin + const Offset(300, 300));
    await tester.pump();
    await toolDrag.up();
    await tester.pump();
    expect(container.read(selectionProvider), isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();

    // Move/select mode, but the drag starts on the point itself: that is
    // a future move-drag, not a band.
    final onObject = await tester.startGesture(origin + const Offset(100, 100));
    await onObject.moveTo(origin + const Offset(300, 300));
    await tester.pump();
    await onObject.up();
    await tester.pump();
    expect(container.read(selectionProvider), isEmpty);
  });

  testWidgets('dragging a free point moves it; one undo restores it', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();

    FreePoint point() => container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<FreePoint>()
        .single;

    final drag = await tester.startGesture(origin + const Offset(100, 100));
    await drag.moveTo(origin + const Offset(250, 180));
    await tester.pump();
    expect(
      point().position,
      const Vec2(250, -180),
      reason: 'the preview tracks the pointer frame by frame',
    );
    await drag.up();
    await tester.pump();
    expect(point().position, const Vec2(250, -180));

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(
      point().position,
      const Vec2(100, -100),
      reason: 'the whole gesture is one undo unit',
    );
  });

  testWidgets(
    'dragging a segment rigidly translates its endpoints, one undo unit',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      await tester.tap(find.byIcon(Icons.timeline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Segment'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      await tester.tapAt(origin + const Offset(300, 100));
      await tester.pump();
      container.read(toolProvider.notifier).deactivate(); // move/select mode
      await tester.pump();

      List<Vec2> endpoints() => [
        for (final object
            in container
                .read(constructionProvider)
                .construction
                .objects
                .whereType<FreePoint>())
          object.position!,
      ];

      // Grab the segment between its endpoints and drag.
      final drag = await tester.startGesture(origin + const Offset(200, 100));
      await drag.moveTo(origin + const Offset(220, 160));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(endpoints(), [
        const Vec2(120, -160),
        const Vec2(320, -160),
      ], reason: 'both defining points shift by the drag delta');

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(endpoints(), [const Vec2(100, -100), const Vec2(300, -100)]);
    },
  );

  testWidgets('a derived point refuses to drag', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Midpoint or center'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 100));
    await tester.pump();
    container.read(toolProvider.notifier).deactivate(); // move/select mode
    await tester.pump();

    // The midpoint sits at (200, 100) on screen; dragging it does nothing
    // (and must not open a rubber band underneath it either).
    final drag = await tester.startGesture(origin + const Offset(200, 100));
    await drag.moveTo(origin + const Offset(300, 250));
    await tester.pump();
    await drag.up();
    await tester.pump();

    final midpoint = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<Midpoint>()
        .single;
    expect(midpoint.position, const Vec2(200, -100));
    expect(container.read(selectionProvider), isEmpty);
  });

  testWidgets(
    'dragging a point-on-object slides it along its curve, one undo unit',
    (tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));

      // A horizontal segment, then a point constrained onto it.
      await tester.tap(find.byIcon(Icons.timeline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Segment'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      await tester.tapAt(origin + const Offset(300, 100));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Point'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(200, 100));
      await tester.pump();
      container.read(toolProvider.notifier).deactivate(); // move/select mode
      await tester.pump();

      PointOnObject point() => container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<PointOnObject>()
          .single;
      expect(point().position, const Vec2(200, -100));

      // Drag well past the pan slop (~36 px), pulling away from the segment:
      // the point must slide along it, not leave it (and not translate the
      // segment's endpoints).
      final drag = await tester.startGesture(origin + const Offset(200, 100));
      await drag.moveTo(origin + const Offset(260, 220));
      await tester.pump();
      expect(
        point().position,
        const Vec2(260, -100),
        reason: 'the preview projects the pointer onto the carrier',
      );
      await drag.up();
      await tester.pump();
      expect(point().position, const Vec2(260, -100));

      final endpoints = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<FreePoint>()
          .map((p) => p.position)
          .toList();
      expect(endpoints, [
        const Vec2(100, -100),
        const Vec2(300, -100),
      ], reason: 'sliding the constrained point never moves the curve');

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(
        point().position,
        const Vec2(200, -100),
        reason: 'the whole slide is one undo unit',
      );
    },
  );

  testWidgets('dragging a compass circle moves only its center — the radius '
      'points stay put', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compass'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100)); // radius point 1
    await tester.pump();
    await tester.tapAt(origin + const Offset(150, 100)); // radius point 2
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 200)); // center
    await tester.pump();
    container.read(toolProvider.notifier).deactivate(); // move/select mode
    await tester.pump();

    List<Vec2> freePositions() => [
      for (final object
          in container
              .read(constructionProvider)
              .construction
              .objects
              .whereType<FreePoint>())
        object.position!,
    ];

    // Grab the rim (radius 50, right of the center) and drag.
    final drag = await tester.startGesture(origin + const Offset(350, 200));
    await drag.moveTo(origin + const Offset(380, 260));
    await tester.pump();
    await drag.up();
    await tester.pump();
    expect(freePositions(), [
      const Vec2(100, -100),
      const Vec2(150, -100),
      const Vec2(330, -260),
    ], reason: 'only the center translates; the radius pair is a measurement');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(freePositions(), [
      const Vec2(100, -100),
      const Vec2(150, -100),
      const Vec2(300, -200),
    ], reason: 'the whole drag is one undo unit');
  });

  testWidgets('dragging a circumcircle vertex recomputes the circle, and undo '
      'restores it', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circle through three points'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 250));
    await tester.pump();
    container.read(toolProvider.notifier).deactivate(); // move/select mode
    await tester.pump();

    ThreePointCircle circle() => container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<ThreePointCircle>()
        .single;
    final centerBefore = circle().circle!.center;

    // Drag the apex vertex; the circumcircle must track it live and land
    // equidistant from all three vertices after the gesture.
    final drag = await tester.startGesture(origin + const Offset(200, 250));
    await drag.moveTo(origin + const Offset(200, 320));
    await tester.pump();
    expect(
      circle().circle!.center,
      isNot(centerBefore),
      reason: 'the preview recomputes dependents frame by frame',
    );
    await drag.up();
    await tester.pump();

    final moved = circle().circle!;
    for (final vertex in const [
      Vec2(100, -100),
      Vec2(300, -100),
      Vec2(200, -320),
    ]) {
      expect(
        moved.center.distanceTo(vertex),
        closeTo(moved.radius, defaultEpsilon),
      );
    }

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(
      circle().circle!.center.closeTo(centerBefore),
      isTrue,
      reason: 'undoing the drag restores the dependent too',
    );
  });

  testWidgets('double-clicking the active group icon deactivates the tool and '
      'stops point placement', (tester) async {
    await pumpEditor(tester);
    final toolButton = find.byIcon(Icons.control_point);

    await tester.tap(toolButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    await tester.tapAt(origin + const Offset(50, 50));
    await tester.pump();
    expect(objectCount(), 1);

    // Double-click the highlighted group icon: the tool deactivates and
    // the flyout must not open.
    await tester.tap(toolButton);
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(toolButton);
    await tester.pumpAndSettle();
    expect(find.text('Point'), findsNothing, reason: 'no menu opened');

    await tester.tapAt(origin + const Offset(150, 50));
    await tester.pump();
    expect(objectCount(), 1, reason: 'move/select mode places nothing');
  });

  testWidgets('plain scroll pans the canvas — content moves against the '
      'delta, scale untouched', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final cursor = origin + const Offset(240, 180);
    final before = CanvasViewport(container.read(viewportProvider));
    final fixedWorld = before.screenToWorld(cursor - origin);
    final screenBefore = before.worldToScreen(fixedWorld);

    // Wheel down + right: the camera moves with the delta, so content
    // scrolls up and left like a document.
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(cursor);
    await tester.sendEventToBinding(pointer.scroll(const Offset(40, 100)));
    await tester.pump();

    final after = CanvasViewport(container.read(viewportProvider));
    expect(after.state.scale, 1, reason: 'plain scroll never zooms');
    final screenAfter = after.worldToScreen(fixedWorld);
    expect(screenAfter.dx - screenBefore.dx, closeTo(-40, 1e-9));
    expect(screenAfter.dy - screenBefore.dy, closeTo(-100, 1e-9));

    // Scrolling back restores the exact original pan.
    await tester.sendEventToBinding(pointer.scroll(const Offset(-40, -100)));
    await tester.pump();
    expect(container.read(viewportProvider).pan, before.state.pan);
  });

  testWidgets('Ctrl + scroll zooms about the cursor', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final cursor = origin + const Offset(240, 180);
    final before = CanvasViewport(container.read(viewportProvider));
    final fixedWorld = before.screenToWorld(cursor - origin);

    // Scroll up (negative dy) with Ctrl held = zoom in.
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(cursor);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -100)));
    await tester.pump();

    final after = CanvasViewport(container.read(viewportProvider));
    expect(
      after.state.scale,
      closeTo(math.exp(100 * GeometryCanvas.scrollZoomPerPixel), 1e-9),
    );
    final focalAfter = after.worldToScreen(fixedWorld);
    expect(
      focalAfter.dx,
      closeTo(cursor.dx - origin.dx, 1e-6),
      reason: 'the world point under the cursor must not move',
    );
    expect(
      focalAfter.dy,
      closeTo(cursor.dy - origin.dy, 1e-6),
      reason: 'the world point under the cursor must not move',
    );

    // Scrolling back down by the same amount restores 100 % exactly
    // (exponential mapping is symmetric).
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(container.read(viewportProvider).scale, closeTo(1, 1e-9));
  });

  testWidgets('a PointerScaleEvent (browser trackpad pinch) zooms about '
      'the cursor', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final cursor = origin + const Offset(240, 180);
    final before = CanvasViewport(container.read(viewportProvider));
    final fixedWorld = before.screenToWorld(cursor - origin);

    await tester.sendEventToBinding(
      PointerScaleEvent(position: cursor, scale: 1.25),
    );
    await tester.pump();

    final after = CanvasViewport(container.read(viewportProvider));
    expect(after.state.scale, closeTo(1.25, 1e-9));
    final focalAfter = after.worldToScreen(fixedWorld);
    expect(
      focalAfter.dx,
      closeTo(cursor.dx - origin.dx, 1e-6),
      reason: 'the world point under the cursor must not move',
    );
    expect(
      focalAfter.dy,
      closeTo(cursor.dy - origin.dy, 1e-6),
      reason: 'the world point under the cursor must not move',
    );
  });

  testWidgets('scroll pan works with a tool active and adds nothing', (
    tester,
  ) async {
    await pumpEditor(tester);
    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();

    final cursor = tester.getCenter(find.byType(GeometryCanvas));
    final panBefore = container.read(viewportProvider).pan;
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(cursor);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -50)));
    await tester.pump();

    expect(container.read(viewportProvider).pan, isNot(panBefore));
    expect(container.read(viewportProvider).scale, 1);
    expect(objectCount(), 0);
  });

  testWidgets('Alt+scroll rotates about the cursor without zooming; a '
      'deliberate angle survives the quiet period', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final cursor = origin + const Offset(240, 180);
    final fixedWorld = const CanvasViewport(ViewportState())
        .screenToWorld(cursor - origin);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(cursor);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -100)));
    await tester.pump();
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -100)));
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

    final after = CanvasViewport(container.read(viewportProvider));
    expect(
      after.state.rotation,
      closeTo(0.6, 1e-9),
      reason: 'scroll-up must turn counterclockwise at 0.003 rad/px',
    );
    expect(after.state.scale, 1, reason: 'Alt+scroll never zooms');
    final focalAfter = after.worldToScreen(fixedWorld);
    expect(
      focalAfter.dx,
      closeTo(cursor.dx - origin.dx, 1e-6),
      reason: 'the world point under the cursor must not move',
    );
    expect(
      focalAfter.dy,
      closeTo(cursor.dy - origin.dy, 1e-6),
      reason: 'the world point under the cursor must not move',
    );

    // Quiet period passes: 0.6 rad is a deliberate angle, no snap.
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(viewportProvider).rotation, closeTo(0.6, 1e-9));
    expect(objectCount(), 0);
  });

  testWidgets('a nearly-level Alt+scroll snaps straight after the wheel '
      'quiet period', (tester) async {
    await pumpEditor(tester);
    final cursor = tester.getCenter(find.byType(GeometryCanvas));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(cursor);
    // 10 px → 0.03 rad ≈ 1.7°, inside the 2° snap.
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -10)));
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

    expect(
      container.read(viewportProvider).rotation,
      closeTo(0.03, 1e-9),
      reason: 'the angle applies immediately, snap comes later',
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      container.read(viewportProvider).rotation,
      0,
      reason: 'close enough to straight is straight',
    );
  });

  testWidgets('a trackpad pan-zoom twist rotates the view (native '
      'desktop path)', (tester) async {
    await pumpEditor(tester);
    final center = tester.getCenter(find.byType(GeometryCanvas));

    final gesture = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    await gesture.panZoomStart(center);
    await tester.pump();
    // Cumulative rotation samples like macOS reports them: clockwise-
    // positive on screen, so a negative stream turns the view CCW.
    for (var step = 1; step <= 5; step++) {
      await gesture.panZoomUpdate(center, rotation: -0.1 * step);
      await tester.pump();
    }
    await gesture.panZoomEnd();
    await tester.pump();

    final state = container.read(viewportProvider);
    expect(
      state.rotation,
      greaterThan(0.2),
      reason: 'pan-zoom rotation must reach the twist gate',
    );
    expect(state.rotation, lessThanOrEqualTo(0.5));
    expect(state.scale, closeTo(1, 1e-9));
    expect(container.read(selectionProvider), isEmpty);
    expect(objectCount(), 0);
  });

  testWidgets('the compass floats beside the switch, top-right, while '
      'rotated and levels the view about the canvas center', (tester) async {
    await pumpEditor(tester);
    const compass = ValueKey('compass-button');
    expect(
      find.byKey(compass),
      findsNothing,
      reason: 'a level view shows no compass',
    );

    const rotated = ViewportState(pan: Vec2(3, 4), scale: 2, rotation: 0.5);
    container.read(viewportProvider.notifier).set(rotated);
    await tester.pump();
    expect(find.byKey(compass), findsOneWidget);

    // Phase 60: the chip sits on the canvas (map-app convention), inset
    // from its top-right corner, with a live degrees readout.
    final canvasRect = tester.getRect(find.byType(GeometryCanvas));
    final chipRect = tester.getRect(find.byKey(compass));
    expect(
      chipRect.top,
      canvasRect.top + 12,
      reason: 'the compass floats over the canvas, not the app bar',
    );
    final switchRect = tester.getRect(
      find.byKey(const ValueKey('view-switch')),
    );
    expect(switchRect.right, canvasRect.right - 12);
    expect(chipRect.right, switchRect.left - 8);
    expect(chipRect.left, greaterThan(canvasRect.left));
    expect(chipRect.bottom, lessThan(canvasRect.bottom));
    expect(
      find.descendant(of: find.byKey(compass), matching: find.text('29°')),
      findsOneWidget,
      reason: '0.5 rad reads as 29°',
    );

    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final centerLocal = tester.getCenter(find.byType(GeometryCanvas)) - origin;
    final centerWorld = const CanvasViewport(rotated)
        .screenToWorld(centerLocal);

    await tester.tap(find.byKey(compass));
    await tester.pump();

    final leveled = container.read(viewportProvider);
    expect(leveled.rotation, 0);
    expect(leveled.scale, 2, reason: 'leveling never rezooms');
    final centerAfter = CanvasViewport(leveled).worldToScreen(centerWorld);
    expect(
      centerAfter.dx,
      closeTo(centerLocal.dx, 1e-6),
      reason: 'the view pivots about the canvas center',
    );
    expect(
      centerAfter.dy,
      closeTo(centerLocal.dy, 1e-6),
      reason: 'the view pivots about the canvas center',
    );
    expect(
      find.byKey(compass),
      findsNothing,
      reason: 'level again — the compass retires',
    );
  });

  testWidgets('pinch zooms about the fingers, and never rubber-bands', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final focal = tester.getCenter(find.byType(GeometryCanvas));
    final fixedWorld = const CanvasViewport(ViewportState())
        .screenToWorld(focal - origin);

    // Two fingers 80 px apart spreading to 200 px in small alternating
    // steps (real pinches interleave per-finger moves the same way; big
    // single moves would skew the focal point mid-gesture).
    final g1 = await tester.createGesture();
    await g1.down(focal - const Offset(40, 0));
    final g2 = await tester.createGesture();
    await g2.down(focal + const Offset(40, 0));
    await tester.pump();
    for (var step = 0; step < 10; step++) {
      await g1.moveBy(const Offset(-6, 0));
      await g2.moveBy(const Offset(6, 0));
      await tester.pump();
    }
    await g1.up();
    await g2.up();
    await tester.pump();

    final after = CanvasViewport(container.read(viewportProvider));
    // Exact factor depends on where the recognizer's slop ran out, but a
    // 80→200 px spread must land solidly past 2× and pin the focal point
    // to within the slop the baseline swallowed.
    expect(after.state.scale, greaterThan(1.5));
    expect(after.state.scale, lessThan(3.0));
    final focalWorldOnScreen = after.worldToScreen(fixedWorld);
    expect(
      (focalWorldOnScreen - (focal - origin)).distance,
      lessThan(10),
      reason: 'the world point between the fingers must stay put',
    );
    expect(
      container.read(selectionProvider),
      isEmpty,
      reason: 'a pinch must not open a rubber band',
    );
    expect(objectCount(), 0);
  });

  testWidgets('two-finger twist rotates the view counterclockwise, '
      'pinning the focal point', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final center = tester.getCenter(find.byType(GeometryCanvas));
    final fixedWorld = const CanvasViewport(ViewportState())
        .screenToWorld(center - origin);

    // Fingers 100 px above/below the center walking a quarter circle
    // counterclockwise on screen (decreasing screen angle φ — screen y
    // is down, so increasing φ would be visually clockwise).
    Offset finger(double phi) =>
        center + Offset(100 * math.cos(phi), 100 * math.sin(phi));
    final g1 = await tester.createGesture();
    await g1.down(finger(-math.pi / 2));
    final g2 = await tester.createGesture();
    await g2.down(finger(math.pi / 2));
    await tester.pump();
    const steps = 12;
    for (var step = 1; step <= steps; step++) {
      final delta = -(math.pi / 2) * step / steps;
      await g1.moveTo(finger(-math.pi / 2 + delta));
      await g2.moveTo(finger(math.pi / 2 + delta));
      await tester.pump();
    }
    await g1.up();
    await g2.up();
    await tester.pump();

    final after = CanvasViewport(container.read(viewportProvider));
    // A quarter turn minus what arming rebaselined away (~0.1 rad plus
    // recognizer slop): solidly positive (counterclockwise), short of π/2.
    expect(after.state.rotation, greaterThan(1.0));
    expect(after.state.rotation, lessThanOrEqualTo(math.pi / 2 + 0.01));
    expect(
      after.state.scale,
      closeTo(1, 0.01),
      reason: 'fingers kept their span — a twist must not zoom',
    );
    final focalAfter = after.worldToScreen(fixedWorld);
    expect(
      (focalAfter - (center - origin)).distance,
      lessThan(10),
      reason: 'the world point between the fingers must stay put',
    );
    expect(
      container.read(selectionProvider),
      isEmpty,
      reason: 'a twist must not open a rubber band',
    );
    expect(objectCount(), 0);
  });

  testWidgets('a small twist never arms — plain pinches cannot drift '
      'the angle', (tester) async {
    await pumpEditor(tester);
    final center = tester.getCenter(find.byType(GeometryCanvas));

    // ~4.6° total (0.08 rad), below the 0.1 rad arming threshold, walked
    // in steps like a wobbly pinch would.
    Offset finger(double phi) =>
        center + Offset(100 * math.cos(phi), 100 * math.sin(phi));
    final g1 = await tester.createGesture();
    await g1.down(finger(-math.pi / 2));
    final g2 = await tester.createGesture();
    await g2.down(finger(math.pi / 2));
    await tester.pump();
    for (var step = 1; step <= 4; step++) {
      final delta = -0.08 * step / 4;
      await g1.moveTo(finger(-math.pi / 2 + delta));
      await g2.moveTo(finger(math.pi / 2 + delta));
      await tester.pump();
    }
    await g1.up();
    await g2.up();
    await tester.pump();

    expect(
      container.read(viewportProvider).rotation,
      0,
      reason: 'an unarmed twist must leave the view exactly level',
    );
  });

  testWidgets('mouse pointers never twist — rotation is touch-only', (
    tester,
  ) async {
    await pumpEditor(tester);
    final center = tester.getCenter(find.byType(GeometryCanvas));

    Offset finger(double phi) =>
        center + Offset(100 * math.cos(phi), 100 * math.sin(phi));
    final g1 = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await g1.down(finger(-math.pi / 2));
    final g2 = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await g2.down(finger(math.pi / 2));
    await tester.pump();
    const steps = 12;
    for (var step = 1; step <= steps; step++) {
      final delta = -(math.pi / 2) * step / steps;
      await g1.moveTo(finger(-math.pi / 2 + delta));
      await g2.moveTo(finger(math.pi / 2 + delta));
      await tester.pump();
    }
    await g1.up();
    await g2.up();
    await tester.pump();

    expect(container.read(viewportProvider).rotation, 0);
  });

  testWidgets('two-finger drag pans without zooming or banding', (
    tester,
  ) async {
    await pumpEditor(tester);
    final center = tester.getCenter(find.byType(GeometryCanvas));
    final before = container.read(viewportProvider);

    // Fingers separated *perpendicular* to the drag: sequential
    // per-finger moves then barely disturb the span (√(200²+10²) ≈ 200),
    // so no incidental zoom sneaks into the baseline.
    final g1 = await tester.createGesture();
    await g1.down(center - const Offset(0, 100));
    final g2 = await tester.createGesture();
    await g2.down(center + const Offset(0, 100));
    await tester.pump();
    for (var step = 0; step < 8; step++) {
      await g1.moveBy(const Offset(10, 0));
      await g2.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await g1.up();
    await g2.up();
    await tester.pump();

    final after = container.read(viewportProvider);
    // Content follows the fingers rightward: the world point at the
    // canvas origin moves left. The pan-slop the recognizer swallows
    // before accepting keeps the exact distance from being 80/scale.
    expect(after.pan.x, lessThan(before.pan.x - 30));
    expect(after.pan.y, closeTo(before.pan.y, 1));
    expect(after.scale, closeTo(1, 0.01));
    expect(container.read(selectionProvider), isEmpty);
  });

  testWidgets('space-drag pans exactly, even over an object', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(150, 150));
    await tester.pump();
    container.read(toolProvider.notifier).deactivate();
    await tester.pump();
    final point = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<FreePoint>()
        .single;
    final positionBefore = point.position;

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    final gesture = await tester.startGesture(origin + const Offset(150, 150));
    // First move wins the arena and baselines the pan; the second is the
    // measured, exact displacement.
    await gesture.moveTo(origin + const Offset(180, 160));
    await tester.pump();
    await gesture.moveTo(origin + const Offset(240, 130));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);

    final after = container.read(viewportProvider);
    // (+60, -30) screen at scale 1: world-at-origin shifts (-60, -30)
    // (screen y-down, world y-up).
    expect(after.pan.x, closeTo(-60, 1e-6));
    expect(after.pan.y, closeTo(-30, 1e-6));
    expect(after.scale, 1);
    expect(
      point.position,
      positionBefore,
      reason: 'space-drag pans the viewport, never the grabbed object',
    );
    expect(container.read(selectionProvider), isEmpty);
  });

  testWidgets('fit frames the construction keeping the view angle; reset '
      'restores the default view', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 200));
    await tester.pump();

    // Wander off *rotated*, so fit demonstrably recovers the
    // construction — and (Phase 61) demonstrably keeps the angle.
    container
        .read(viewportProvider.notifier)
        .set(
          const ViewportState(pan: Vec2(5000, 5000), scale: 7, rotation: 0.9),
        );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.fit_screen));
    await tester.pump();
    final canvasSize = tester.getSize(find.byType(GeometryCanvas));
    final fitted = CanvasViewport(container.read(viewportProvider));
    expect(
      fitted.state.rotation,
      0.9,
      reason: 'fit frames, the compass levels — the angle is kept',
    );
    final points = container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<FreePoint>()
        .toList();
    final onScreen = points
        .map((p) => fitted.worldToScreen(p.position!))
        .toList();
    for (final screen in onScreen) {
      expect(screen.dx, inInclusiveRange(0, canvasSize.width));
      expect(screen.dy, inInclusiveRange(0, canvasSize.height));
    }
    final midpointOnScreen = (onScreen[0] + onScreen[1]) / 2;
    expect(midpointOnScreen.dx, closeTo(canvasSize.width / 2, 1e-6));
    expect(midpointOnScreen.dy, closeTo(canvasSize.height / 2, 1e-6));

    await tester.tap(find.byIcon(Icons.filter_center_focus));
    await tester.pump();
    expect(container.read(viewportProvider), openingView(canvasSize));
  });

  testWidgets('fingers that lift one by one without moving end the '
      'navigation: the next drag is a band', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    container
        .read(constructionProvider)
        .construction
        .add(FreePoint(id: 'p', position: const Vec2(150, -150)));
    await tester.pump();

    final one = await tester.startGesture(
      origin + const Offset(300, 300),
      kind: PointerDeviceKind.touch,
    );
    final two = await tester.startGesture(
      origin + const Offset(400, 300),
      kind: PointerDeviceKind.touch,
      pointer: 7,
    );
    for (var i = 0; i < 2; i++) {
      await one.moveBy(const Offset(0, 40));
      await two.moveBy(const Offset(0, 40));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
    final settled = container.read(viewportProvider);

    final at = CanvasViewport(settled).worldToScreen(const Vec2(150, -150));
    final band = await tester.startGesture(
      origin + at - const Offset(60, 60),
      kind: PointerDeviceKind.touch,
    );
    await band.moveBy(const Offset(60, 60));
    await band.moveBy(const Offset(60, 60));
    await tester.pump();
    await band.up();
    await tester.pumpAndSettle();
    expect(container.read(viewportProvider), settled);
    expect(container.read(selectionProvider), {'p'});
  });

  testWidgets('a second finger mid-band cancels the band instead of '
      'committing it', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(200, 200));
    await tester.pump();
    container.read(toolProvider.notifier).deactivate();
    await tester.pump();

    // Band from empty canvas grows to enclose the point…
    final g1 = await tester.startGesture(origin + const Offset(100, 100));
    await g1.moveTo(origin + const Offset(300, 300));
    await tester.pump();
    // …then a second finger lands: the gesture pivots to navigation and
    // the half-built band must evaporate, not select.
    final g2 = await tester.createGesture();
    await g2.down(origin + const Offset(320, 100));
    await tester.pump();
    await g1.moveBy(const Offset(15, 0));
    await g2.moveBy(const Offset(15, 0));
    await tester.pump();
    await g1.up();
    await g2.up();
    await tester.pump();

    expect(container.read(selectionProvider), isEmpty);
  });

  // ── Label dragging (Phase 17) ────────────────────────────────────

  /// A named free point whose label (default offset (6, −18), 12 px
  /// text) sits around local (106…, 82…) for a point at (100, 100).
  FreePoint addNamedPoint() {
    final point = FreePoint(
      id: 'a',
      position: const Vec2(100, -100),
      attributes: const ObjectAttributes(name: 'A'),
    );
    container.read(constructionProvider).construction.add(point);
    return point;
  }

  testWidgets('dragging a label stores its offset — one undo unit', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final point = addNamedPoint();
    await tester.pump();

    // Grab inside the label's text rect, well clear of the point's own
    // 8 px hit radius; the move must beat the recognizer's pan slop.
    final drag = await tester.startGesture(origin + const Offset(110, 88));
    await drag.moveTo(origin + const Offset(140, 118));
    await tester.pump();
    expect(
      point.attributes.labelDx,
      6,
      reason: 'the preview must not mutate the construction per frame',
    );
    await drag.up();
    await tester.pump();

    expect(point.attributes.labelDx, 36);
    expect(point.attributes.labelDy, 12);
    expect(
      point.position,
      const Vec2(100, -100),
      reason: 'a label drag never moves the object',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(point.attributes.labelDx, 6);
    expect(point.attributes.labelDy, -18);
  });

  testWidgets('a measurement text dragged off its anchor stays tappable '
      '(Phase 38)', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final construction = container.read(constructionProvider).construction;
    final a = FreePoint(id: 'a', position: const Vec2(100, -100));
    final b = FreePoint(id: 'b', position: const Vec2(200, -100));
    // Text offset near the 40 px clamp: the anchor at local (150, 100)
    // is well outside any hit threshold of the tap below.
    final distance = DistanceMeasurement(
      id: 'd',
      point1: a,
      point2: b,
      attributes: const ObjectAttributes(labelDx: 0, labelDy: -38),
    );
    construction
      ..add(a)
      ..add(b)
      ..add(distance);
    await tester.pump();

    // Inside the text rect (top-left local (150, 62), 12 px line).
    await tester.tapAt(origin + const Offset(160, 68));
    await tester.pump();
    expect(container.read(selectionProvider), {
      'd',
    }, reason: 'the text is the measurement\'s body');

    // An empty tap still clears — the text rect is not sticky.
    await tester.tapAt(origin + const Offset(400, 300));
    await tester.pump();
    expect(container.read(selectionProvider), isEmpty);

    // And a tap at the world anchor selects through the hit tester's
    // measurement tier even with the text far away.
    await tester.tapAt(origin + const Offset(150, 100));
    await tester.pump();
    expect(container.read(selectionProvider), {'d'});

    // Dragging the text rides the generic label drag: one
    // ChangeAttributesCommand, one undo restores the offset. The 40 px
    // move beats the recognizer's pan slop.
    final drag = await tester.startGesture(origin + const Offset(160, 68));
    await drag.moveTo(origin + const Offset(160, 108));
    await tester.pump();
    await drag.up();
    await tester.pump();
    expect(
      distance.attributes.labelDy,
      2,
      reason: '-38 start offset + 40 px drag down',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(distance.attributes.labelDy, -38);
  });

  testWidgets('a label drag clamps to the max offset radius', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final point = addNamedPoint();
    await tester.pump();

    final drag = await tester.startGesture(origin + const Offset(110, 88));
    await drag.moveTo(origin + const Offset(400, 88));
    await tester.pump();
    await drag.up();
    await tester.pump();

    final offset = Offset(point.attributes.labelDx, point.attributes.labelDy);
    expect(
      offset.distance,
      moreOrLessEquals(GeometryCanvas.labelOffsetMaxPx, epsilon: 0.001),
    );
  });

  testWidgets('a cancelled label drag rolls back without a command', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final point = addNamedPoint();
    await tester.pump();

    final drag = await tester.startGesture(origin + const Offset(110, 88));
    await drag.moveTo(origin + const Offset(140, 118));
    await tester.pump();
    await drag.cancel();
    await tester.pump();

    expect(point.attributes.labelDx, 6);
    expect(point.attributes.labelDy, -18);
    final undoIcon = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.undo),
    );
    expect(
      undoIcon.onPressed,
      isNull,
      reason: 'nothing was committed, so there is nothing to undo',
    );
  });

  testWidgets('labels are not draggable while a tool is active', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final point = addNamedPoint();
    container
        .read(toolProvider.notifier)
        .activate(PointTool(newId: () => 'unused'));
    await tester.pump();

    final drag = await tester.startGesture(origin + const Offset(110, 88));
    await drag.moveTo(origin + const Offset(140, 118));
    await tester.pump();
    await drag.up();
    await tester.pump();

    expect(point.attributes.labelDx, 6);
    expect(point.attributes.labelDy, -18);
  });

  // ── Show-value labels (Phase 35) ─────────────────────────────────

  /// A horizontal 100-unit segment with `showValue` on, between free
  /// points at world (100, −100) and (200, −100); its value label
  /// ('100.00', anchored at the midpoint) sits around local (156…, 82…).
  Segment addMeasuredSegment() {
    final construction = container.read(constructionProvider).construction;
    final a = FreePoint(id: 'a', position: const Vec2(100, -100));
    final b = FreePoint(id: 'b', position: const Vec2(200, -100));
    final segment = Segment(
      id: 's',
      point1: a,
      point2: b,
      attributes: const ObjectAttributes(showValue: true),
    );
    construction
      ..add(a)
      ..add(b)
      ..add(segment);
    return segment;
  }

  testWidgets('dragging an endpoint live-updates the painted value', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final segment = addMeasuredSegment();
    await tester.pump();
    expect(labelText(segment), '100.00');

    final drag = await tester.startGesture(origin + const Offset(200, 100));
    await drag.moveTo(origin + const Offset(250, 100));
    await tester.pump();
    expect(
      labelText(segment),
      '150.00',
      reason: 'the value follows the drag preview frame by frame',
    );
    await drag.up();
    await tester.pump();
    expect(labelText(segment), '150.00');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(labelText(segment), '100.00');
  });

  testWidgets('a value-only label is draggable like a name label', (
    tester,
  ) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final segment = addMeasuredSegment();
    await tester.pump();

    // Grab inside the value text's rect — 12 px above the segment
    // itself, outside its 8 px hit threshold, so only the label rect
    // can claim this pan.
    final drag = await tester.startGesture(origin + const Offset(170, 88));
    await drag.moveTo(origin + const Offset(200, 118));
    await tester.pump();
    await drag.up();
    await tester.pump();

    expect(segment.attributes.labelDx, 36);
    expect(segment.attributes.labelDy, 12);
    expect(
      segment.start,
      const Vec2(100, -100),
      reason: 'a label drag never moves the object',
    );
  });

  testWidgets('tapping a conic with the point tool glues a point to it '
      '(Phase 132)', (tester) async {
    // On the code before Phase 132 this threw `ArgumentError: Cannot
    // project onto an undefined curve`: the hit tester has reported
    // general conics since Phase 119, `resolvePoint` glue-probes every
    // hit curve, and `PointOnObject.near` had no branch for a conic with
    // no `CircleEq`. So the crash was reachable with two tools and six
    // taps, and nothing in the suite went near it.
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byType(ConicIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conic through five points'));
    await tester.pumpAndSettle();
    const taps = [
      Offset(120, 200),
      Offset(220, 120),
      Offset(340, 160),
      Offset(300, 280),
      Offset(160, 300),
    ];
    for (final tap in taps) {
      await tester.tapAt(origin + tap);
      await tester.pump();
    }
    expect(objectCount(), 6);

    await tester.tap(find.byIcon(Icons.control_point));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Point'));
    await tester.pumpAndSettle();
    // A tap on the conic's ink, between two of the defining points.
    await tester.tapAt(origin + const Offset(170, 145));
    await tester.pump();

    expect(objectCount(), 7);
    final construction = container.read(constructionProvider).construction;
    final glued = construction.objects.whereType<PointOnObject>().single;
    expect(glued.curve, isA<FivePointConic>());
    expect(glued.isDefined, isTrue);
    final conic = (glued.curve as FivePointConic).conic!;
    expect(
      conic.evaluate(glued.projPoint!).abs,
      lessThan(1e-6),
      reason: 'the glued point sits on the conic, not merely near it',
    );
  });

  testWidgets('the rhombus macro builds and drags in a hyperbolic '
      'document (Phase 138)', (tester) async {
    // The session-level counterpart of the engine tests: `availableUnder`
    // is checked in `collectVertex`, the figure is built by the *command*
    // path, and the third tap is position-only — none of which an engine
    // test exercises. Every one of these taps was refused before this
    // phase.
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    container
        .read(commandStackProvider.notifier)
        .execute(
          SetGeometryCommand(
            // A disc wide enough to hold the canvas: the radius is a
            // chart scale (Phase 131), and an empty document has no
            // figure to fit one to.
            const DocumentKernel(
              metric: FundamentalConic.hyperbolic,
              radius: 1000,
            ),
          ),
        );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.crop_square));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rhombus'));
    await tester.pumpAndSettle();

    for (final tap in const [
      Offset(200, 260),
      Offset(300, 260),
      Offset(300, 160),
    ]) {
      await tester.tapAt(origin + tap);
      await tester.pump();
    }

    final construction = container.read(constructionProvider).construction;
    final absolute = construction.kernel.absolute;
    final corners = [
      for (final o in construction.objects)
        if (o is GeoPoint && o.attributes.visible) o,
    ];
    expect(corners, hasLength(4), reason: 'A, B, C and D all committed');
    expect(corners.last, isA<ReflectedPoint>());

    double side(GeoPoint p, GeoPoint q) =>
        distanceBetween(absolute, p.projPoint!, q.projPoint!)!;
    void expectEquilateral(String when) {
      final target = side(corners[0], corners[1]);
      for (final pair in [
        (corners[1], corners[2]),
        (corners[2], corners[3]),
        (corners[3], corners[0]),
      ]) {
        expect(side(pair.$1, pair.$2), closeTo(target, 1e-9), reason: when);
      }
    }

    expectEquilateral('as stamped');

    // A glued corner on a CK compass circle can actually be dragged, and
    // the gesture is one undo unit. The *continuity* of D across the flat
    // configuration is not what this pins — a screen-length drag does not
    // reach it, and the equilateral check could not see it if it did
    // (D ≡ B is equilateral too). That is the engine test's 600-sample
    // sweep, in `rhombus_macro_tool_test.dart`.
    //
    // C is the tap *projected* onto its compass circle, so the grab goes
    // where the point actually is rather than where the tap was.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // deactivate
    await tester.pump();
    final viewport = CanvasViewport(container.read(viewportProvider));
    final before = corners[2].position!;
    final drag = await tester.startGesture(
      origin + viewport.worldToScreen(before),
    );
    for (final step in const [
      Offset(240, 150),
      Offset(190, 210),
      Offset(200, 300),
      Offset(280, 350),
    ]) {
      await drag.moveTo(origin + step);
      await tester.pump();
      expectEquilateral('mid-drag at $step');
    }
    await drag.up();
    await tester.pumpAndSettle();

    expectEquilateral('after the drag');
    expect(corners[2].position, isNot(before), reason: 'C actually moved');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pumpAndSettle();
    expect(
      corners[2].position,
      before,
      reason: 'the whole gesture is one undo unit',
    );
    expectEquilateral('after the undo');
  });

  testWidgets('the conic tool: five taps build one conic through them, '
      'in one undo unit (Phase 120)', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byType(ConicIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conic through five points'));
    await tester.pumpAndSettle();

    // Five screen points on an ellipse, tapped in no particular order —
    // five points determine the same conic however they arrive.
    const taps = [
      Offset(120, 200),
      Offset(220, 120),
      Offset(340, 160),
      Offset(300, 280),
      Offset(160, 300),
    ];
    for (final tap in taps) {
      await tester.tapAt(origin + tap);
      await tester.pump();
    }

    expect(objectCount(), 6, reason: 'five free points and the conic');
    final construction = container.read(constructionProvider).construction;
    final conic = construction.objects.last as FivePointConic;
    expect(conic.isDefined, isTrue);
    final shape = ConicShape.of(conic.conic!);
    for (final point in conic.points) {
      expect(shape.distanceTo(point.position!), lessThan(1e-9));
    }

    container.read(commandStackProvider.notifier).undo();
    expect(objectCount(), 0, reason: 'the whole step is one undo unit');
  });

  testWidgets('the Conics group: a parabola from a focus and a directrix '
      '(Phase 120b)', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // A vertical directrix, then the parabola tool over it and a focus.
    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Line'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(120, 80));
    await tester.pump();
    await tester.tapAt(origin + const Offset(120, 320));
    await tester.pump();
    expect(objectCount(), 3);

    await tester.tap(find.byType(ConicIcon));
    await tester.pumpAndSettle();
    // `ToolMenuRow` puts the parenthesized explanation on its own
    // dimmed line, so the tappable text is the bare name.
    await tester.tap(find.text('Parabola'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(260, 200));
    await tester.pump();
    await tester.tapAt(origin + const Offset(120, 200));
    await tester.pump();

    expect(objectCount(), 5, reason: 'the focus and the parabola');
    final construction = container.read(constructionProvider).construction;
    final parabola = construction.objects.last as FocalConic;
    expect(parabola.eccentricity, 1);
    expect(parabola.isDefined, isTrue);
    expect(ConicShape.of(parabola.conic!).kind, ConicClass.parabola);

    container.read(commandStackProvider.notifier).undo();
    expect(objectCount(), 3, reason: 'the whole step is one undo unit');
  });

  testWidgets('the Conics group: an ellipse from two foci and a point '
      '(Phase 120b)', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    await tester.tap(find.byType(ConicIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ellipse'));
    await tester.pumpAndSettle();
    for (final tap in const [
      Offset(160, 200),
      Offset(280, 200),
      Offset(340, 260),
    ]) {
      await tester.tapAt(origin + tap);
      await tester.pump();
    }

    expect(objectCount(), 4);
    final construction = container.read(constructionProvider).construction;
    final ellipse = construction.objects.last as BifocalConic;
    expect(ellipse.difference, isFalse);
    expect(ConicShape.of(ellipse.conic!).kind, ConicClass.ellipse);
    // It passes through the third tap, and not through the foci.
    final shape = ConicShape.of(ellipse.conic!);
    expect(shape.distanceTo(ellipse.point.position!), lessThan(1e-9));
    expect(shape.distanceTo(ellipse.focus1.position!), greaterThan(1e-6));
  });

  testWidgets('G L then tap a circle, then a line: the whole circle '
      'reflects as one undo unit', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));

    // A circle with center (150, 150) and rim (200, 150) — radius 50.
    await tester.tap(find.byIcon(Icons.circle_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circle'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(150, 150));
    await tester.pump();
    await tester.tapAt(origin + const Offset(200, 150));
    await tester.pump();

    // A horizontal mirror line 100 px below the circle's center.
    await tester.tap(find.byIcon(Icons.timeline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Line'));
    await tester.pumpAndSettle();
    await tester.tapAt(origin + const Offset(100, 250));
    await tester.pump();
    await tester.tapAt(origin + const Offset(300, 250));
    await tester.pump();
    expect(objectCount(), 6);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();

    // Transformee first: the circle's leftmost rim point, clear of its
    // defining points; then the mirror.
    await tester.tapAt(origin + const Offset(100, 150));
    await tester.pump();
    expect(objectCount(), 6, reason: 'nothing commits until the mirror lands');
    await tester.tapAt(origin + const Offset(250, 250));
    await tester.pump();

    expect(objectCount(), 9, reason: '2 image points + the image circle');
    final objects = container
        .read(constructionProvider)
        .construction
        .objects
        .toList();
    final source = objects[2] as CircleCenterPoint;
    final image = objects.last as CircleCenterPoint;
    expect(image.center, isA<ReflectedPoint>());
    expect(image.circle!.radius, closeTo(source.circle!.radius, 1e-9));
    expect(
      image.circle!.center.closeTo(
        source.circle!.center + const Vec2(0, -200),
        1e-9,
      ),
      isTrue,
      reason: 'mirrored across the line 100 px below the center',
    );

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(objectCount(), 6, reason: 'the image is one undo unit');
  });

  testWidgets('pointer-kind hit threshold: a tap 12 px from a point '
      'selects on touch but misses with a mouse', (tester) async {
    await pumpEditor(tester);
    final origin = tester.getTopLeft(find.byType(GeometryCanvas));
    final world = CanvasViewport(container.read(viewportProvider))
        .screenToWorld(const Offset(200, 200));
    container
        .read(constructionProvider)
        .construction
        .add(FreePoint(id: 'a', position: world));
    await tester.pump();

    final nearby = origin + const Offset(212, 200);
    await tester.tapAt(nearby, kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(
      container.read(selectionProvider),
      isEmpty,
      reason: '12 px is outside the 8-px mouse radius',
    );

    await tester.tapAt(nearby, kind: PointerDeviceKind.touch);
    await tester.pump();
    expect(container.read(selectionProvider), {
      'a',
    }, reason: '12 px is inside the 16-px touch radius');
  });

  group('DeleteTool taps (Phase 41)', () {
    late Offset origin;

    /// A segment over two free points; the endpoints sit 200 px apart so
    /// taps can unambiguously reach a point, the segment middle, or
    /// empty canvas.
    Future<void> pumpSegmentScene(WidgetTester tester) async {
      await pumpEditor(tester);
      origin = tester.getTopLeft(find.byType(GeometryCanvas));
      final construction = container.read(constructionProvider).construction;
      final a = FreePoint(id: 'a', position: const Vec2(100, -200));
      final b = FreePoint(id: 'b', position: const Vec2(300, -200));
      construction
        ..add(a)
        ..add(b)
        ..add(Segment(id: 's', point1: a, point2: b));
      container.read(toolProvider.notifier).activate(const DeleteTool());
      await tester.pump();
    }

    bool has(String id) =>
        container.read(constructionProvider).construction.contains(id);

    testWidgets('a self-contained object deletes instantly — no dialog, '
        'one undo restores', (tester) async {
      await pumpSegmentScene(tester);

      // Mid-segment, 100 px from either endpoint — only the segment
      // claims it, and nothing depends on a segment.
      await tester.tapAt(origin + const Offset(200, 200));
      await tester.pumpAndSettle();

      expect(find.text('Delete dependent objects too?'), findsNothing);
      expect(has('s'), isFalse);
      expect(has('a'), isTrue);
      expect(has('b'), isTrue);

      container.read(commandStackProvider.notifier).undo();
      expect(has('s'), isTrue);
      expect(
        container.read(commandStackProvider).canUndo,
        isFalse,
        reason: 'one tap = one undo step',
      );
    });

    testWidgets('a cascading tap asks first; Cancel leaves everything and '
        'an empty undo stack', (tester) async {
      await pumpSegmentScene(tester);

      await tester.tapAt(origin + const Offset(100, 200));
      await tester.pumpAndSettle();
      expect(find.text('Delete dependent objects too?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(has('a'), isTrue);
      expect(has('s'), isTrue);
      expect(container.read(commandStackProvider).canUndo, isFalse);
      expect(
        container.read(toolProvider).tool,
        isA<DeleteTool>(),
        reason: 'a cancelled dialog keeps delete mode active',
      );
    });

    testWidgets('confirming a cascading tap removes hit and dependents in '
        'one undo step', (tester) async {
      await pumpSegmentScene(tester);

      await tester.tapAt(origin + const Offset(100, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-delete')));
      await tester.pumpAndSettle();

      expect(has('a'), isFalse);
      expect(has('s'), isFalse);
      expect(has('b'), isTrue);

      container.read(commandStackProvider.notifier).undo();
      expect(has('a'), isTrue);
      expect(has('s'), isTrue);
      expect(
        container.read(commandStackProvider).canUndo,
        isFalse,
        reason: 'the cascade rode one command',
      );
    });

    testWidgets('an empty tap deletes nothing and never retargets the '
        'selection', (tester) async {
      await pumpSegmentScene(tester);
      container.read(selectionProvider.notifier).select('b');

      await tester.tapAt(origin + const Offset(500, 400));
      await tester.pumpAndSettle();

      expect(objectCount(), 3);
      expect(container.read(selectionProvider), {
        'b',
      }, reason: 'the active tool owns the tap; no selection clear');
      expect(container.read(commandStackProvider).canUndo, isFalse);
    });
  });

  // Intent 004, milestone 1: gestures in the space view.
  group('the space view', () {
    /// Two free points at world (100, −100) and (300, −200), placed in
    /// the planar view, with no tool left active.
    Future<Offset> pumpWithTwoPoints(WidgetTester tester) async {
      await pumpEditor(tester);
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Point'));
      await tester.pumpAndSettle();
      await tester.tapAt(origin + const Offset(100, 100));
      await tester.pump();
      await tester.tapAt(origin + const Offset(300, 200));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      return origin;
    }

    Future<void> pickPointTool(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.control_point));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Point'));
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, ViewportState viewport) async {
      container.read(spaceViewProvider.notifier).set(true);
      container.read(viewportProvider.notifier).set(viewport);
      await tester.pump();
    }

    CanvasViewport camera() => CanvasViewport(container.read(viewportProvider));

    List<FreePoint> points() => container
        .read(constructionProvider)
        .construction
        .objects
        .whereType<FreePoint>()
        .toList();

    const figureCentre = Vec3(200.0, -150.0, 0.0);

    testWidgets('off, a drag on empty canvas leaves the camera alone', (
      tester,
    ) async {
      final origin = await pumpWithTwoPoints(tester);
      final drag = await tester.startGesture(origin + const Offset(500, 400));
      await drag.moveBy(const Offset(40, -30));
      await drag.moveBy(const Offset(40, -30));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(container.read(viewportProvider), const ViewportState());
    });

    testWidgets('on, the same drag turns the camera about the figure and '
        'opens no band', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(tilt: 1.0));
      final before = camera().spaceToScreen(figureCentre);

      // Up-left across both points: as a band this would select them.
      final drag = await tester.startGesture(origin + const Offset(500, 400));
      await drag.moveBy(const Offset(-200, -150));
      await drag.moveBy(const Offset(-260, -230));
      await tester.pump();

      final turned = camera();
      expect(
        turned.state.rotation,
        closeTo(-460 * GeometryCanvas.orbitRadiansPerPixel, 1e-9),
        reason: 'the turn is measured from where the finger went down',
      );
      expect(turned.state.tilt, math.pi, reason: 'clamped at straight up');
      final after = turned.spaceToScreen(figureCentre);
      expect((after - before).distance, lessThan(1e-6));

      await drag.up();
      await tester.pump();
      expect(container.read(selectionProvider), isEmpty);
      expect(objectCount(), 2);
      expect(container.read(commandStackProvider).canUndo, isTrue);
    });

    testWidgets('a small orbit changes both angles by half a degree a '
        'pixel', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(tilt: 1.0));
      final drag = await tester.startGesture(origin + const Offset(500, 400));
      await drag.moveBy(const Offset(30, 20));
      await drag.moveBy(const Offset(30, 20));
      await tester.pump();
      expect(camera().state.rotation, closeTo(math.pi / 6, 1e-9));
      expect(camera().state.tilt, closeTo(1.0 - math.pi * 40 / 360, 1e-9));
      await drag.up();
      await tester.pump();
    });

    testWidgets('with a tool active a drag orbits, and a tap lands under '
        'the finger', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(rotation: 0.3, tilt: 0.9));
      await pickPointTool(tester);

      // Starting on a point: with a tool active no drag moves an object.
      final start = camera().worldToScreen(const Vec2(100, -100));
      final drag = await tester.startGesture(origin + start);
      await drag.moveBy(const Offset(30, 0));
      await drag.moveBy(const Offset(30, 0));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(camera().state.rotation, closeTo(0.3 + math.pi / 6, 1e-9));
      expect(points()[0].position, const Vec2(100, -100));
      expect(objectCount(), 2);

      const tap = Offset(420, 310);
      await tester.tapAt(origin + tap);
      await tester.pump();
      expect(objectCount(), 3);
      final placed = camera().worldToScreen(points().last.position!);
      expect((placed - tap).distance, lessThan(1e-6));
    });

    testWidgets('a dragged point stays under the finger: one command, one '
        'undo', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(rotation: -0.4, tilt: 1.0));
      final viewport = camera();
      final grab = viewport.worldToScreen(const Vec2(100, -100));
      const drop = Offset(450, 330);

      final drag = await tester.startGesture(origin + grab);
      await drag.moveTo(origin + const Offset(300, 250));
      await drag.moveTo(origin + drop);
      await tester.pump();
      await drag.up();
      await tester.pump();

      expect(container.read(viewportProvider), viewport.state);
      final moved = viewport.worldToScreen(points()[0].position!);
      expect((moved - drop).distance, lessThan(1e-6));

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(points()[0].position, const Vec2(100, -100));
    });

    testWidgets('a tap selects through the tilt', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(tilt: 1.2));
      final second = points()[1];
      await tester.tapAt(origin + camera().worldToScreen(second.position!));
      await tester.pump();
      expect(container.read(selectionProvider), {second.id});
    });

    testWidgets('near edge-on nothing on the plane is placed or moved; a '
        'point drawn there can still be selected', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(tilt: 1.55));
      expect(camera().basePlanePickable, isFalse);
      final onPoint = camera().worldToScreen(const Vec2(100, -100));

      // Selecting is by what is drawn under the pointer, not by a point
      // of the plane (milestone 2): this is the view in which a point is
      // picked up to be lifted.
      await tester.tapAt(origin + onPoint);
      await tester.pump();
      expect(container.read(selectionProvider), {points()[0].id});
      container.read(selectionProvider.notifier).clear();
      await tester.pump();

      await pickPointTool(tester);
      await tester.tapAt(origin + const Offset(400, 300));
      await tester.pump();
      expect(objectCount(), 2);
      container.read(toolProvider.notifier).deactivate();
      await tester.pump();

      // A drag that starts on the point turns the camera instead.
      final drag = await tester.startGesture(origin + onPoint);
      await drag.moveBy(const Offset(30, 0));
      await drag.moveBy(const Offset(30, 0));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(points()[0].position, const Vec2(100, -100));
      expect(camera().state.rotation, closeTo(math.pi / 6, 1e-9));
    });

    for (final tilt in [math.pi / 3, math.pi / 2]) {
      testWidgets('two fingers pan the picture at tilt '
          '${(tilt * 180 / math.pi).round()}°', (tester) async {
        final origin = await pumpWithTwoPoints(tester);
        await enter(tester, ViewportState(tilt: tilt));
        final centre = tester.getCenter(find.byType(GeometryCanvas));
        // What sits between the fingers: defined at any tilt, edge-on
        // included, where it is no longer a point of the base plane.
        final under = camera().spaceUnder(centre - origin);

        final g1 = await tester.createGesture();
        await g1.down(centre - const Offset(40, 0));
        final g2 = await tester.createGesture();
        await g2.down(centre + const Offset(40, 0));
        await tester.pump();
        for (var step = 0; step < 10; step++) {
          await g1.moveBy(const Offset(8, 6));
          await g2.moveBy(const Offset(8, 6));
          await tester.pump();
        }
        await g1.up();
        await g2.up();
        await tester.pump();

        final after = camera();
        expect(after.state.tilt, tilt);
        // The fingers move one after the other, so the recognizer's
        // baseline catches them a step apart and reads a slight pinch.
        expect(after.state.scale, closeTo(1, 0.15));
        // The baseline is taken where the recognizer's slop ran out, so
        // the picture trails the fingers by at most that much.
        final shift = after.spaceToScreen(under) - (centre - origin);
        expect((shift - const Offset(80, 60)).distance, lessThan(25));
      });
    }

    testWidgets('an orbit that ends almost level lands exactly level', (
      tester,
    ) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(tilt: 0.5));
      // 55 px down is 27.5°: from 28.6° of tilt to about 1.1°.
      final drag = await tester.startGesture(origin + const Offset(500, 300));
      await drag.moveBy(const Offset(0, 30));
      await drag.moveBy(const Offset(0, 25));
      await tester.pump();
      expect(camera().state.tilt, closeTo(0.5 - 55 * math.pi / 360, 1e-9));
      final before = camera().spaceToScreen(figureCentre);
      await drag.up();
      await tester.pump();

      expect(camera().state.tilt, 0);
      expect(camera().state.panZ, 0);
      expect(camera().isTilted, isFalse);
      expect(
        (camera().spaceToScreen(figureCentre) - before).distance,
        lessThan(1e-6),
      );
    });

    testWidgets('three taps with the Plane tool build a plane through the '
        'tapped points: one command, one undo', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      await enter(tester, const ViewportState(tilt: 1.0));
      container
          .read(toolProvider.notifier)
          .activate(PlaneTool(newId: newObjectId));
      await tester.pump();
      final existing = points();

      await tester.tapAt(
        origin + camera().worldToScreen(existing[0].position!),
      );
      await tester.pump();
      await tester.tapAt(
        origin + camera().worldToScreen(existing[1].position!),
      );
      await tester.pump();
      await tester.tapAt(origin + const Offset(520, 420));
      await tester.pump();

      final construction = container.read(constructionProvider).construction;
      final plane = construction.objects.whereType<ThreePointPlane>().single;
      expect(plane.point1, existing[0]);
      expect(plane.point2, existing[1]);
      expect(points(), hasLength(3));
      expect(plane.isDefined, isTrue);
      // The third point landed under the finger, on the base plane.
      final third = camera().worldToScreen(points()[2].position!);
      expect((third - const Offset(520, 420)).distance, lessThan(1e-6));

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(construction.objects.whereType<ThreePointPlane>(), isEmpty);
      expect(points(), hasLength(2));
    });

    testWidgets('a tap inside a plane selects it; a tap on a point in it '
        'selects the point', (tester) async {
      final origin = await pumpWithTwoPoints(tester);
      final construction = container.read(constructionProvider).construction;
      final third = FreePoint(id: 'third', position: const Vec2(300, -400));
      final plane = ThreePointPlane(
        id: 'plane',
        point1: points()[0],
        point2: points()[1],
        point3: third,
      );
      container
          .read(commandStackProvider.notifier)
          .execute(
            MacroCommand([AddObjectCommand(third), AddObjectCommand(plane)]),
          );
      await enter(tester, const ViewportState(tilt: 1.0));

      await tester.tapAt(
        origin + camera().worldToScreen(const Vec2(240, -240)),
      );
      await tester.pump();
      expect(container.read(selectionProvider), {'plane'});

      await tester.tapAt(
        origin + camera().worldToScreen(points()[1].position!),
      );
      await tester.pump();
      expect(container.read(selectionProvider), {points()[1].id});
      expect(construction.byId('plane'), isNotNull);
    });

    group('the active plane', () {
      late FreePoint a;
      late FreePoint b;
      late FreePoint c;
      late FreePoint apex;
      late ThreePointPlane face;

      /// A face through A, B and a lifted apex, and a base point C that
      /// is not in it; the space view on, tilted, no tool.
      Future<Offset> pumpWithFace(WidgetTester tester) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        a = FreePoint(id: 'a', position: const Vec2(100, -500));
        b = FreePoint(id: 'b', position: const Vec2(300, -500));
        c = FreePoint(id: 'c', position: const Vec2(520, -420));
        apex = FreePoint(id: 'o', position: const Vec2(200, -400), height: 100);
        face = ThreePointPlane(id: 'face', point1: a, point2: b, point3: apex);
        container
            .read(commandStackProvider.notifier)
            .execute(
              MacroCommand([
                for (final object in [a, b, c, apex, face])
                  AddObjectCommand(object),
              ]),
            );
        await enter(tester, const ViewportState(tilt: 1.0));
        return origin;
      }

      Construction construction() =>
          container.read(constructionProvider).construction;

      Offset onScreen(GeoPoint point) =>
          camera().spaceToScreen(point.spacePosition!);

      /// A place inside the face's patch with nothing else in reach.
      Offset inFace() => (onScreen(a) + onScreen(b) + onScreen(apex)) / 3;

      Future<void> activate(WidgetTester tester, Offset origin) async {
        await tester.tapAt(origin + inFace());
        await tester.pump();
      }

      testWidgets('a tap on a plane selects it and makes it active; the chip '
          'names it and goes back to the base plane', (tester) async {
        final origin = await pumpWithFace(tester);
        expect(find.byType(ActivePlaneChip), findsOneWidget);
        expect(find.textContaining('In a plane'), findsNothing);

        await activate(tester, origin);
        expect(container.read(selectionProvider), {'face'});
        expect(container.read(activePlaneProvider), 'face');
        expect(find.text('In a plane'), findsOneWidget);
        // A phone-sized target.
        expect(
          tester.getSize(find.byTooltip('Back to the base plane')).height,
          greaterThanOrEqualTo(48),
        );

        await tester.tap(find.byTooltip('Back to the base plane'));
        await tester.pump();
        expect(container.read(activePlaneProvider), isNull);
        expect(find.text('In a plane'), findsNothing);
      });

      testWidgets('a named plane is named on the chip', (tester) async {
        final origin = await pumpWithFace(tester);
        face.attributes = face.attributes.copyWith(name: 'α');
        await activate(tester, origin);
        expect(find.text('In plane α'), findsOneWidget);
      });

      testWidgets('with a tool, a tap on a plane does not change the active '
          'plane', (tester) async {
        final origin = await pumpWithFace(tester);
        await pickPointTool(tester);
        await tester.tapAt(origin + inFace());
        await tester.pump();
        expect(container.read(activePlaneProvider), isNull);
        // It placed a point, on the base plane, under the finger.
        final placed = construction().objects.whereType<FreePoint>().last;
        expect(placed.plane, isNull);
        expect((onScreen(placed) - inFace()).distance, lessThan(1e-6));
      });

      testWidgets('a tool\'s tap lands in the active plane: the new point '
          'belongs to it, sits under the finger, and moves with it', (
        tester,
      ) async {
        final origin = await pumpWithFace(tester);
        await activate(tester, origin);
        await pickPointTool(tester);
        final where = inFace() + const Offset(20, 10);
        await tester.tapAt(origin + where);
        await tester.pump();

        final placed = construction().objects.whereType<FreePoint>().last;
        expect(placed.plane, same(face));
        expect((onScreen(placed) - where).distance, lessThan(1e-6));
        expect(face.spacePlane!.contains(placed.spacePoint!, 1e-9), isTrue);

        // Raise the apex: the plane turns about AB and the point with it.
        construction().setFreePointHeight('o', 160);
        await tester.pump();
        expect(face.spacePlane!.contains(placed.spacePoint!, 1e-9), isTrue);

        container.read(commandStackProvider.notifier).undo();
        await tester.pump();
        expect(construction().contains(placed.id), isFalse);
      });

      testWidgets('a planar tool in the plane takes its defining points '
          'through adapters, in one command', (tester) async {
        final origin = await pumpWithFace(tester);
        await activate(tester, origin);
        container
            .read(toolProvider.notifier)
            .activate(TwoPointTool(newId: newObjectId, build: buildCircle));
        await tester.pump();
        final before = construction().objects.length;

        await tester.tapAt(origin + onScreen(apex));
        await tester.pump();
        await tester.tapAt(origin + onScreen(a));
        await tester.pump();

        final added = construction().objects.skip(before).toList();
        expect(added, hasLength(3));
        expect(added.take(2).map((o) => o.runtimeType), [
          ChartPoint,
          ChartPoint,
        ]);
        expect(added.last, isA<GeoCircle>());
        final circle = added.last as GeoCircle;
        expect(circle.sheet, Sheet.of(face));
        expect(circle.isDefined, isTrue);
        expect(
          circle.circle!.radius,
          closeTo(apex.spacePosition!.distanceTo(a.spacePosition!), 1e-9),
        );
        // Nothing of the scaffolding is named, selectable or listed.
        expect(added.take(2).every((o) => o.attributes.name.isEmpty), isTrue);
        container.read(selectionProvider.notifier).selectAll();
        expect(
          container.read(selectionProvider).intersection({
            added[0].id,
            added[1].id,
          }),
          isEmpty,
        );

        container.read(commandStackProvider.notifier).undo();
        await tester.pump();
        expect(construction().objects, hasLength(before));
      });

      testWidgets('a tap on an object that is not in the active plane is '
          'refused, and says so', (tester) async {
        final origin = await pumpWithFace(tester);
        await activate(tester, origin);
        container
            .read(toolProvider.notifier)
            .activate(TwoPointTool(newId: newObjectId, build: buildCircle));
        await tester.pump();
        final before = construction().objects.length;

        await tester.tapAt(origin + onScreen(c));
        await tester.pump();
        expect(construction().objects, hasLength(before));
        expect(
          find.text('That is not in the active plane by construction'),
          findsOneWidget,
        );
        final tool = container.read(toolProvider).tool!;
        expect(tool.hasPartialInput, isFalse);

        // The next tap that goes through clears it.
        await tester.tapAt(origin + onScreen(apex));
        await tester.pump();
        expect(find.textContaining('not in the active plane'), findsNothing);
        expect(tool.hasPartialInput, isTrue);
      });

      testWidgets('a segment still joins any two points, whatever plane is '
          'active', (tester) async {
        final origin = await pumpWithFace(tester);
        await activate(tester, origin);
        container
            .read(toolProvider.notifier)
            .activate(
              TwoPointTool(
                newId: newObjectId,
                build: buildSegment,
                scope: ToolScope.space,
              ),
            );
        await tester.pump();
        await tester.tapAt(origin + onScreen(c));
        await tester.pump();
        await tester.tapAt(origin + onScreen(apex));
        await tester.pump();
        final segment = construction().objects.last as Segment;
        expect(segment.point1, same(c));
        expect(segment.point2, same(apex));
        expect(segment.isDefined, isTrue);
      });

      testWidgets('a point in a plane drags in that plane, under the finger: '
          'one command, one undo', (tester) async {
        final origin = await pumpWithFace(tester);
        final inPlane = FreePoint(
          id: 'f',
          position: const Vec2(60, 40),
          plane: face,
        );
        container
            .read(commandStackProvider.notifier)
            .execute(AddObjectCommand(inPlane));
        await tester.pump();
        final start = onScreen(inPlane);
        final drop = start + const Offset(45, -30);

        final drag = await tester.startGesture(origin + start);
        await drag.moveTo(origin + start + const Offset(25, -10));
        await drag.moveTo(origin + drop);
        await tester.pump();
        await drag.up();
        await tester.pump();

        expect((onScreen(inPlane) - drop).distance, lessThan(1e-6));
        expect(face.spacePlane!.contains(inPlane.spacePoint!, 1e-9), isTrue);
        expect(inPlane.height, 0);
        container.read(commandStackProvider.notifier).undo();
        await tester.pump();
        expect(inPlane.position, const Vec2(60, 40));
      });

      testWidgets('the active plane goes back to the base plane when the '
          'view is turned off, the plane is undone, or the document is '
          'replaced', (tester) async {
        final origin = await pumpWithFace(tester);
        await activate(tester, origin);
        expect(find.text('In a plane'), findsOneWidget);

        // Undo the construction of the face: the id names nothing.
        container.read(commandStackProvider.notifier).undo();
        await tester.pump();
        expect(find.text('In a plane'), findsNothing);
        container.read(commandStackProvider.notifier).redo();
        await tester.pump();
        expect(find.text('In a plane'), findsOneWidget);

        container.read(constructionProvider.notifier).replace(Construction());
        await tester.pump();
        expect(container.read(activePlaneProvider), isNull);
      });

      testWidgets('turning the space view off returns to the base plane', (
        tester,
      ) async {
        final origin = await pumpWithFace(tester);
        await activate(tester, origin);
        await tester.tap(find.text('2D'));
        await tester.pump();
        expect(container.read(spaceViewProvider), isFalse);
        expect(container.read(activePlaneProvider), isNull);
      });
    });

    group('a point on an edge of space', () {
      late FreePoint a;
      late FreePoint apex;
      late Segment edge;

      /// A base point, a lifted apex and the edge between them; the
      /// space view on, tilted, no tool.
      Future<Offset> pumpWithEdge(WidgetTester tester) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        a = FreePoint(id: 'a', position: const Vec2(150, -450));
        apex = FreePoint(id: 'o', position: const Vec2(450, -350), height: 150);
        edge = Segment(id: 'e', point1: a, point2: apex);
        container
            .read(commandStackProvider.notifier)
            .execute(
              MacroCommand([
                for (final object in [a, apex, edge]) AddObjectCommand(object),
              ]),
            );
        await enter(tester, const ViewportState(tilt: 1.0));
        return origin;
      }

      List<PointOnObject> glued() => container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<PointOnObject>()
          .toList();

      Offset onEdge(double fraction) => camera().spaceToScreen(
        a.spacePosition! + (apex.spacePosition! - a.spacePosition!) * fraction,
      );

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Point tool glues it where the edge was tapped, and a '
            'drag slides it along the edge: one command each ($kind)', (
          tester,
        ) async {
          final origin = await pumpWithEdge(tester);
          await pickPointTool(tester);
          final tap = await tester.startGesture(
            origin + onEdge(0.4),
            kind: kind,
          );
          await tap.up();
          await tester.pump();
          final point = glued().single;
          expect(point.curve, same(edge));
          expect(point.position, isNull);
          expect(
            (camera().spaceToScreen(point.spacePosition!) - onEdge(0.4))
                .distance,
            lessThan(1e-6),
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();

          final before = point.parameter;
          final axis = spaceLineScreenAxis(camera(), edge)!.perUnit;
          final along = axis / axis.distance;
          final across = Offset(-along.dy, along.dx);
          final drag = await tester.startGesture(
            origin + onEdge(0.4),
            kind: kind,
          );
          await drag.moveBy(along * 30);
          // Travel across the edge is ignored.
          await drag.moveBy(along * 30 + across * 25);
          await tester.pump();
          expect(glued().single.parameter, isNot(before));
          await drag.up();
          await tester.pump();

          expect(
            glued().single.parameter,
            closeTo(before + 60 / axis.distance, 1e-9),
          );
          expect(
            (camera().spaceToScreen(glued().single.spacePosition!) -
                    (onEdge(0.4) + along * 60))
                .distance,
            lessThan(1e-6),
          );
          // The camera did not turn, and the ends did not move.
          expect(
            container.read(viewportProvider),
            const ViewportState(tilt: 1.0),
          );
          expect(a.chartPosition, const Vec2(150, -450));
          expect(apex.height, 150);

          final stack = container.read(commandStackProvider.notifier);
          stack.undo();
          await tester.pump();
          expect(glued().single.parameter, before);
          stack.undo();
          await tester.pump();
          expect(glued(), isEmpty);
        });
      }

      testWidgets('dragged past the end of the edge, it stops at the end', (
        tester,
      ) async {
        final origin = await pumpWithEdge(tester);
        await pickPointTool(tester);
        await tester.tapAt(origin + onEdge(0.5));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        final drag = await tester.startGesture(origin + onEdge(0.5));
        await drag.moveBy((onEdge(1) - onEdge(0.5)) * 3);
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(
          glued().single.spacePosition!.distanceTo(apex.spacePosition!),
          lessThan(1e-9),
        );
      });
    });

    group('a face of a solid', () {
      late Prism cube;

      Construction construction() =>
          container.read(constructionProvider).construction;

      /// A cube on the base plane, built by its tool in the plan view,
      /// then seen from the oblique side with no tool.
      Future<Offset> pumpWithCube(WidgetTester tester) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container
            .read(toolProvider.notifier)
            .activate(CubeTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + const Offset(300, 420));
        await tester.pump();
        await tester.tapAt(origin + const Offset(460, 420));
        await tester.pump();
        container.read(toolProvider.notifier).deactivate();
        await enter(tester, const ViewportState(tilt: 1.0));
        cube = construction().objects.whereType<Prism>().single;
        return origin;
      }

      /// The middle of face [face] on screen: inside it, clear of edges.
      Offset inFace(int face) {
        final corners = cube.faceVertices(face)!;
        return camera().spaceToScreen(
          corners.reduce((sum, corner) => sum + corner) /
              corners.length.toDouble(),
        );
      }

      GeoPlane? active() => activePlaneOf(
        container.read(activePlaneProvider),
        construction().objects,
        pending: container.read(activePlaneProvider.notifier).pending,
      );

      testWidgets('a tap on a face selects the solid and makes the face the '
          'active plane; the chip names it and goes back', (tester) async {
        final origin = await pumpWithCube(tester);
        expect(active(), isNull);
        // The lid is the nearest face under its own middle.
        await tester.tapAt(origin + inFace(1));
        await tester.pump();
        expect(container.read(selectionProvider), {cube.id});
        final plane = active()! as FacePlane;
        expect(plane.solid, same(cube));
        expect(plane.face, 1);
        // Nothing was added to the document by looking at a face.
        expect(construction().objects.whereType<FacePlane>(), isEmpty);
        expect(find.textContaining('In a face'), findsOneWidget);

        // The same face again is the same plane.
        await tester.tapAt(origin + inFace(1));
        await tester.pump();
        expect(active(), same(plane));

        await tester.tap(find.textContaining('In a face'));
        await tester.pump();
        expect(active(), isNull);
      });

      testWidgets('a circle through three corners of the active face is one '
          'command, in the face; undo removes the plane with it', (
        tester,
      ) async {
        final origin = await pumpWithCube(tester);
        await tester.tapAt(origin + inFace(1));
        await tester.pump();
        final plane = active()!;
        final before = construction().objects.length;
        container
            .read(toolProvider.notifier)
            .activate(
              ThreePointTool(
                newId: newObjectId,
                build: (id, p1, p2, p3) => ThreePointCircle(
                  id: id,
                  point1: p1,
                  point2: p2,
                  point3: p3,
                ),
              ),
            );
        await tester.pump();
        final lid = cube.faceVertices(1)!;
        for (final corner in lid.take(3)) {
          await tester.tapAt(origin + camera().spaceToScreen(corner));
          await tester.pump();
        }
        final circle = construction().objects
            .whereType<ThreePointCircle>()
            .single;
        expect(circle.sheet, Sheet.of(plane));
        expect(circle.isDefined, isTrue);
        expect(construction().objects.whereType<FacePlane>().single, plane);
        // The plane, three adapters, the circle.
        expect(construction().objects, hasLength(before + 5));
        // Still the active plane, now as an object of the document.
        expect(active(), same(plane));

        container.read(commandStackProvider.notifier).undo();
        await tester.pump();
        expect(construction().objects, hasLength(before));
        expect(active(), same(plane));
      });

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Point tool places a point inside the active face, '
            'in the face\'s plane, and is not refused ($kind)', (tester) async {
          final origin = await pumpWithCube(tester);
          await tester.tapAt(origin + inFace(1), kind: kind);
          await tester.pump();
          final plane = active()!;
          final before = construction().objects.length;
          container
              .read(toolProvider.notifier)
              .activate(PointTool(newId: newObjectId));
          await tester.pump();
          // Inside the lid, off its middle, clear of every edge.
          final lid = cube.faceVertices(1)!;
          final at = camera().spaceToScreen(
            lid[0] * 0.4 + lid[1] * 0.25 + lid[2] * 0.2 + lid[3] * 0.15,
          );
          await tester.tapAt(origin + at, kind: kind);
          await tester.pump();
          expect(container.read(toolProvider.notifier).lastRefusal, isNull);
          // The face's plane and the point.
          expect(construction().objects, hasLength(before + 2));
          final placed = construction().objects.whereType<FreePoint>().last;
          expect(placed.plane, same(plane));
          // In the lid: at the lid's height.
          expect(placed.spacePosition!.z, closeTo(lid[0].z, 1e-9));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('with the base plane active, the Point tool\'s tap through '
          'a solid lands on the base plane', (tester) async {
        final origin = await pumpWithCube(tester);
        final before = construction().objects.length;
        container
            .read(toolProvider.notifier)
            .activate(PointTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + inFace(1));
        await tester.pump();
        expect(container.read(toolProvider.notifier).lastRefusal, isNull);
        expect(construction().objects, hasLength(before + 1));
        final placed = construction().objects.whereType<FreePoint>().last;
        expect(placed.plane, isNull);
        expect(placed.isLifted, isFalse);
      });

      testWidgets('a corner of another face is refused in the active face', (
        tester,
      ) async {
        final origin = await pumpWithCube(tester);
        await tester.tapAt(origin + inFace(1));
        await tester.pump();
        container
            .read(toolProvider.notifier)
            .activate(
              ThreePointTool(
                newId: newObjectId,
                build: (id, p1, p2, p3) => ThreePointCircle(
                  id: id,
                  point1: p1,
                  point2: p2,
                  point3: p3,
                ),
              ),
            );
        await tester.pump();
        // A base corner the lid does not hide: the one nearest the viewer.
        final base = cube.faceVertices(0)!;
        final nearest = base.reduce(
          (a, b) => camera().depthOf(a) >= camera().depthOf(b) ? a : b,
        );
        await tester.tapAt(origin + camera().spaceToScreen(nearest));
        await tester.pump();
        expect(
          container.read(toolProvider.notifier).lastRefusal,
          ScopeRefusal.notInPlane,
        );
      });

      testWidgets('deleting the solid, a new document and leaving the space '
          'view all return to the base plane', (tester) async {
        final origin = await pumpWithCube(tester);
        await tester.tapAt(origin + inFace(1));
        await tester.pump();
        expect(active(), isNotNull);

        final stack = container.read(commandStackProvider.notifier);
        stack.execute(DeleteObjectsCommand([cube.id]));
        await tester.pump();
        expect(active(), isNull);
        expect(find.textContaining('In a face'), findsNothing);
        stack.undo();
        await tester.pump();
        expect(active(), isNotNull);

        container.read(constructionProvider.notifier).replace(Construction());
        await tester.pump();
        expect(active(), isNull);
        expect(container.read(activePlaneProvider.notifier).pending, isNull);
      });
    });

    group('an angle of space', () {
      late Prism cube;

      Construction construction() =>
          container.read(constructionProvider).construction;

      /// A cube built in the plan view, seen from the oblique side, with
      /// the Angle tool in hand.
      Future<Offset> pumpWithCubeAndAngleTool(WidgetTester tester) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container
            .read(toolProvider.notifier)
            .activate(CubeTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + const Offset(300, 420));
        await tester.pump();
        await tester.tapAt(origin + const Offset(460, 420));
        await tester.pump();
        // Tilt alone: a turned camera turns the figure about the world
        // origin, and off this canvas.
        await enter(tester, const ViewportState(tilt: 1.0));
        container
            .read(toolProvider.notifier)
            .activate(AngleTool(newId: newObjectId));
        await tester.pump();
        cube = construction().objects.whereType<Prism>().single;
        return origin;
      }

      Offset centreOf(List<Vec3> corners) => camera().spaceToScreen(
        corners.reduce((sum, corner) => sum + corner) /
            corners.length.toDouble(),
      );

      /// A face whose own middle is the nearest thing of the cube under
      /// it, other than [not]: one the viewer can tap.
      int tappableFace(WidgetTester tester, {int? not}) {
        final ink = screenInkOf(
          construction().objects,
          camera(),
          tester.getSize(find.byType(GeometryCanvas)),
          cube,
        );
        for (var f = 0; f < cube.faces.length; f++) {
          if (f != not && ink.faceAt(centreOf(cube.faceVertices(f)!)) == f) {
            return f;
          }
        }
        fail('no face to tap');
      }

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('two taps on two faces give their dihedral angle, with '
            'the faces\' planes, in one undo step ($kind)', (tester) async {
          final origin = await pumpWithCubeAndAngleTool(tester);
          final before = construction().objects.length;
          final first = tappableFace(tester);
          final second = tappableFace(tester, not: first);
          await tester.tapAt(
            origin + centreOf(cube.faceVertices(first)!),
            kind: kind,
          );
          await tester.pump();
          expect(construction().objects, hasLength(before));
          await tester.tapAt(
            origin + centreOf(cube.faceVertices(second)!),
            kind: kind,
          );
          await tester.pump();
          final angle = construction().objects
              .whereType<DihedralAngle>()
              .single;
          expect(angle.measure, closeTo(math.pi / 2, 1e-9));
          expect((angle.plane1 as FacePlane).face, first);
          expect((angle.plane2 as FacePlane).face, second);
          // A new angle shows its value, like any the tool makes.
          expect(angle.attributes.showValue, isTrue);
          expect(construction().objects, hasLength(before + 3));
          // Nothing became the active plane: the taps were the tool's.
          expect(container.read(activePlaneProvider), isNull);

          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects, hasLength(before));
        });

        testWidgets('three taps on corners that share no plane give the '
            'angle between the rays ($kind)', (tester) async {
          final origin = await pumpWithCubeAndAngleTool(tester);
          final v = cube.spaceVertices!;
          // The corner over the first, the first, and the one across the
          // base from it: an upright edge against a base diagonal.
          for (final corner in [v[4], v[0], v[2]]) {
            await tester.tapAt(
              origin + camera().spaceToScreen(corner),
              kind: kind,
            );
            await tester.pump();
          }
          final angle = construction().objects.whereType<VertexAngle>().single;
          expect(angle.angle, isNull);
          expect(angle.measure, closeTo(math.pi / 2, 1e-9));
          expect(tester.takeException(), isNull);
        });

        testWidgets('an edge and a face give the angle of a line with a '
            'plane ($kind)', (tester) async {
          final origin = await pumpWithCubeAndAngleTool(tester);
          final v = cube.spaceVertices!;
          final lid = tappableFace(tester);
          // An edge that leaves the face: one end in it, one not. The
          // one whose middle is nearest the viewer is not behind a face.
          final leaving = [
            for (final (i, j) in cube.edges)
              if (cube.faces[lid].contains(i) != cube.faces[lid].contains(j))
                (v[i] + v[j]) * 0.5,
          ]..sort((a, b) => camera().depthOf(b).compareTo(camera().depthOf(a)));
          await tester.tapAt(
            origin + camera().spaceToScreen(leaving.first),
            kind: kind,
          );
          await tester.pump();
          await tester.tapAt(
            origin + centreOf(cube.faceVertices(lid)!),
            kind: kind,
          );
          await tester.pump();
          final angle = construction().objects
              .whereType<LinePlaneAngle>()
              .single;
          expect(angle.measure, closeTo(math.pi / 2, 1e-9));
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('a distance of space', () {
      late Prism cube;

      Construction construction() =>
          container.read(constructionProvider).construction;

      Future<Offset> pumpWithCube(WidgetTester tester, Tool tool) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container
            .read(toolProvider.notifier)
            .activate(CubeTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + const Offset(300, 420));
        await tester.pump();
        await tester.tapAt(origin + const Offset(460, 420));
        await tester.pump();
        await enter(tester, const ViewportState(tilt: 1.0));
        container.read(toolProvider.notifier).activate(tool);
        await tester.pump();
        cube = construction().objects.whereType<Prism>().single;
        return origin;
      }

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('a corner and then a face give the distance to the '
            'face\'s plane, in one undo step ($kind)', (tester) async {
          final origin = await pumpWithCube(
            tester,
            DistanceTool(newId: newObjectId),
          );
          final before = construction().objects.length;
          final v = cube.spaceVertices!;
          final side = v[0].distanceTo(v[1]);
          // The base corner nearest the viewer, and the lid over it.
          final corner = cube
              .faceVertices(0)!
              .reduce(
                (a, b) => camera().depthOf(a) >= camera().depthOf(b) ? a : b,
              );
          await tester.tapAt(
            origin + camera().spaceToScreen(corner),
            kind: kind,
          );
          await tester.pump();
          final lid = cube.faceVertices(1)!;
          await tester.tapAt(
            origin +
                camera().spaceToScreen(
                  lid.reduce((sum, p) => sum + p) / lid.length.toDouble(),
                ),
            kind: kind,
          );
          await tester.pump();
          final distance = construction().objects
              .whereType<PointPlaneDistanceMeasurement>()
              .single;
          expect(distance.value, closeTo(side, 1e-9));
          expect((distance.plane as FacePlane).face, 1);
          // The plane and the measurement, and no stray point.
          expect(construction().objects, hasLength(before + 2));
          expect(tester.takeException(), isNull);

          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects, hasLength(before));
        });

        testWidgets('two corners that share no face give the distance '
            'through the cube ($kind)', (tester) async {
          final origin = await pumpWithCube(
            tester,
            DistanceTool(newId: newObjectId),
          );
          final v = cube.spaceVertices!;
          // A base corner and the corner of the lid across from it.
          for (final corner in [v[0], v[6]]) {
            await tester.tapAt(
              origin + camera().spaceToScreen(corner),
              kind: kind,
            );
            await tester.pump();
          }
          final distance = construction().objects
              .whereType<DistanceMeasurement>()
              .single;
          expect(distance.anchor, isNull);
          expect(
            distance.value,
            closeTo(v[0].distanceTo(v[1]) * math.sqrt(3), 1e-9),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('two taps on two skew edges give the distance between '
            'them ($kind)', (tester) async {
          final origin = await pumpWithCube(
            tester,
            LineDistanceTool(newId: newObjectId),
          );
          // Turned as well as tilted, and fitted so the turn keeps the
          // cube on the canvas: seen with tilt alone, every edge that
          // runs away from the viewer lies along an upright one.
          await enter(
            tester,
            fittedViewport(
              construction().objects,
              tester.getSize(find.byType(GeometryCanvas)),
              rotation: 0.4,
              tilt: 1.0,
            )!,
          );
          final v = cube.spaceVertices!;
          // The front edge of the lid and the right edge of the base.
          for (final (i, j) in [(4, 5), (1, 2)]) {
            await tester.tapAt(
              origin + camera().spaceToScreen((v[i] + v[j]) * 0.5),
              kind: kind,
            );
            await tester.pump();
          }
          final distance = construction().objects
              .whereType<LineDistanceMeasurement>()
              .single;
          expect(distance.value, closeTo(v[0].distanceTo(v[1]), 1e-9));
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('an area and a volume of space', () {
      late Prism cube;

      Construction construction() =>
          container.read(constructionProvider).construction;

      Future<Offset> pumpWithCube(WidgetTester tester, Tool tool) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container
            .read(toolProvider.notifier)
            .activate(CubeTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + const Offset(300, 420));
        await tester.pump();
        await tester.tapAt(origin + const Offset(460, 420));
        await tester.pump();
        await enter(tester, const ViewportState(tilt: 1.0));
        container.read(toolProvider.notifier).activate(tool);
        await tester.pump();
        cube = construction().objects.whereType<Prism>().single;
        return origin;
      }

      Offset inLid() {
        final lid = cube.faceVertices(1)!;
        return camera().spaceToScreen(
          lid.reduce((sum, p) => sum + p) / lid.length.toDouble(),
        );
      }

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('a tap in a face with the Area tool gives that face\'s '
            'area, once ($kind)', (tester) async {
          final origin = await pumpWithCube(
            tester,
            AreaTool(newId: newObjectId),
          );
          final before = construction().objects.length;
          final v = cube.spaceVertices!;
          final side = v[0].distanceTo(v[1]);
          await tester.tapAt(origin + inLid(), kind: kind);
          await tester.pump();
          final area = construction().objects
              .whereType<FaceAreaMeasurement>()
              .single;
          expect(area.face, 1);
          expect(area.value, closeTo(side * side, 1e-6));
          expect(construction().objects, hasLength(before + 1));
          // The same face again adds nothing.
          await tester.tapAt(origin + inLid(), kind: kind);
          await tester.pump();
          expect(construction().objects, hasLength(before + 1));
          expect(tester.takeException(), isNull);
        });

        testWidgets('a tap on a solid with the Volume tool gives its '
            'volume, in one undo step ($kind)', (tester) async {
          final origin = await pumpWithCube(
            tester,
            VolumeTool(newId: newObjectId),
          );
          final before = construction().objects.length;
          final v = cube.spaceVertices!;
          final side = v[0].distanceTo(v[1]);
          await tester.tapAt(origin + inLid(), kind: kind);
          await tester.pump();
          final volume = construction().objects
              .whereType<VolumeMeasurement>()
              .single;
          expect(volume.value, closeTo(side * side * side, 1e-4));
          expect(construction().objects, hasLength(before + 1));
          expect(tester.takeException(), isNull);

          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects, hasLength(before));
        });
      }

      testWidgets('with no tool, a tap on a value of space selects its '
          'measurement', (tester) async {
        final origin = await pumpWithCube(
          tester,
          VolumeTool(newId: newObjectId),
        );
        await tester.tapAt(origin + inLid());
        await tester.pump();
        container.read(toolProvider.notifier).deactivate();
        await tester.pump();
        final volume = construction().objects
            .whereType<VolumeMeasurement>()
            .single;
        final rect = labelScreenRect(volume, camera())!;
        await tester.tapAt(origin + rect.center);
        await tester.pump();
        expect(container.read(selectionProvider), {volume.id});
        expect(tester.takeException(), isNull);
      });
    });

    group('a cone and a cylinder', () {
      Construction construction() =>
          container.read(constructionProvider).construction;

      /// Three taps in the plan view with [tool]: a centre, a rim point
      /// 60 away, and bare canvas. Then seen tilted.
      Future<Offset> pumpWithSolid(
        WidgetTester tester,
        Tool tool, {
        PointerDeviceKind kind = PointerDeviceKind.mouse,
      }) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container.read(toolProvider.notifier).activate(tool);
        await tester.pump();
        await tester.tapAt(origin + const Offset(380, 420), kind: kind);
        await tester.pump();
        await tester.tapAt(origin + const Offset(440, 420), kind: kind);
        await tester.pump();
        await tester.tapAt(origin + const Offset(200, 200), kind: kind);
        await tester.pump();
        await enter(tester, const ViewportState(tilt: 1.0));
        return origin;
      }

      DiscSolidShape shapeOf(GeoObject solid) =>
          (solid as GeoRoundSolid).shape! as DiscSolidShape;

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('three taps with the Cone tool make a right cone in '
            'one undo step, and its apex is selected for its handle '
            '($kind)', (tester) async {
          await pumpWithSolid(tester, ConeTool(newId: newObjectId), kind: kind);
          final cone = construction().objects.whereType<Cone>().single;
          // Centre, rim, circle, apex, cone.
          expect(construction().objects, hasLength(5));
          final shape = cone.shape!;
          expect(shape.radius, closeTo(60, 1e-9));
          expect(shape.rise.x.abs() + shape.rise.y.abs(), lessThan(1e-9));
          expect(shape.rise.z, closeTo(60, 1e-9));
          expect(container.read(selectionProvider), {cone.apex.id});
          expect(container.read(toolProvider).tool, isNull);
          expect(container.read(spaceViewProvider), isTrue);
          expect(tester.takeException(), isNull);
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects, isEmpty);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the Cylinder tool on a circle that is there: a tap '
            'on the circle, a tap on nothing ($kind)', (tester) async {
          await pumpEditor(tester);
          final origin = tester.getTopLeft(find.byType(GeometryCanvas));
          final o = FreePoint(id: 'o', position: const Vec2(400, -300));
          final r = FreePoint(id: 'r', position: const Vec2(470, -300));
          container
              .read(commandStackProvider.notifier)
              .execute(
                MacroCommand([
                  AddObjectCommand(o),
                  AddObjectCommand(r),
                  AddObjectCommand(
                    CircleCenterPoint(id: 'ring', center: o, onCircle: r),
                  ),
                ]),
              );
          container
              .read(toolProvider.notifier)
              .activate(CylinderTool(newId: newObjectId));
          await tester.pump();
          // On the circle, a quarter of the way round from its rim
          // point.
          await tester.tapAt(
            origin + camera().spaceToScreen(const Vec3(400, -230, 0)),
            kind: kind,
          );
          await tester.pump();
          await tester.tapAt(origin + const Offset(60, 60), kind: kind);
          await tester.pump();
          final cylinder = construction().objects.whereType<Cylinder>().single;
          expect(cylinder.base.id, 'ring');
          expect(shapeOf(cylinder).far, const Vec3(400, -300, 70));
          expect(
            construction().objects.whereType<SolidEndCircle>(),
            hasLength(1),
          );
          expect(container.read(selectionProvider), {cylinder.top.id});
          expect(tester.takeException(), isNull);
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects, hasLength(3));
        });

        testWidgets('with no tool, a tap on a cylinder\'s far end makes '
            'that end the active plane, and a tap on its side does not '
            '($kind)', (tester) async {
          final origin = await pumpWithSolid(
            tester,
            CylinderTool(newId: newObjectId),
            kind: kind,
          );
          final cylinder = construction().objects.whereType<Cylinder>().single;
          final end = construction().objects.whereType<FacePlane>().single;
          // Tall enough that its side is wider than a fingertip between
          // the two ends' circles, which are objects and take a tap
          // near them.
          construction().setPointHeight(cylinder.top.id, 160);
          await tester.pump();
          final shape = shapeOf(cylinder);
          await tester.tapAt(
            origin + camera().spaceToScreen(shape.centre + shape.rise * 0.5),
            kind: kind,
          );
          await tester.pump();
          expect(container.read(selectionProvider), {cylinder.id});
          expect(container.read(activePlaneProvider), isNull);
          // On the far end, off its centre point.
          await tester.tapAt(
            origin +
                camera().spaceToScreen(
                  shape.far + shape.u * (0.6 * shape.radius),
                ),
            kind: kind,
          );
          await tester.pump();
          expect(container.read(selectionProvider), {cylinder.id});
          expect(container.read(activePlaneProvider), end.id);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the Volume tool reads a cone\'s volume from a tap on '
            'its side ($kind)', (tester) async {
          final origin = await pumpWithSolid(
            tester,
            ConeTool(newId: newObjectId),
            kind: kind,
          );
          final cone = construction().objects.whereType<Cone>().single;
          container
              .read(toolProvider.notifier)
              .activate(VolumeTool(newId: newObjectId));
          await tester.pump();
          final shape = shapeOf(cone);
          await tester.tapAt(
            origin +
                camera().spaceToScreen(
                  shape.centre +
                      shape.rise * 0.15 +
                      shape.u * (0.3 * shape.radius),
                ),
            kind: kind,
          );
          await tester.pump();
          final volume = construction().objects
              .whereType<VolumeMeasurement>()
              .single;
          expect(volume.value, closeTo(math.pi * 3600 * 60 / 3, 1e-6));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('an arc under the Cone tool is refused, and the chip '
          'says a whole circle is wanted', (tester) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        final p = FreePoint(id: 'p', position: const Vec2(460, -300));
        final v = FreePoint(id: 'v', position: const Vec2(400, -240));
        final q = FreePoint(id: 'q', position: const Vec2(340, -300));
        container
            .read(commandStackProvider.notifier)
            .execute(
              MacroCommand([
                AddObjectCommand(p),
                AddObjectCommand(v),
                AddObjectCommand(q),
                AddObjectCommand(Arc(id: 'arc', start: p, via: v, end: q)),
              ]),
            );
        container
            .read(toolProvider.notifier)
            .activate(ConeTool(newId: newObjectId));
        await tester.pump();
        final onArc = Vec3(
          400 + 60 * math.cos(math.pi / 4),
          -300 + 60 * math.sin(math.pi / 4),
          0,
        );
        await tester.tapAt(origin + camera().spaceToScreen(onArc));
        await tester.pump();
        expect(find.textContaining('whole circle'), findsOneWidget);
        expect(construction().objects, hasLength(4));
        expect(tester.takeException(), isNull);
      });

      testWidgets('every frame of a turn round a cone and a cylinder '
          'paints: from above, level, below, and down the axis', (
        tester,
      ) async {
        await pumpWithSolid(tester, CylinderTool(newId: newObjectId));
        final o = FreePoint(id: 'co', position: const Vec2(-120, 40));
        final r = FreePoint(id: 'cr', position: const Vec2(-80, 40));
        final ring = CircleCenterPoint(id: 'cring', center: o, onCircle: r);
        final apex = FreePoint(
          id: 'ca',
          position: const Vec2(-60, 90),
          height: 110,
        );
        container
            .read(commandStackProvider.notifier)
            .execute(
              MacroCommand([
                AddObjectCommand(o),
                AddObjectCommand(r),
                AddObjectCommand(ring),
                AddObjectCommand(apex),
                AddObjectCommand(Cone(id: 'cone', base: ring, apex: apex)),
              ]),
            );
        for (final tilt in [0.0, 1e-7, 0.4, math.pi / 2, 2.0, math.pi]) {
          for (final rotation in [0.0, 1.3, -2.2]) {
            await enter(tester, ViewportState(tilt: tilt, rotation: rotation));
            expect(
              tester.takeException(),
              isNull,
              reason: 'tilt $tilt, rotation $rotation',
            );
          }
        }
      });
    });

    group('a sphere', () {
      late Sphere sphere;

      Construction construction() =>
          container.read(constructionProvider).construction;

      /// A sphere of radius 80 on two taps in the plan view, then seen
      /// tilted, with [tool] in hand.
      Future<Offset> pumpWithSphere(
        WidgetTester tester,
        Tool? tool, {
        PointerDeviceKind kind = PointerDeviceKind.mouse,
      }) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container
            .read(toolProvider.notifier)
            .activate(SphereTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + const Offset(380, 420), kind: kind);
        await tester.pump();
        await tester.tapAt(origin + const Offset(460, 420), kind: kind);
        await tester.pump();
        await enter(tester, const ViewportState(tilt: 1.0));
        if (tool == null) {
          container.read(toolProvider.notifier).deactivate();
        } else {
          container.read(toolProvider.notifier).activate(tool);
        }
        await tester.pump();
        sphere = construction().objects.whereType<Sphere>().single;
        return origin;
      }

      /// A point of the screen inside the outline and off every stroke
      /// and dot: up and to the left of the middle.
      Offset inTheDisc() =>
          camera().spaceToScreen(sphere.spaceCentre!) + const Offset(-25, -30);

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('two taps with the Sphere tool make one, in one undo '
            'step ($kind)', (tester) async {
          await pumpWithSphere(tester, null, kind: kind);
          expect(construction().objects, hasLength(3));
          expect(sphere.sphere3!.radius, closeTo(80, 1e-9));
          expect(container.read(spaceViewProvider), isTrue);
          expect(tester.takeException(), isNull);
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects.whereType<Sphere>(), isEmpty);
        });

        testWidgets('a tap inside its outline with the Volume tool reads '
            'its volume ($kind)', (tester) async {
          final origin = await pumpWithSphere(
            tester,
            VolumeTool(newId: newObjectId),
          );
          await tester.tapAt(origin + inTheDisc(), kind: kind);
          await tester.pump();
          final volume = construction().objects
              .whereType<VolumeMeasurement>()
              .single;
          expect(volume.value, closeTo(4 / 3 * math.pi * 512000, 1e-3));
          expect(tester.takeException(), isNull);
        });

        testWidgets('the Section tool, the sphere and bare ground: its '
            'circle in the base plane ($kind)', (tester) async {
          final origin = await pumpWithSphere(
            tester,
            SectionTool(newId: newObjectId),
          );
          await tester.tapAt(origin + inTheDisc(), kind: kind);
          await tester.pump();
          await tester.tapAt(origin + const Offset(120, 560), kind: kind);
          await tester.pump();
          final cut = construction().objects
              .whereType<SphereSectionCircle>()
              .single;
          expect(cut.sheet, Sheet.base);
          expect(cut.circle!.radius, closeTo(80, 1e-9));
          expect(tester.takeException(), isNull);
        });

        testWidgets('the Intersection tool, a line and the sphere: the '
            'meet on the side that was tapped ($kind)', (tester) async {
          final origin = await pumpWithSphere(tester, null);
          // A segment of the base plane through the middle, from left of
          // the sphere to right of it.
          final centre = sphere.spaceCentre!;
          final left = FreePoint(
            id: 'left',
            position: Vec2(centre.x - 140, centre.y),
          );
          final right = FreePoint(
            id: 'right',
            position: Vec2(centre.x + 140, centre.y),
          );
          final across = Segment(id: 'across', point1: left, point2: right);
          container
              .read(commandStackProvider.notifier)
              .execute(
                MacroCommand([
                  AddObjectCommand(left),
                  AddObjectCommand(right),
                  AddObjectCommand(across),
                ]),
              );
          container
              .read(toolProvider.notifier)
              .activate(IntersectionTool(newId: newObjectId));
          await tester.pump();
          // On the segment, outside the sphere; then in the sphere, off
          // the segment, on its right.
          await tester.tapAt(
            origin + camera().spaceToScreen(Vec3(centre.x - 110, centre.y, 0)),
            kind: kind,
          );
          await tester.pump();
          await tester.tapAt(
            origin + camera().spaceToScreen(centre) + const Offset(45, -30),
            kind: kind,
          );
          await tester.pump();
          final meet = construction().objects
              .whereType<LineSphereIntersectionPoint>()
              .single;
          expect(meet.spacePosition!.x, closeTo(centre.x + 80, 1e-6));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('with no tool, a tap inside its outline selects it, and '
          'it paints selected', (tester) async {
        final origin = await pumpWithSphere(tester, null);
        await tester.tapAt(origin + inTheDisc());
        await tester.pump();
        expect(container.read(selectionProvider), {sphere.id});
        expect(tester.takeException(), isNull);
      });

      // Intent 022: a point glued to the sphere, placed and dragged.
      PointOnSphere glued() =>
          construction().objects.whereType<PointOnSphere>().single;
      Offset imageOf(PointOnSphere point) =>
          camera().spaceToScreen(point.spacePosition!);
      bool onNearSide(PointOnSphere point) =>
          (point.spacePosition! - sphere.spaceCentre!).dot(
            camera().towardsViewer,
          ) >=
          0;

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Point tool puts a point on it, under the tap, on '
            'the side that faces the viewer, in one undo step ($kind)', (
          tester,
        ) async {
          final origin = await pumpWithSphere(
            tester,
            PointTool(newId: newObjectId),
            kind: kind,
          );
          await tester.tapAt(origin + inTheDisc(), kind: kind);
          await tester.pump();
          final point = glued();
          expect(point.sphere, same(sphere));
          expect((imageOf(point) - inTheDisc()).distance, lessThan(1e-6));
          expect(onNearSide(point), isTrue);
          expect(
            point.spacePosition!.distanceTo(sphere.spaceCentre!),
            closeTo(80, 1e-9),
          );
          expect(construction().objects.whereType<FreePoint>(), hasLength(2));
          expect(tester.takeException(), isNull);
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects.whereType<PointOnSphere>(), isEmpty);
        });

        testWidgets('a drag moves it over the sphere under the pointer, and '
            'is one command; the sphere stays ($kind)', (tester) async {
          final origin = await pumpWithSphere(
            tester,
            PointTool(newId: newObjectId),
            kind: kind,
          );
          await tester.tapAt(origin + inTheDisc(), kind: kind);
          await tester.pump();
          container.read(toolProvider.notifier).deactivate();
          await tester.pump();
          final stored = glued().parameter;
          final ball = sphere.sphere3!;

          final drag = await tester.startGesture(
            origin + inTheDisc(),
            kind: kind,
          );
          // The first move is what the recogniser takes to call it a drag;
          // the point is previewed from the next one on.
          await drag.moveBy(const Offset(30, 0));
          var pointer = inTheDisc() + const Offset(30, 0);
          for (final step in const [
            Offset(-10, 5),
            Offset(25, 30),
            Offset(-10, 20),
          ]) {
            await drag.moveBy(step);
            await tester.pump();
            pointer += step;
            expect((imageOf(glued()) - pointer).distance, lessThan(1e-6));
            expect(onNearSide(glued()), isTrue);
          }
          await drag.up();
          await tester.pump();

          expect((imageOf(glued()) - pointer).distance, lessThan(1e-6));
          expect(sphere.sphere3!.centre, ball.centre);
          expect(sphere.sphere3!.radiusSquared, ball.radiusSquared);
          expect(
            container.read(viewportProvider),
            const ViewportState(tilt: 1.0),
          );
          // One undo is the whole drag.
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(glued().parameter, stored);
          expect(tester.takeException(), isNull);
        });

        testWidgets('dragged off the sphere it is on the outline, at the '
            'place nearest the pointer, and comes back in ($kind)', (
          tester,
        ) async {
          final origin = await pumpWithSphere(
            tester,
            PointTool(newId: newObjectId),
            kind: kind,
          );
          await tester.tapAt(origin + inTheDisc(), kind: kind);
          await tester.pump();
          container.read(toolProvider.notifier).deactivate();
          await tester.pump();
          final middle = camera().spaceToScreen(sphere.spaceCentre!);

          final drag = await tester.startGesture(
            origin + inTheDisc(),
            kind: kind,
          );
          await drag.moveBy(const Offset(-40, -40));
          await drag.moveTo(origin + middle + const Offset(-150, -200));
          await tester.pump();
          // Radius 80 at one pixel a unit: the outline is a circle of 80.
          expect(
            (imageOf(glued()) - (middle + const Offset(-48, -64))).distance,
            lessThan(1e-6),
          );
          expect(
            (glued().spacePosition! - sphere.spaceCentre!)
                .dot(camera().towardsViewer)
                .abs(),
            lessThan(1e-9),
          );
          await drag.moveTo(origin + middle + const Offset(-30, -40));
          await tester.pump();
          expect(
            (imageOf(glued()) - (middle + const Offset(-30, -40))).distance,
            lessThan(1e-6),
          );
          expect(onNearSide(glued()), isTrue);
          await drag.up();
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        testWidgets('a point on the far side is moved on the far side '
            '($kind)', (tester) async {
          final origin = await pumpWithSphere(tester, null, kind: kind);
          final middle = camera().spaceToScreen(sphere.spaceCentre!);
          const press = Offset(-25, -30);
          final behind = sphere.sphere3!.pointUnder(
            camera().spaceUnder(middle + press),
            camera().towardsViewer,
            near: false,
          )!;
          container
              .read(commandStackProvider.notifier)
              .execute(
                AddObjectCommand(
                  PointOnSphere.near(
                    id: 'far',
                    sphere: sphere,
                    position: behind,
                  ),
                ),
              );
          await tester.pump();
          expect(onNearSide(glued()), isFalse);

          final drag = await tester.startGesture(
            origin + middle + press,
            kind: kind,
          );
          await drag.moveBy(const Offset(30, 10));
          await drag.moveBy(const Offset(20, 40));
          await tester.pump();
          expect(
            (imageOf(glued()) - (middle + press + const Offset(50, 50)))
                .distance,
            lessThan(1e-6),
          );
          expect(onNearSide(glued()), isFalse);
          await drag.up();
          await tester.pump();
          expect(onNearSide(glued()), isFalse);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('a drag over the top of the sphere is like any other: the '
          'point stays under the pointer through the pole', (tester) async {
        final origin = await pumpWithSphere(tester, null);
        final top = sphere.spaceCentre! + const Vec3(0, 0, 80);
        container
            .read(commandStackProvider.notifier)
            .execute(
              AddObjectCommand(
                PointOnSphere.near(id: 'top', sphere: sphere, position: top),
              ),
            );
        await tester.pump();
        final pole = camera().spaceToScreen(top);
        final drag = await tester.startGesture(origin + pole);
        // Out (the move that makes it a drag), back through the pole and
        // out the other side, and round it.
        await drag.moveBy(const Offset(30, 0));
        var pointer = pole + const Offset(30, 0);
        for (final step in const [
          Offset(-18, 0),
          Offset(-6, 0),
          Offset(-6, 0),
          Offset(-0.5, 0),
          Offset(0.5, 0.5),
          Offset(0, -1),
          Offset(-9, 4),
        ]) {
          await drag.moveBy(step);
          await tester.pump();
          pointer += step;
          expect((imageOf(glued()) - pointer).distance, lessThan(1e-6));
        }
        await drag.up();
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('grabbed beside its dot, the point keeps that distance '
          'from the pointer and does not jump', (tester) async {
        final origin = await pumpWithSphere(tester, null);
        final middle = camera().spaceToScreen(sphere.spaceCentre!);
        container
            .read(commandStackProvider.notifier)
            .execute(
              AddObjectCommand(
                PointOnSphere.near(
                  id: 'p',
                  sphere: sphere,
                  position: sphere.sphere3!.pointUnder(
                    camera().spaceUnder(middle + const Offset(-25, -30)),
                    camera().towardsViewer,
                    near: true,
                  )!,
                ),
              ),
            );
        await tester.pump();
        final was = imageOf(glued());
        const lead = Offset(3, -2);
        final drag = await tester.startGesture(origin + was - lead);
        await drag.moveBy(const Offset(30, 0));
        await drag.moveBy(const Offset(-10, 10));
        await tester.pump();
        expect(
          (imageOf(glued()) - (was + const Offset(20, 10))).distance,
          lessThan(1e-6),
        );
        await drag.up();
        await tester.pump();
      });

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Segment tool, two taps on the sphere: a chord '
            'between two points of it, in one undo step ($kind)', (
          tester,
        ) async {
          final origin = await pumpWithSphere(
            tester,
            TwoPointTool(
              newId: newObjectId,
              scope: ToolScope.space,
              build: (id, a, b) => Segment(id: id, point1: a, point2: b),
            ),
            kind: kind,
          );
          final first = inTheDisc();
          final second = inTheDisc() + const Offset(50, -10);
          await tester.tapAt(origin + first, kind: kind);
          await tester.pump();
          await tester.tapAt(origin + second, kind: kind);
          await tester.pump();
          final ends = construction().objects
              .whereType<PointOnSphere>()
              .toList();
          expect(ends, hasLength(2));
          expect((imageOf(ends[0]) - first).distance, lessThan(1e-6));
          expect((imageOf(ends[1]) - second).distance, lessThan(1e-6));
          final chord = construction().objects.whereType<Segment>().single;
          expect(chord.parents, ends);
          expect(construction().objects.whereType<FreePoint>(), hasLength(2));
          expect(tester.takeException(), isNull);
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects.whereType<PointOnSphere>(), isEmpty);
          expect(construction().objects.whereType<Segment>(), isEmpty);
        });
      }

      // Intent 031: the arc of a great circle between two points of it.
      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Great-circle arc tool, two taps on the sphere: the '
            'arc between two points of it, in one undo step; a tap on it '
            'takes it, and it follows a dragged end ($kind)', (tester) async {
          final origin = await pumpWithSphere(
            tester,
            GreatCircleArcTool(newId: newObjectId),
            kind: kind,
          );
          final first = inTheDisc();
          final second = inTheDisc() + const Offset(50, -10);
          await tester.tapAt(origin + first, kind: kind);
          await tester.pump();
          await tester.tapAt(origin + second, kind: kind);
          await tester.pump();
          final ends = construction().objects
              .whereType<PointOnSphere>()
              .toList();
          expect(ends, hasLength(2));
          expect((imageOf(ends[0]) - first).distance, lessThan(1e-6));
          expect((imageOf(ends[1]) - second).distance, lessThan(1e-6));
          final arc = construction().objects.whereType<GreatCircleArc>().single;
          expect(arc.isDefined, isTrue);
          expect(arc.start, same(ends[0]));
          expect(arc.end, same(ends[1]));
          expect(arc.sweep, lessThan(math.pi));
          expect(tester.takeException(), isNull);

          Offset onTheArc(double t) => camera().spaceToScreen(
            arc.plane.frame!.lift(arc.circle!.pointAt(arc.sweep! * t)),
          );
          // With no tool, a tap on its middle takes the arc, and not its
          // plane or the sphere under it.
          container.read(toolProvider.notifier).deactivate();
          await tester.pump();
          await tester.tapAt(origin + onTheArc(0.5), kind: kind);
          await tester.pump();
          expect(container.read(selectionProvider), {arc.id});

          // An end dragged: the arc still ends on it.
          final drag = await tester.startGesture(origin + second, kind: kind);
          await drag.moveBy(const Offset(30, 0));
          await drag.moveBy(const Offset(-10, 25));
          await tester.pump();
          await drag.up();
          await tester.pump();
          expect((onTheArc(1) - imageOf(ends[1])).distance, lessThan(1e-6));
          expect(
            (imageOf(ends[1]) - second - const Offset(20, 25)).distance,
            lessThan(1e-6),
          );
          expect(construction().holdsArcs, isFalse);
          expect(tester.takeException(), isNull);

          // The drag, then the arc with its two points.
          container.read(commandStackProvider.notifier).undo();
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects.whereType<PointOnSphere>(), isEmpty);
          expect(construction().objects.whereType<GreatCircleArc>(), isEmpty);
          expect(construction().objects.whereType<GeoPlane>(), isEmpty);
        });
      }

      // Intent 031, stage B: the triangle between three points of it.
      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Spherical triangle tool, three taps on the sphere: '
            'the triangle, in one undo step. A tap inside takes it, a tap '
            'on a corner or a side takes that, the Point tool makes a point '
            'of the sphere there, and the Angle and Area tools read it '
            '($kind)', (tester) async {
          final origin = await pumpWithSphere(
            tester,
            SphericalTriangleTool(newId: newObjectId),
            kind: kind,
          );
          // Wide enough that a place inside is out of a finger's reach of
          // its sides and of the sphere's centre, which is a point; and on
          // the part of the sphere above the base plane, which a tap
          // reaches before the ground.
          final middle = camera().spaceToScreen(sphere.spaceCentre!);
          final taps = [
            middle + const Offset(-60, -45),
            middle + const Offset(60, -45),
            middle + const Offset(0, 35),
          ];
          for (final at in taps) {
            await tester.tapAt(origin + at, kind: kind);
            await tester.pump();
          }
          final corners = construction().objects
              .whereType<PointOnSphere>()
              .toList();
          expect(corners, hasLength(3));
          for (var i = 0; i < 3; i++) {
            expect((imageOf(corners[i]) - taps[i]).distance, lessThan(1e-6));
          }
          final t = construction().objects
              .whereType<SphericalTriangle>()
              .single;
          expect(t.isDefined, isTrue);
          expect(t.corners, corners);
          expect(
            construction().objects.whereType<GreatCircleArc>(),
            hasLength(3),
          );
          expect(tester.takeException(), isNull);

          final inside = middle + const Offset(-18, -20);
          Offset onSide(int i) {
            final side = t.triangle!.side(i);
            return camera().spaceToScreen(side[side.length ~/ 2]);
          }

          container.read(toolProvider.notifier).deactivate();
          await tester.pump();
          await tester.tapAt(origin + inside, kind: kind);
          await tester.pump();
          expect(container.read(selectionProvider), {t.id});
          await tester.tapAt(origin + taps[1], kind: kind);
          await tester.pump();
          expect(container.read(selectionProvider), {corners[1].id});
          await tester.tapAt(origin + onSide(0), kind: kind);
          await tester.pump();
          expect(container.read(selectionProvider), {t.sides[0].id});
          // Off the sphere's picture of it, on the sphere: the sphere.
          await tester.tapAt(
            origin + middle + const Offset(55, 10),
            kind: kind,
          );
          await tester.pump();
          expect(container.read(selectionProvider), {sphere.id});

          // A tool that makes points makes a point of the sphere inside
          // the triangle, and does not take the triangle.
          container
              .read(toolProvider.notifier)
              .activate(PointTool(newId: newObjectId));
          await tester.pump();
          await tester.tapAt(origin + inside, kind: kind);
          await tester.pump();
          final made = construction().objects.whereType<PointOnSphere>().last;
          expect(
            construction().objects.whereType<PointOnSphere>(),
            hasLength(4),
          );
          expect(made.sphere, same(sphere));
          expect((imageOf(made) - inside).distance, lessThan(1e-6));
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();

          // One tap inside with the Angle tool: the angle at the nearest
          // corner. One with the Area tool: the area.
          container
              .read(toolProvider.notifier)
              .activate(AngleTool(newId: newObjectId));
          await tester.pump();
          await tester.tapAt(origin + inside, kind: kind);
          await tester.pump();
          final angle = construction().objects.whereType<ArcAngle>().single;
          // Nearest on the sphere, which the screen foreshortens.
          final under = sphere.sphere3!.pointUnder(
            camera().spaceUnder(inside),
            camera().towardsViewer,
            near: true,
          )!;
          double away(GeoPoint corner) =>
              corner.spacePosition!.distanceTo(under);
          final nearest = corners.reduce(
            (best, corner) => away(corner) < away(best) ? corner : best,
          );
          final at = corners.indexOf(nearest);
          expect(angle.vertex, same(nearest));
          expect(angle.measure, closeTo(t.triangle!.angleAt(at), 1e-12));
          container
              .read(toolProvider.notifier)
              .activate(AreaTool(newId: newObjectId));
          await tester.pump();
          await tester.tapAt(origin + inside, kind: kind);
          await tester.pump();
          final area = construction().objects
              .whereType<AreaMeasurement>()
              .single;
          expect(area.subject, same(t));
          expect(area.value, closeTo(t.triangle!.area, 1e-9));
          expect(tester.takeException(), isNull);

          // The area, the angle, then the triangle with its arcs and
          // its points.
          for (var i = 0; i < 3; i++) {
            container.read(commandStackProvider.notifier).undo();
          }
          await tester.pump();
          expect(construction().objects.whereType<PointOnSphere>(), isEmpty);
          expect(construction().objects.whereType<GreatCircleArc>(), isEmpty);
          expect(
            construction().objects.whereType<SphericalTriangle>(),
            isEmpty,
          );
          expect(construction().objects.whereType<GeoPlane>(), isEmpty);
        });
      }

      // Intent 032: the tools that take a point and a line or a plane.
      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Parallel tool, a tap on the sphere and a tap on a '
            'line: the parallel through a point of the sphere, in one undo '
            'step ($kind)', (tester) async {
          final origin = await pumpWithSphere(
            tester,
            PointAndLineTool(
              newId: newObjectId,
              build: ParallelLine.new,
              scope: ToolScope.space,
            ),
            kind: kind,
          );
          final middle = sphere.spaceCentre!;
          final from = FreePoint(
            id: 'from',
            position: Vec2(middle.x - 200, middle.y - 60),
          );
          final to = FreePoint(
            id: 'to',
            position: Vec2(middle.x - 200, middle.y + 60),
          );
          final line = LineThroughTwoPoints(
            id: 'beside',
            point1: from,
            point2: to,
          );
          container
              .read(commandStackProvider.notifier)
              .execute(
                MacroCommand([
                  AddObjectCommand(from),
                  AddObjectCommand(to),
                  AddObjectCommand(line),
                ]),
              );
          await tester.pump();
          final before = construction().objects.length;
          await tester.tapAt(origin + inTheDisc(), kind: kind);
          await tester.pump();
          expect(construction().objects, hasLength(before));
          // The held point is not in the figure yet, and is marked.
          final held = container.read(toolProvider).tool! as SpacePointPreview;
          expect(
            (camera().spaceToScreen(held.previewSpacePositions.single) -
                    inTheDisc())
                .distance,
            lessThan(1e-6),
          );
          await tester.tapAt(
            origin + camera().spaceToScreen(Vec3(middle.x - 200, middle.y, 0)),
            kind: kind,
          );
          await tester.pump();
          final point = glued();
          expect((imageOf(point) - inTheDisc()).distance, lessThan(1e-6));
          expect(onNearSide(point), isTrue);
          final parallel = construction().objects
              .whereType<ParallelLine>()
              .single;
          expect(parallel.parents, [point, line]);
          expect(parallel.isDefined, isTrue);
          expect(tester.takeException(), isNull);
          container.read(commandStackProvider.notifier).undo();
          await tester.pump();
          expect(construction().objects, hasLength(before));
        });
      }

      testWidgets('a tool of the plane still sees through it: a circle '
          'starts on the base plane behind it', (tester) async {
        final origin = await pumpWithSphere(
          tester,
          TwoPointTool(
            newId: newObjectId,
            build: (id, a, b) =>
                CircleCenterPoint(id: id, center: a, onCircle: b),
          ),
        );
        await tester.tapAt(origin + inTheDisc());
        await tester.pump();
        await tester.tapAt(origin + inTheDisc() + const Offset(-200, 0));
        await tester.pump();
        expect(construction().objects.whereType<FreePoint>(), hasLength(4));
        expect(construction().objects.whereType<PointOnSphere>(), isEmpty);
        expect(tester.takeException(), isNull);
      });
    });

    // Intent 030: a point glued to the side of a cone or a cylinder,
    // placed and dragged.
    group('the side of a cone and a cylinder', () {
      late Cone cone;
      late Cylinder cylinder;

      Construction construction() =>
          container.read(constructionProvider).construction;

      /// A cone and a cylinder of radius 60, 150 and 120 high, side by
      /// side on the base plane, with [tool] in hand. Seen from low
      /// down, so that a tap on a side falls on the base plane far
      /// behind the solid: from higher up it falls within a finger's
      /// reach of the far half of the base circle, which then takes the
      /// point as a stroke under the finger does.
      Future<Offset> pumpWithSolids(WidgetTester tester, Tool? tool) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        final k = camera().pickBasePlane(const Offset(330, 470))!;
        final y = camera().pickBasePlane(const Offset(560, 470))!;
        final ko = FreePoint(id: 'ko', position: k);
        final kr = FreePoint(id: 'kr', position: k + const Vec2(60, 0));
        final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
        final ka = FreePoint(id: 'ka', position: k, height: 150);
        final yo = FreePoint(id: 'yo', position: y);
        final yr = FreePoint(id: 'yr', position: y + const Vec2(60, 0));
        final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
        final yt = FreePoint(id: 'yt', position: y, height: 120);
        cone = Cone(id: 'cone', base: kc, apex: ka);
        cylinder = Cylinder(id: 'cyl', base: yc, top: yt);
        container
            .read(commandStackProvider.notifier)
            .execute(
              MacroCommand([
                for (final object in <GeoObject>[
                  ko,
                  kr,
                  kc,
                  ka,
                  cone,
                  yo,
                  yr,
                  yc,
                  yt,
                  cylinder,
                ])
                  AddObjectCommand(object),
              ]),
            );
        await enter(tester, const ViewportState(tilt: 1.3));
        if (tool == null) {
          container.read(toolProvider.notifier).deactivate();
        } else {
          container.read(toolProvider.notifier).activate(tool);
        }
        await tester.pump();
        return origin;
      }

      DiscSolidShape sideOf(GeoRoundSolid solid) =>
          solid.shape! as DiscSolidShape;

      /// The angle of the line of [solid]'s side that faces the viewer
      /// most squarely, turned by [off].
      double facingAngle(GeoRoundSolid solid, [double off = 0]) {
        final shape = sideOf(solid);
        var best = 0.0;
        var bestFacing = double.negativeInfinity;
        for (var i = 0; i < 720; i++) {
          final angle = -math.pi + i * math.pi / 360;
          final normal = shape.sideNormal(angle);
          final facing = normal.dot(camera().towardsViewer) / normal.norm;
          if (facing > bestFacing) {
            bestFacing = facing;
            best = angle;
          }
        }
        return best + off;
      }

      /// Where the point of [solid]'s side at [angle] and [along] is
      /// drawn.
      Offset imageAt(GeoRoundSolid solid, double angle, double along) =>
          camera().spaceToScreen(sideOf(solid).sidePoint(angle, along));

      PointOnSide glued() =>
          construction().objects.whereType<PointOnSide>().single;
      Offset imageOf(PointOnSide point) =>
          camera().spaceToScreen(point.spacePosition!);
      double facing(PointOnSide point) {
        final normal = point.shape!.sideNormal(point.parameter.angle);
        return normal.dot(camera().towardsViewer) / normal.norm;
      }

      /// A point put on [solid] by the Point tool where the side at
      /// [angle] off the squarest line and [along] is drawn; the tool is
      /// then put down. Returns where it was tapped. Well up the side:
      /// lower down, a finger's reach finds the centre of the base
      /// behind it, and a point is taken before a surface.
      Future<Offset> place(
        WidgetTester tester,
        Offset origin,
        GeoRoundSolid solid,
        PointerDeviceKind kind, {
        double off = 0.3,
        double along = 0.6,
      }) async {
        final at = imageAt(solid, facingAngle(solid, off), along);
        await tester.tapAt(origin + at, kind: kind);
        await tester.pump();
        container.read(toolProvider.notifier).deactivate();
        await tester.pump();
        return at;
      }

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Point tool puts a point on the side of each, under '
            'the tap, on the part that faces the viewer, in one undo step '
            '($kind)', (tester) async {
          for (final pick in [0, 1]) {
            final origin = await pumpWithSolids(
              tester,
              PointTool(newId: newObjectId),
            );
            final solid = pick == 0 ? cone : cylinder;
            final at = await place(tester, origin, solid, kind);
            final point = glued();
            expect(point.solid, same(solid));
            expect((imageOf(point) - at).distance, lessThan(1e-6));
            expect(facing(point), greaterThan(0));
            expect(point.parameter.along, closeTo(0.6, 1e-6));
            expect(construction().objects.whereType<FreePoint>(), hasLength(6));
            expect(tester.takeException(), isNull);
            container.read(commandStackProvider.notifier).undo();
            await tester.pump();
            expect(construction().objects.whereType<PointOnSide>(), isEmpty);
          }
        });

        testWidgets('a tap on the far end of the cylinder is not on its '
            'side: a point of the plane, as it was ($kind)', (tester) async {
          final origin = await pumpWithSolids(
            tester,
            PointTool(newId: newObjectId),
          );
          // On the far end, clear of its centre, which is a point.
          final top =
              camera().spaceToScreen(sideOf(cylinder).far) +
              const Offset(38, 4);
          await tester.tapAt(origin + top, kind: kind);
          await tester.pump();
          expect(construction().objects.whereType<PointOnSide>(), isEmpty);
          expect(construction().objects.whereType<FreePoint>(), hasLength(7));
        });

        testWidgets('a drag moves it over the side under the pointer, and is '
            'one command; the solid stays ($kind)', (tester) async {
          for (final pick in [0, 1]) {
            final origin = await pumpWithSolids(
              tester,
              PointTool(newId: newObjectId),
            );
            final solid = pick == 0 ? cone : cylinder;
            final at = await place(tester, origin, solid, kind);
            final stored = glued().parameter;
            final shape = sideOf(solid);

            final drag = await tester.startGesture(origin + at, kind: kind);
            // The first move is what the recogniser takes to call it a
            // drag; the point is previewed from the next one on.
            await drag.moveBy(const Offset(0, 30));
            var pointer = at + const Offset(0, 30);
            for (final step in const [
              Offset(-6, -20),
              Offset(8, -25),
              Offset(-4, 15),
            ]) {
              await drag.moveBy(step);
              await tester.pump();
              pointer += step;
              expect((imageOf(glued()) - pointer).distance, lessThan(1e-6));
              expect(facing(glued()), greaterThan(0));
            }
            await drag.up();
            await tester.pump();

            expect((imageOf(glued()) - pointer).distance, lessThan(1e-6));
            expect(sideOf(solid), shape);
            expect(
              container.read(viewportProvider),
              const ViewportState(tilt: 1.3),
            );
            // One undo is the whole drag.
            container.read(commandStackProvider.notifier).undo();
            await tester.pump();
            expect(glued().parameter, stored);
            expect(tester.takeException(), isNull);
          }
        });

        testWidgets('past the base it stops on the rim, at its angle; off '
            'sideways it is on the outline; and it comes back ($kind)', (
          tester,
        ) async {
          for (final pick in [0, 1]) {
            final origin = await pumpWithSolids(
              tester,
              PointTool(newId: newObjectId),
            );
            final solid = pick == 0 ? cone : cylinder;
            final at = await place(tester, origin, solid, kind, off: 0);
            final angle = glued().parameter.angle;

            final drag = await tester.startGesture(origin + at, kind: kind);
            await drag.moveBy(const Offset(0, 30));
            // Down the line of the side it is on, and well past the rim.
            final foot = imageAt(solid, angle, 0);
            await drag.moveTo(origin + foot + (foot - at) * 2);
            await tester.pump();
            expect(glued().parameter.along, 0);
            expect(glued().parameter.angle, closeTo(angle, 1e-6));
            expect((imageOf(glued()) - foot).distance, lessThan(1e-4));

            // Off to the left of the picture, level with its middle.
            final middle = imageAt(solid, angle, 0.5);
            await drag.moveTo(origin + middle + const Offset(-80, 0));
            await tester.pump();
            expect(facing(glued()).abs(), lessThan(1e-6));
            expect(glued().parameter.along, inExclusiveRange(0, 1));
            expect(imageOf(glued()).dx, lessThan(middle.dx));

            await drag.moveTo(origin + at);
            await tester.pump();
            expect((imageOf(glued()) - at).distance, lessThan(1e-6));
            await drag.up();
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        });

        testWidgets('past the far rim of the cylinder it stops on the rim; '
            'beyond the apex of the cone it is the apex, keeps its angle, '
            'and leaves along the line under the pointer ($kind)', (
          tester,
        ) async {
          var origin = await pumpWithSolids(
            tester,
            PointTool(newId: newObjectId),
          );
          var at = await place(tester, origin, cylinder, kind, off: 0);
          final angle = glued().parameter.angle;
          var drag = await tester.startGesture(origin + at, kind: kind);
          await drag.moveBy(const Offset(0, -30));
          final rim = imageAt(cylinder, angle, 1);
          await drag.moveTo(origin + rim + (rim - at));
          await tester.pump();
          expect(glued().parameter.along, 1);
          expect(glued().parameter.angle, closeTo(angle, 1e-6));
          await drag.up();
          await tester.pump();

          origin = await pumpWithSolids(tester, PointTool(newId: newObjectId));
          at = await place(tester, origin, cone, kind, off: 0.2);
          drag = await tester.startGesture(origin + at, kind: kind);
          await drag.moveBy(const Offset(0, -30));
          final apex = camera().spaceToScreen(sideOf(cone).far);
          // Nearly up to the apex along one line of the side, and then
          // on beyond it.
          final near = imageAt(cone, facingAngle(cone, 0.25), 0.9);
          await drag.moveTo(origin + near);
          await tester.pump();
          final arrived = glued().parameter.angle;
          expect(arrived, closeTo(facingAngle(cone, 0.25), 1e-6));
          await drag.moveTo(origin + apex + (apex - near) * 3);
          await tester.pump();
          expect(glued().parameter.along, 1);
          expect(glued().spacePosition, sideOf(cone).far);
          expect(glued().parameter.angle, arrived);
          // Back down another line.
          final other = imageAt(cone, facingAngle(cone, -0.4), 0.5);
          await drag.moveTo(origin + other);
          await tester.pump();
          expect((imageOf(glued()) - other).distance, lessThan(1e-6));
          expect(
            glued().parameter.angle,
            closeTo(facingAngle(cone, -0.4), 1e-6),
          );
          await drag.up();
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        testWidgets('a point on the part that faces away is moved on that '
            'part ($kind)', (tester) async {
          final origin = await pumpWithSolids(tester, null);
          final behind = facingAngle(cylinder) + math.pi;
          container
              .read(commandStackProvider.notifier)
              .execute(
                AddObjectCommand(
                  PointOnSide(
                    id: 'far',
                    solid: cylinder,
                    parameter: SideParameter.normalized(behind + 0.2, 0.5),
                  ),
                ),
              );
          await tester.pump();
          expect(facing(glued()), lessThan(0));
          final at = imageOf(glued());
          final drag = await tester.startGesture(origin + at, kind: kind);
          await drag.moveBy(const Offset(0, 30));
          var pointer = at + const Offset(0, 30);
          for (final step in const [Offset(-15, -20), Offset(25, -30)]) {
            await drag.moveBy(step);
            await tester.pump();
            pointer += step;
            expect((imageOf(glued()) - pointer).distance, lessThan(1e-6));
            expect(facing(glued()), lessThan(0));
          }
          await drag.up();
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('a tool where the active plane is seen edge-on', () {
      late Prism cube;

      Construction construction() =>
          container.read(constructionProvider).construction;

      /// A cube built in the plan view, then seen from the front, where
      /// the base plane is a line.
      Future<Offset> pumpWithCubeFromTheFront(WidgetTester tester) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        container
            .read(toolProvider.notifier)
            .activate(CubeTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(origin + const Offset(300, 420));
        await tester.pump();
        await tester.tapAt(origin + const Offset(460, 420));
        await tester.pump();
        container.read(toolProvider.notifier).deactivate();
        cube = construction().objects.whereType<Prism>().single;
        final fitted = fittedViewport(
          construction().objects,
          tester.getSize(find.byType(GeometryCanvas)),
          tilt: math.pi / 2,
        )!;
        await enter(tester, fitted);
        expect(camera().pickBasePlane(const Offset(400, 300)), isNull);
        return origin;
      }

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('a tool of space takes what is under the tap: a volume, '
            'and a segment between two corners ($kind)', (tester) async {
          final origin = await pumpWithCubeFromTheFront(tester);
          final before = construction().objects.length;
          final v = cube.spaceVertices!;
          container
              .read(toolProvider.notifier)
              .activate(VolumeTool(newId: newObjectId));
          await tester.pump();
          await tester.tapAt(
            origin + camera().spaceToScreen((v[0] + v[6]) * 0.5),
            kind: kind,
          );
          await tester.pump();
          expect(
            construction().objects.whereType<VolumeMeasurement>(),
            hasLength(1),
          );

          container
              .read(toolProvider.notifier)
              .activate(
                TwoPointTool(
                  newId: newObjectId,
                  build: buildSegment,
                  scope: ToolScope.space,
                ),
              );
          await tester.pump();
          // The two front corners across the face: bottom left, top
          // right. Each has a back corner behind it; either will do.
          for (final corner in [v[0], v[5]]) {
            await tester.tapAt(
              origin + camera().spaceToScreen(corner),
              kind: kind,
            );
            await tester.pump();
          }
          expect(construction().objects, hasLength(before + 2));
          final diagonal = construction().objects.whereType<Segment>().last;
          expect(diagonal.isDefined, isTrue);
          expect(container.read(toolProvider.notifier).lastRefusal, isNull);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('a tap that needed a point of the plane adds nothing and '
          'says why', (tester) async {
        final origin = await pumpWithCubeFromTheFront(tester);
        final before = construction().objects.length;
        // A tool of space, on empty canvas.
        container
            .read(toolProvider.notifier)
            .activate(
              TwoPointTool(
                newId: newObjectId,
                build: buildSegment,
                scope: ToolScope.space,
              ),
            );
        await tester.pump();
        await tester.tapAt(origin + const Offset(40, 40));
        await tester.pump();
        expect(construction().objects, hasLength(before));
        expect(
          container.read(toolProvider.notifier).lastRefusal,
          ScopeRefusal.planeEdgeOn,
        );
        expect(find.textContaining('seen edge-on'), findsOneWidget);
        // A tool that builds in the plane, anywhere.
        container
            .read(toolProvider.notifier)
            .activate(
              TwoPointTool(
                newId: newObjectId,
                build: (id, a, b) =>
                    CircleCenterPoint(id: id, center: a, onCircle: b),
              ),
            );
        await tester.pump();
        expect(find.textContaining('seen edge-on'), findsNothing);
        await tester.tapAt(
          origin + camera().spaceToScreen(cube.spaceVertices![0]),
        );
        await tester.pump();
        expect(construction().objects, hasLength(before));
        expect(find.textContaining('seen edge-on'), findsOneWidget);
        // Turned so the plane can be seen, the next tap is taken and the
        // hint goes.
        await enter(
          tester,
          fittedViewport(
            construction().objects,
            tester.getSize(find.byType(GeometryCanvas)),
            tilt: 1.0,
          )!,
        );
        await tester.tapAt(
          origin + camera().spaceToScreen(cube.spaceVertices![0]),
        );
        await tester.pump();
        expect(container.read(toolProvider.notifier).lastRefusal, isNull);
        expect(find.textContaining('seen edge-on'), findsNothing);
      });
    });

    group('a solid pulled up from its base', () {
      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('the Prism tool commits at a default height, steps aside '
            'and hands its top to the lift handle; the pull is one more '
            'command ($kind)', (tester) async {
          await pumpEditor(tester);
          final origin = tester.getTopLeft(find.byType(GeometryCanvas));
          await enter(tester, const ViewportState(tilt: 1.0));
          container
              .read(toolProvider.notifier)
              .activate(PrismTool(newId: newObjectId));
          await tester.pump();

          Future<void> tapAt(Offset at) async {
            final tap = await tester.startGesture(origin + at, kind: kind);
            await tap.up();
            await tester.pump();
          }

          const corners = [
            Offset(200, 420),
            Offset(420, 420),
            Offset(420, 520),
            Offset(200, 520),
          ];
          for (final corner in corners) {
            await tapAt(corner);
          }
          await tapAt(corners.first);
          expect(container.read(toolProvider).tool, isA<PrismTool>());
          await tapAt(const Offset(600, 300));

          final construction = container
              .read(constructionProvider)
              .construction;
          final solid = construction.objects.whereType<Prism>().single;
          final top = solid.top as RaisedPoint;
          expect(solid.isDefined, isTrue);
          expect(top.height, greaterThan(0));
          // The tool stepped aside for the selection and its handle.
          expect(container.read(toolProvider).tool, isNull);
          expect(container.read(selectionProvider), {top.id});
          final handle = LiftHandle.forSelection(
            construction,
            container.read(selectionProvider),
            camera(),
          )!;
          expect(handle.pointId, top.id);

          final before = top.height;
          final drag = await tester.startGesture(
            origin + handle.grip,
            kind: kind,
          );
          await drag.moveBy(handle.axis * 30);
          await drag.moveBy(handle.axis * 30);
          await tester.pump();
          await drag.up();
          await tester.pump();
          expect(top.height, closeTo(before + 60 / handle.pixelsPerUnit, 1e-9));
          // Right, and still right: every far corner straight over its own.
          final v = solid.spaceVertices!;
          for (var i = 0; i < 4; i++) {
            expect((v[4 + i] - v[i]).x.abs(), lessThan(1e-9));
            expect((v[4 + i] - v[i]).y.abs(), lessThan(1e-9));
          }

          final stack = container.read(commandStackProvider.notifier);
          stack.undo();
          await tester.pump();
          expect(top.height, before);
          stack.undo();
          await tester.pump();
          expect(construction.objects, isEmpty);
        });
      }

      testWidgets('a base corner off the active plane is refused, and said', (
        tester,
      ) async {
        await pumpEditor(tester);
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        final lifted = FreePoint(
          id: 'l',
          position: const Vec2(300, -450),
          height: 80,
        );
        container
            .read(commandStackProvider.notifier)
            .execute(AddObjectCommand(lifted));
        await enter(tester, const ViewportState(tilt: 1.0));
        container
            .read(toolProvider.notifier)
            .activate(PyramidTool(newId: newObjectId));
        await tester.pump();
        await tester.tapAt(
          origin + camera().spaceToScreen(lifted.spacePosition!),
        );
        await tester.pump();
        expect(
          container.read(toolProvider.notifier).lastRefusal,
          ScopeRefusal.notInPlane,
        );
        expect(find.textContaining('not in the base plane'), findsOneWidget);
        expect(container.read(toolProvider).tool!.hasPartialInput, isFalse);
      });
    });

    group('the lift handle', () {
      /// Selects the second point — the one with room above it on the
      /// canvas — and returns its handle at the camera.
      Future<LiftHandle> selectFirst(WidgetTester tester, Offset origin) async {
        await tester.tapAt(
          origin + camera().worldToScreen(points()[1].position!),
        );
        await tester.pump();
        expect(container.read(selectionProvider), {points()[1].id});
        final construction = container.read(constructionProvider).construction;
        return LiftHandle.forSelection(
          construction,
          container.read(selectionProvider),
          camera(),
        )!;
      }

      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        testWidgets('dragging the grip lifts the point with the finger: one '
            'command, one undo ($kind)', (tester) async {
          final origin = await pumpWithTwoPoints(tester);
          await enter(tester, const ViewportState(rotation: -0.4, tilt: 1.0));
          final handle = await selectFirst(tester, origin);
          expect(handle.axis.dx, closeTo(0, 1e-12));
          expect(handle.axis.dy, closeTo(-1, 1e-12));
          expect(handle.pixelsPerUnit, closeTo(math.sin(1.0), 1e-12));
          final before = handle.point;

          final drag = await tester.startGesture(
            origin + handle.grip,
            kind: kind,
          );
          await drag.moveBy(const Offset(0, -40));
          // Travel across the axis is ignored.
          await drag.moveBy(const Offset(25, -60));
          await tester.pump();
          await drag.up();
          await tester.pump();

          final point = points()[1];
          expect(point.height, closeTo(100 / math.sin(1.0), 1e-9));
          expect(point.chartPosition, const Vec2(300, -200));
          expect(point.position, isNull);
          final after = camera().spaceToScreen(point.spacePosition!);
          expect(
            (after - (before + const Offset(0, -100))).distance,
            lessThan(1e-9),
          );
          expect(
            container.read(viewportProvider),
            const ViewportState(rotation: -0.4, tilt: 1.0),
          );
          // Still selected, and the other point untouched.
          expect(container.read(selectionProvider), {point.id});
          expect(points()[0].height, 0);

          await tester.tap(find.byIcon(Icons.undo));
          await tester.pump();
          expect(points()[1].height, 0);
          expect(points()[1].position, const Vec2(300, -200));
          // Through the stack, not the button: with the space view's
          // extra controls the bar scrolls in the test window, and Redo,
          // the last button, is past its edge.
          container.read(commandStackProvider.notifier).redo();
          await tester.pump();
          expect(points()[1].height, closeTo(100 / math.sin(1.0), 1e-9));
        });
      }

      testWidgets('released near the plane, the height is exactly 0', (
        tester,
      ) async {
        final origin = await pumpWithTwoPoints(tester);
        await enter(tester, const ViewportState(tilt: 1.0));
        var handle = await selectFirst(tester, origin);
        var drag = await tester.startGesture(origin + handle.grip);
        await drag.moveBy(const Offset(0, -20));
        await drag.moveBy(const Offset(0, -20));
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(points()[1].isLifted, isTrue);

        // Back down to 5 px above the plane: inside the snap.
        handle = LiftHandle.forSelection(
          container.read(constructionProvider).construction,
          container.read(selectionProvider),
          camera(),
        )!;
        drag = await tester.startGesture(origin + handle.grip);
        await drag.moveBy(const Offset(0, 20));
        await drag.moveBy(const Offset(0, 15));
        await tester.pump();
        expect(points()[1].height, 0);
        await drag.up();
        await tester.pump();

        expect(points()[1].height, 0);
        expect(points()[1].isLifted, isFalse);
        expect(points()[1].position, const Vec2(300, -200));
      });

      testWidgets('a lifted point is grabbed where it is drawn and dragged '
          'parallel to its plane', (tester) async {
        final origin = await pumpWithTwoPoints(tester);
        await enter(tester, const ViewportState(rotation: 0.3, tilt: 1.0));
        container
            .read(constructionProvider)
            .construction
            .setFreePointHeight(points()[1].id, 40);
        await tester.pump();
        final drawn = camera().spaceToScreen(points()[1].spacePosition!);
        const drop = Offset(420, 310);

        final drag = await tester.startGesture(origin + drawn);
        await drag.moveTo(origin + const Offset(300, 280));
        await drag.moveTo(origin + drop);
        await tester.pump();
        await drag.up();
        await tester.pump();

        final point = points()[1];
        expect(point.height, 40);
        final landed = camera().spaceToScreen(point.spacePosition!);
        expect((landed - drop).distance, lessThan(1e-6));
        await tester.tap(find.byIcon(Icons.undo));
        await tester.pump();
        expect(points()[1].chartPosition, const Vec2(300, -200));
        expect(points()[1].height, 40);
      });

      testWidgets('a tap on the grip keeps the selection', (tester) async {
        final origin = await pumpWithTwoPoints(tester);
        await enter(tester, const ViewportState(tilt: 1.0));
        final handle = await selectFirst(tester, origin);
        await tester.tapAt(origin + handle.grip);
        await tester.pump();
        expect(container.read(selectionProvider), {points()[1].id});
        expect(points()[1].height, 0);
      });

      testWidgets('looking straight down there is no handle: the same drag '
          'turns the camera', (tester) async {
        final origin = await pumpWithTwoPoints(tester);
        await enter(tester, const ViewportState());
        await tester.tapAt(
          origin + camera().worldToScreen(points()[0].position!),
        );
        await tester.pump();
        final construction = container.read(constructionProvider).construction;
        expect(
          LiftHandle.forSelection(
            construction,
            container.read(selectionProvider),
            camera(),
          ),
          isNull,
        );
        final where =
            camera().worldToScreen(const Vec2(100, -100)) +
            const Offset(0, -LiftHandle.gripDistance);
        final drag = await tester.startGesture(origin + where);
        await drag.moveBy(const Offset(0, -30));
        await drag.moveBy(const Offset(0, -30));
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(points()[0].height, 0);
        expect(camera().state.tilt, greaterThan(0));
      });

      testWidgets('with two points selected there is no handle and nothing is '
          'lifted', (tester) async {
        final origin = await pumpWithTwoPoints(tester);
        await enter(tester, const ViewportState(tilt: 1.0));
        final handle = await selectFirst(tester, origin);
        container.read(selectionProvider.notifier).toggle(points()[0].id);
        await tester.pump();
        final drag = await tester.startGesture(origin + handle.grip);
        await drag.moveBy(const Offset(0, -30));
        await drag.moveBy(const Offset(0, -30));
        await drag.up();
        await tester.pump();
        expect(points()[0].height, 0);
        expect(points()[1].height, 0);
      });

      testWidgets('a lift that vanishes a circle says so, and the circle '
          'returns with the point', (tester) async {
        final origin = await pumpWithTwoPoints(tester);
        final construction = container.read(constructionProvider).construction;
        final circle = FixedRadiusCircle(
          id: 'ring',
          center: points()[1],
          radius: 40,
        );
        container
            .read(commandStackProvider.notifier)
            .execute(AddObjectCommand(circle));
        await tester.pump();
        await enter(tester, const ViewportState(tilt: 1.0));
        final handle = await selectFirst(tester, origin);
        expect(find.textContaining('back in its plane'), findsNothing);

        final drag = await tester.startGesture(origin + handle.grip);
        await drag.moveBy(const Offset(0, -50));
        await drag.moveBy(const Offset(0, -50));
        await tester.pump();
        expect(circle.isDefined, isFalse);
        expect(constructionsWaitingOn(construction, points()[1].id), 1);
        expect(
          find.text('1 construction needs this point back in its plane'),
          findsOneWidget,
        );
        await drag.moveBy(const Offset(0, 98));
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(circle.isDefined, isTrue);
        expect(find.textContaining('back in its plane'), findsNothing);
      });
    });
  });
}

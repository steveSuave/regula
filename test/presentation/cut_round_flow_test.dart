import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/cut_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../editor_container.dart';

/// Intent 021, stage C, on the canvas: a cone cut level at half its
/// height by two taps, and a sphere cut by the ground it stands in,
/// with a mouse at a wide window and by touch at a phone's.
void main() {
  late ProviderContainer container;
  var ids = 0;
  String newId() => 'n${ids++}';

  Construction figure() => container.read(constructionProvider).construction;
  List<RoundPart> parts() => figure().objects.whereType<RoundPart>().toList();

  const centre = Vec2(190, -420);
  const radius = 60.0;
  const height = 160.0;

  Future<void> pumpEditor(
    WidgetTester tester,
    Size screen,
    void Function(Construction c) build,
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
    build(figure());
    await tester.pump();
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
  }

  void cone(Construction c) {
    final o = FreePoint(id: 'o', position: centre);
    final r = FreePoint(id: 'r', position: centre + const Vec2(radius, 0));
    final circle = CircleCenterPoint(id: 'circle', center: o, onCircle: r);
    final apex = RaisedPoint(id: 'apex', foot: o, height: height);
    const hidden = ObjectAttributes(visible: false);
    final on = [
      for (final (k, (dx, dy)) in const [
        (-80.0, -80.0),
        (80.0, -80.0),
        (-80.0, 80.0),
      ].indexed)
        FreePoint(
          id: 'w$k',
          position: centre + Vec2(dx, dy),
          height: height / 2,
          attributes: hidden,
        ),
    ];
    for (final object in <GeoObject>[
      o,
      r,
      circle,
      apex,
      Cone(id: 'cone', base: circle, apex: apex),
      ...on,
      ThreePointPlane(id: 'pl', point1: on[0], point2: on[1], point3: on[2]),
    ]) {
      c.add(object);
    }
  }

  void sphere(Construction c) {
    final o = FreePoint(id: 'o', position: centre);
    final r = FreePoint(id: 'r', position: centre + const Vec2(radius, 0));
    c
      ..add(o)
      ..add(r)
      ..add(Sphere(id: 'sphere', centre: o, through: r));
  }

  for (final (name, screen, kind) in const [
    ('wide, mouse', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone, touch', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    group(name, () {
      CanvasViewport view() => CanvasViewport(container.read(viewportProvider));

      Size canvas(WidgetTester tester) =>
          tester.getSize(find.byType(GeometryCanvas));

      Future<void> tapScreen(WidgetTester tester, Offset at) async {
        await tester.tapAt(
          tester.getTopLeft(find.byType(GeometryCanvas)) + at,
          kind: kind,
        );
        await tester.pumpAndSettle();
      }

      Future<void> tapAt(WidgetTester tester, Vec3 place) =>
          tapScreen(tester, view().spaceToScreen(place));

      GeoObject? topAtScreen(WidgetTester tester, Offset at) =>
          const SpaceHitTester().hitTest(
            figure().objects,
            view(),
            canvas(tester),
            at,
            GeometryCanvas.hitThresholdFor(kind),
          );

      GeoObject? topAt(WidgetTester tester, Vec3 place) =>
          topAtScreen(tester, view().spaceToScreen(place));

      /// A point among [places] of [solid]'s surface that a tap there
      /// is on: nothing in front of it, and the view enters there.
      Vec3 onSolid(WidgetTester tester, GeoSolid solid, Iterable<Vec3> places) {
        for (final at in places) {
          final under = surfacePointUnder(
            figure().objects,
            view(),
            canvas(tester),
            solid,
            view().spaceToScreen(at),
          );
          if (under != null &&
              under.distanceTo(at) < 1e-6 &&
              identical(topAt(tester, at), solid)) {
            return at;
          }
        }
        fail('no such point of ${solid.id} faces the viewer');
      }

      Future<void> use(WidgetTester tester, Tool tool) async {
        container.read(toolProvider.notifier).activate(tool);
        await tester.pumpAndSettle();
      }

      testWidgets('the plane, then the cone low on its side: the frustum, '
          'the cone and its base circle hidden, the section made; then a '
          'tap on the frustum gives the tip; each in one undo '
          'step', (tester) async {
        await pumpEditor(tester, screen, cone);
        final c = figure();
        final solid = c.byId('cone')! as Cone;
        final plane = c.byId('pl')! as ThreePointPlane;
        final before = c.objects.length;
        // On the cone's side a fifth of the way up, round the axis.
        final low = onSolid(tester, solid, [
          for (var k = 0; k < 24; k++)
            Vec3(
              centre.x + radius * 0.8 * math.cos(k * math.pi / 12),
              centre.y + radius * 0.8 * math.sin(k * math.pi / 12),
              height * 0.2,
            ),
        ]);
        final frame = plane.frame!;
        final patch = [
          for (final p in const [
            Vec2(-15, -15),
            Vec2(-15, 80),
            Vec2(80, -15),
            Vec2(175, 80),
            Vec2(80, 175),
            Vec2(175, 175),
          ])
            frame.lift(p),
        ].firstWhere((at) => identical(topAt(tester, at), plane));

        await use(tester, CutTool(newId: newId));
        await tapAt(tester, patch);
        expect(parts(), isEmpty);
        await tapAt(tester, low);
        final frustum = parts().single;
        expect(frustum.volume, closeTo(solid.volume! * 7 / 8, 1e-6));
        expect(figure().objects, hasLength(before + 2));
        expect(figure().objects.whereType<RoundSection>(), hasLength(1));
        expect(solid.attributes.visible, isFalse);
        expect(solid.base.attributes.visible, isFalse);

        // The part is what is under that tap now.
        expect(identical(topAt(tester, low), frustum), isTrue);
        await tapAt(tester, low);
        expect(parts(), hasLength(2));
        final tip = parts().last;
        expect(tip.side, -frustum.side);
        expect(tip.volume, closeTo(solid.volume! / 8, 1e-6));
        // A third tap makes no third part.
        await tapAt(tester, low);
        expect(parts(), hasLength(2));

        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(parts(), hasLength(1));
        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(figure().objects, hasLength(before));
        expect(solid.attributes.visible, isTrue);
        expect(solid.base.attributes.visible, isTrue);
      });

      testWidgets('a sphere standing in the ground, tapped on top, then '
          'the bare ground: the half of it over the ground, and its '
          'equator', (tester) async {
        await pumpEditor(tester, screen, sphere);
        final c = figure();
        final solid = c.byId('sphere')! as Sphere;
        final before = c.objects.length;
        final top = onSolid(tester, solid, [
          Vec3(centre.x, centre.y, radius),
          for (var k = 0; k < 12; k++)
            Vec3(
              centre.x + radius * 0.6 * math.cos(k * math.pi / 6),
              centre.y + radius * 0.6 * math.sin(k * math.pi / 6),
              radius * 0.8,
            ),
        ]);
        // Bare ground: a place of the canvas with nothing under it.
        final size = canvas(tester);
        final bare = [
          for (final fx in const [0.1, 0.9, 0.5])
            for (final fy in const [0.85, 0.15, 0.5])
              Offset(size.width * fx, size.height * fy),
        ].firstWhere((at) => topAtScreen(tester, at) == null);

        await use(tester, CutTool(newId: newId));
        // The ground with nothing held is nothing.
        await tapScreen(tester, bare);
        expect(figure().objects, hasLength(before));
        await tapAt(tester, top);
        expect(parts(), isEmpty);
        await tapScreen(tester, bare);
        final half = parts().single;
        expect(half.plane, isNull);
        expect(half.side, 1);
        expect(half.volume, closeTo(solid.volume! / 2, 1e-6));
        expect(
          figure().objects.whereType<SphereSectionCircle>().single.plane,
          isNull,
        );
        expect(figure().objects, hasLength(before + 2));
        expect(solid.attributes.visible, isFalse);

        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(figure().objects, hasLength(before));
        expect(solid.attributes.visible, isTrue);
      });
    });
  }
}

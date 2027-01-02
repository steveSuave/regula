// Intent 004, milestone 5, stage B: curved ink is dashed where
// something is in front of it — decided at points of the curve.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/bifocal_conic.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circle_segment.dart';
import 'package:regula/domain/construction/objects/circumscribed_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/curve_ink.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/hiders.dart';
import 'package:regula/presentation/canvas/round_outline.dart';

import '../../kitchen_sink.dart';

const _size = Size(800, 600);
const _margin = 1e-6;

CanvasViewport _camera({
  double tilt = math.pi / 3,
  double rotation = -0.5,
  double scale = 1,
}) => CanvasViewport(
  ViewportState(
    pan: const Vec2(-400, 300),
    tilt: tilt,
    rotation: rotation,
    scale: scale,
  ),
);

List<InkCurve>? _curves(CanvasViewport camera, GeoObject object) => curveInkOf(
  camera,
  object,
  box: camera.forObject(object).visibleWorldBox(_size, margin: 8),
  conicFlatnessPx: 0.5,
);

SphereHider _hiderOf(CanvasViewport camera, Sphere sphere) {
  final outline = sphereOutline(camera, sphere.shape! as SphereShape);
  return SphereHider(
    centre: outline.centre,
    radius: outline.radius,
    depth: outline.depth,
    scale: camera.state.scale,
  );
}

/// Every stroked path the painter hands over, with its opacity.
class _Strokes implements Canvas {
  final List<({Rect bounds, double alpha, double length, double width})> paths =
      [];
  final List<(Offset, Offset)> lines = [];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => lines.add((p1, p2));

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.stroke) {
      paths.add((
        bounds: path.getBounds(),
        alpha: paint.color.a,
        length: path.computeMetrics().fold(0, (sum, m) => sum + m.length),
        width: paint.strokeWidth,
      ));
    }
  }

  Iterable<({Rect bounds, double alpha, double length, double width})>
  get dimmed => paths.where((p) => (p.alpha - hiddenInkAlpha).abs() < 1e-6);

  Iterable<({Rect bounds, double alpha, double length, double width})>
  get whole => paths.where((p) => p.alpha == 1);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

_Strokes _paint(
  Construction c,
  CanvasViewport viewport, {
  bool showHidden = false,
  Set<String> selectedIds = const {},
}) {
  final recorder = _Strokes();
  GeometryPainter(
    construction: c,
    viewport: viewport,
    revision: 0,
    defaultColor: const Color(0xFF000000),
    selectionColor: const Color(0xFF0000FF),
    selectedIds: selectedIds,
    highlightedIds: const {},
    showHidden: showHidden,
  ).paint(recorder, _size);
  return recorder;
}

void main() {
  group('a curve given by parameter', () {
    // A circle of 80 px about (150, 150), flat at depth 0.
    InkPoint circle(double u) => (
      point: const Offset(150, 150) + Offset.fromDirection(2 * math.pi * u, 80),
      depth: 0,
    );
    // A square face from (150, 50) to (350, 250), in front.
    final wall = FaceHider((
      loop: const [
        Offset(150, 50),
        Offset(350, 50),
        Offset(350, 250),
        Offset(150, 250),
      ],
      depth: (_) => 5,
    ));

    test('is hidden where a face is in front of it, to the resolution', () {
      // The right half of the circle is under the wall: from the bottom
      // of the turn (u = 1/4, screen y down) round through u = 0 to the
      // top (u = 3/4).
      final hidden = hiddenAlongCurve(circle, 160, [wall], margin: _margin);
      expect(hidden, hasLength(2));
      expect(hidden[0].$1, 0);
      expect(hidden[1].$2, 1);
      // A quarter of a pixel on a circle of 80 px, as a parameter.
      final tolerance = hiddenCurveResolutionPx / (2 * math.pi * 80);
      expect(hidden[0].$2, closeTo(0.25, tolerance));
      expect(hidden[1].$1, closeTo(0.75, tolerance));
    });

    test('the change is found on the curve whatever the steps', () {
      for (final steps in [8, 13, 64, 1000]) {
        final hidden = hiddenAlongCurve(circle, steps, [wall], margin: _margin);
        expect(hidden[0].$2, closeTo(0.25, 1e-3), reason: '$steps steps');
        expect(hidden[1].$1, closeTo(0.75, 1e-3), reason: '$steps steps');
      }
    });

    test('behind nothing, and behind everything', () {
      final behind = FaceHider((loop: wall.face.loop, depth: (_) => -5));
      expect(hiddenAlongCurve(circle, 160, [behind], margin: _margin), isEmpty);
      expect(hiddenAlongCurve(circle, 160, const [], margin: _margin), isEmpty);
      final all = FaceHider((
        loop: const [
          Offset(0, 0),
          Offset(400, 0),
          Offset(400, 400),
          Offset(0, 400),
        ],
        depth: (_) => 5,
      ));
      expect(hiddenAlongCurve(circle, 160, [all], margin: _margin), [
        (0.0, 1.0),
      ]);
    });

    test('a circle on a sphere is not hidden where its chords sag into '
        'it', () {
      // The sphere's own great circle facing the viewer at 30° to the
      // view: every point of it is on the surface, half near, half far.
      final ball = SphereHider(
        centre: const Offset(200, 200),
        radius: 100,
        depth: 0,
        scale: 1,
      );
      InkPoint great(double u) {
        final turn = 2 * math.pi * u;
        // In the plane spanned by screen x and a direction half way
        // between screen y and the view.
        final across = 100 * math.cos(turn);
        final up = 100 * math.sin(turn);
        return (
          point: Offset(200 + across, 200 + up * math.cos(math.pi / 6)),
          depth: up * math.sin(math.pi / 6),
        );
      }

      // Coarse steps: a chord's middle is 2 px inside the sphere.
      final hidden = hiddenAlongCurve(great, 16, [ball], margin: _margin);
      expect(hidden, hasLength(1));
      // Hidden where the depth is below the centre's: the second half.
      expect(hidden.single.$1, closeTo(0.5, 1e-3));
      expect(hidden.single.$2, closeTo(1, 1e-3));
      // The same curve tested as its chords is not hidden at all: a
      // chord is inside the sphere, which hides nothing inside it
      // (intent 034), so the far half would be drawn as seen. Before
      // that intent the chords were hidden nearly whole, near half and
      // all. Either way it is the mistake the rule is there to avoid.
      final sagged = hiddenAlongCurve(
        great,
        16,
        [ball],
        margin: _margin,
        chords: true,
      );
      expect(
        sagged.fold<double>(0, (sum, run) => sum + run.$2 - run.$1),
        lessThan(1e-3),
      );
    });
  });

  group('a curve known only at its samples', () {
    test('is cut exactly along each chord, however long', () {
      // One chord of 400 px passing behind a face 20 px wide: no sample
      // falls behind it.
      final curve = InkCurve.through([
        (point: const Offset(0, 100), depth: 0),
        (point: const Offset(400, 100), depth: 0),
        (point: const Offset(400, 300), depth: 0),
      ]);
      final sliver = FaceHider((
        loop: const [
          Offset(190, 0),
          Offset(210, 0),
          Offset(210, 200),
          Offset(190, 200),
        ],
        depth: (_) => 5,
      ));
      expect(curve.chords, isTrue);
      expect(curve.steps, 2);
      final hidden = hiddenAlongCurve(
        curve.at,
        curve.steps,
        [sliver],
        margin: _margin,
        chords: true,
      );
      expect(hidden, hasLength(1));
      expect(hidden.single.$1, closeTo(190 / 800, 1e-12));
      expect(hidden.single.$2, closeTo(210 / 800, 1e-12));
    });

    test('hidden chords that follow one another are one stretch', () {
      final curve = InkCurve.through([
        for (var i = 0; i <= 10; i++)
          (point: Offset(100.0 + 20 * i, 100 + 3.0 * (i % 2)), depth: 0),
      ]);
      final wall = FaceHider((
        loop: const [
          Offset(0, 0),
          Offset(400, 0),
          Offset(400, 400),
          Offset(0, 400),
        ],
        depth: (_) => 5,
      ));
      expect(
        hiddenAlongCurve(
          curve.at,
          curve.steps,
          [wall],
          margin: _margin,
          chords: true,
        ),
        [(0.0, 1.0)],
      );
    });

    test('its points between samples are on the chords', () {
      final curve = InkCurve.through([
        (point: const Offset(0, 0), depth: 0),
        (point: const Offset(10, 0), depth: 4),
        (point: const Offset(10, 20), depth: 8),
      ]);
      expect(curve.at(0).point, Offset.zero);
      expect(curve.at(0.25).point, const Offset(5, 0));
      expect(curve.at(0.25).depth, 2);
      expect(curve.at(0.5).point, const Offset(10, 0));
      expect(curve.at(0.75).point, const Offset(10, 10));
      expect(curve.at(1).point, const Offset(10, 20));
      expect(curve.sample(1).depth, 4);
    });
  });

  group('the curved ink of each kind', () {
    final o = FreePoint(id: 'o', position: const Vec2(20, -30));
    final p = FreePoint(id: 'p', position: const Vec2(80, -30));
    final q = FreePoint(id: 'q', position: const Vec2(20, 30));
    final camera = _camera();

    void expectAt(InkPoint got, Vec3 space) {
      final screen = camera.spaceToScreen(space);
      expect((got.point - screen).distance, lessThan(1e-9));
      expect(got.depth, closeTo(camera.depthOf(space), 1e-9));
    }

    test('a circle: its own points, with the depth of its sheet', () {
      final circle = CircleCenterPoint(id: 'c', center: o, onCircle: p);
      final curve = _curves(camera, circle)!.single;
      expect(curve.chords, isFalse);
      // About three pixels to the step.
      expect(curve.steps, (2 * math.pi * 60 / inkCurveStepPx).ceil());
      for (final u in [0.0, 0.125, 0.4, 0.99]) {
        final turn = 2 * math.pi * u;
        expectAt(
          curve.at(u),
          Vec3(20 + 60 * math.cos(turn), -30 + 60 * math.sin(turn), 0),
        );
      }
    });

    test('an arc runs from its start to its end through its middle', () {
      final via = FreePoint(
        id: 'v',
        position: Vec2(20 + 60 / math.sqrt2, -30 + 60 / math.sqrt2),
      );
      final arc = Arc(id: 'a', start: p, via: via, end: q);
      final curve = _curves(camera, arc)!.single;
      expectAt(curve.at(0), const Vec3(80, -30, 0));
      expectAt(curve.at(0.5), Vec3(via.position!.x, via.position!.y, 0));
      expectAt(curve.at(1), const Vec3(20, 30, 0));
    });

    test('a circle segment is its arc and its chord', () {
      final via = FreePoint(
        id: 'v',
        position: Vec2(20 + 60 / math.sqrt2, -30 + 60 / math.sqrt2),
      );
      final segment = CircleSegment(id: 's', start: p, via: via, end: q);
      final curves = _curves(camera, segment)!;
      expect(curves, hasLength(2));
      expectAt(curves[0].at(0), const Vec3(80, -30, 0));
      expectAt(curves[0].at(1), const Vec3(20, 30, 0));
      expect(curves[1].steps, 1);
      expectAt(curves[1].at(0), const Vec3(20, 30, 0));
      expectAt(curves[1].at(1), const Vec3(80, -30, 0));
    });

    test('a sector is its two radii and its rim', () {
      final sector = Sector(id: 's', center: o, start: p, end: q);
      final curves = _curves(camera, sector)!;
      expect(curves, hasLength(3));
      expect(curves[0].steps, 1);
      expectAt(curves[0].at(0), const Vec3(20, -30, 0));
      expectAt(curves[0].at(1), const Vec3(80, -30, 0));
      expectAt(curves[1].at(0), const Vec3(80, -30, 0));
      expectAt(curves[1].at(1), const Vec3(20, 30, 0));
      expectAt(curves[2].at(1), const Vec3(20, -30, 0));
    });

    test('an angle\'s marker: the wedge at its radius in pixels, and a '
        'right angle\'s square', () {
      final r = FreePoint(id: 'r', position: const Vec2(60, 10));
      final wedge = VertexAngle(id: 'w', arm1: p, vertex: o, arm2: r);
      final curves = _curves(camera, wedge)!;
      expect(curves, hasLength(3));
      final radius = wedge.attributes.angleMarkerRadius / camera.state.scale;
      expectAt(curves[0].at(0), const Vec3(20, -30, 0));
      expectAt(curves[1].at(0), Vec3(20 + radius, -30, 0));
      expectAt(
        curves[1].at(1),
        Vec3(20 + radius / math.sqrt2, -30 + radius / math.sqrt2, 0),
      );
      expectAt(curves[2].at(1), const Vec3(20, -30, 0));

      final square = VertexAngle(id: 'x', arm1: p, vertex: o, arm2: q);
      final corners = _curves(camera, square)!.single;
      expect(corners.chords, isTrue);
      expect(corners.steps, 4);
      final side = 0.7 * radius;
      expectAt(corners.sample(1), Vec3(20 + side, -30, 0));
      expectAt(corners.sample(2), Vec3(20 + side, -30 + side, 0));
      expectAt(corners.sample(3), Vec3(20, -30 + side, 0));
      expectAt(corners.sample(4), const Vec3(20, -30, 0));
    });

    test('a conic that is no circle: the polygon the painter strokes', () {
      final f1 = FreePoint(id: 'f1', position: const Vec2(-40, 0));
      final f2 = FreePoint(id: 'f2', position: const Vec2(40, 0));
      final on = FreePoint(id: 'on', position: const Vec2(0, 30));
      final ellipse = BifocalConic(
        id: 'e',
        focus1: f1,
        focus2: f2,
        point: on,
        difference: false,
      );
      expect(ellipse.circle, isNull);
      final curve = _curves(camera, ellipse)!.single;
      expect(curve.chords, isTrue);
      expect(curve.steps, greaterThan(16));
      // Closed, and every sample on the ellipse: the two focal
      // distances sum to 100.
      expect(curve.sample(0).point, curve.sample(curve.steps).point);
      for (var i = 0; i < curve.steps; i += 5) {
        final world = camera.pickBasePlane(curve.sample(i).point)!;
        expect(
          (world - const Vec2(-40, 0)).norm + (world - const Vec2(40, 0)).norm,
          closeTo(100, 1e-6),
        );
      }
    });

    test('a sphere\'s outline: a circle of the screen at the centre\'s '
        'depth', () {
      final sphere = Sphere(id: 'ball', centre: o, through: p);
      final curve = _curves(camera, sphere)!.single;
      final centre = camera.spaceToScreen(const Vec3(20, -30, 0));
      for (final u in [0.0, 0.3, 0.7]) {
        expect((curve.at(u).point - centre).distance, closeTo(60, 1e-9));
        expect(curve.at(u).depth, camera.depthOf(const Vec3(20, -30, 0)));
      }
    });

    test('straight ink has none, and a circle too large to walk has '
        'none', () {
      expect(_curves(camera, Segment(id: 's', point1: o, point2: p)), isNull);
      expect(_curves(camera, o), isNull);
      final far = FreePoint(id: 'far', position: const Vec2(5000, -30));
      final huge = CircleCenterPoint(id: 'h', center: far, onCircle: o);
      expect(_curves(camera, huge), isNull);
    });
  });

  group('circles on a sphere', () {
    late Construction c;
    late Sphere sphere;

    setUp(() {
      c = buildSphereKinds();
      sphere = c.objects.whereType<Sphere>().single;
    });

    /// The hidden part of [cut] as the pass finds it, against the far
    /// hemisphere: a point of the sphere is hidden by it exactly when
    /// it is farther than the centre.
    void expectFarHalfHidden(CanvasViewport camera, GeoObject cut) {
      final curve = _curves(camera, cut)!.single;
      final hidden = hiddenAlongCurve(curve.at, curve.steps, [
        _hiderOf(camera, sphere),
      ], margin: _margin * 200);
      final middle = camera.depthOf(sphere.spaceCentre!);
      var length = 0.0;
      for (var i = 0; i < curve.steps; i++) {
        length += (curve.sample(i + 1).point - curve.sample(i).point).distance;
      }
      // A pixel of the curve, as a parameter, where it runs slowest.
      final pixel = 2.5 / length;
      var hiddenCount = 0;
      var seenCount = 0;
      for (var i = 0; i < 2000; i++) {
        final u = i / 2000;
        if (hidden.any(
          (run) => (u - run.$1).abs() < pixel || (u - run.$2).abs() < pixel,
        )) {
          continue;
        }
        final far = curve.at(u).depth < middle;
        final said = hidden.any((run) => u > run.$1 && u < run.$2);
        expect(said, far, reason: 'at $u');
        far ? hiddenCount++ : seenCount++;
      }
      expect(hiddenCount, greaterThan(0));
      expect(seenCount, greaterThan(0));
    }

    test('the equator is hidden over the far half of its turn, to a '
        'pixel, wherever the camera is', () {
      final equator = c.byId('sequator')!;
      for (final (tilt, rotation) in [
        (math.pi / 3, -0.5),
        (0.3, 1.2),
        (1.2, 3.0),
        (2.2, -2.0),
        (math.pi / 3, 0.0),
      ]) {
        final camera = _camera(tilt: tilt, rotation: rotation);
        expectFarHalfHidden(camera, equator);
        // Half of it, by the parameter: the plane is through the
        // centre.
        final curve = _curves(camera, equator)!.single;
        final hidden = hiddenAlongCurve(curve.at, curve.steps, [
          _hiderOf(camera, sphere),
        ], margin: _margin * 200);
        expect(
          hidden.fold<double>(0, (sum, run) => sum + run.$2 - run.$1),
          closeTo(0.5, 2e-3),
          reason: 'tilt $tilt, rotation $rotation',
        );
      }
    });

    test('a section off the centre, in a tilted plane, likewise', () {
      final cut = c.byId('scut')!;
      expect(cut.sheet.plane, isNotNull);
      var both = 0;
      for (final (tilt, rotation) in [
        (math.pi / 3, -0.5),
        (1.3, 1.2),
        (1.45, 3.0),
        (2.4, -2.0),
      ]) {
        final camera = _camera(tilt: tilt, rotation: rotation);
        final curve = _curves(camera, cut)!.single;
        final middle = camera.depthOf(sphere.spaceCentre!);
        final depths = [
          for (var i = 0; i < curve.steps; i++) curve.sample(i).depth,
        ];
        if (depths.any((d) => d < middle) && depths.any((d) => d > middle)) {
          expectFarHalfHidden(camera, cut);
          both++;
        }
      }
      expect(both, greaterThanOrEqualTo(2));
    });

    test('a section circle\'s points are on the sphere', () {
      final camera = _camera();
      final hider = _hiderOf(camera, sphere);
      for (final id in ['sequator', 'scut']) {
        final curve = _curves(camera, c.byId(id)!)!.single;
        for (var i = 0; i < curve.steps; i += 7) {
          final p = curve.sample(i);
          final rho = (p.point - hider.centre).distance;
          final h = math.sqrt(100 * 100 - rho * rho);
          expect((p.depth - hider.depth).abs(), closeTo(h, 1e-6));
        }
      }
    });
  });

  group('the painter', () {
    test('a sphere\'s equator: one stretch whole, one dashed and dimmed, '
        'and the outline whole', () {
      final c = Construction();
      final o = FreePoint(id: 'o', position: Vec2.zero);
      final r = FreePoint(id: 'r', position: const Vec2(100, 0));
      final sphere = Sphere(id: 'ball', centre: o, through: r);
      c
        ..add(o)
        ..add(r)
        ..add(sphere)
        ..add(SphereSectionCircle(id: 'equator', sphere: sphere));
      final camera = _camera();
      // The circle that is an object is the equator: the sphere draws
      // none of its own under it (intent 035).
      final strokes = _paint(c, camera);
      final centre = camera.spaceToScreen(Vec3.zero);
      expect(strokes.dimmed, hasLength(1));
      // The far half of the ellipse is its upper half on the screen.
      final dimmed = strokes.dimmed.single;
      expect(dimmed.bounds.bottom, closeTo(centre.dy, 1));
      expect(
        dimmed.bounds.top,
        closeTo(centre.dy - 100 * math.cos(math.pi / 3), 1),
      );
      expect(dimmed.bounds.width, closeTo(200, 1));
      // The near half and the outline.
      // The near half, one stroke through the point the circle's
      // parameter starts at, and the outline.
      expect(strokes.whole, hasLength(2));
      final near = strokes.whole.firstWhere((p) => p.bounds.height < 150);
      expect(near.bounds.top, closeTo(centre.dy, 1));
      expect(near.bounds.width, closeTo(200, 1));
      // Dashed: about half its length is ink.
      final halfEllipse = near.length;
      expect(dimmed.length, closeTo(halfEllipse / 2, halfEllipse * 0.1));
    });

    test('in plan nothing is cut, and with the sphere hidden nothing '
        'is', () {
      final c = Construction();
      final o = FreePoint(id: 'o', position: Vec2.zero);
      final r = FreePoint(id: 'r', position: const Vec2(100, 0));
      final sphere = Sphere(id: 'ball', centre: o, through: r);
      c
        ..add(o)
        ..add(r)
        ..add(sphere)
        ..add(SphereSectionCircle(id: 'equator', sphere: sphere));
      expect(_paint(c, _camera(tilt: 0, rotation: 0)).dimmed, isEmpty);
      ChangeAttributesCommand({
        sphere.id: sphere.attributes.copyWith(visible: false),
      }).apply(c);
      final strokes = _paint(c, _camera());
      expect(strokes.dimmed, isEmpty);
      // The equator alone, by the code that always drew it.
      expect(strokes.paths, hasLength(1));
    });

    group('and a cube', () {
      late Construction c;
      late Prism cube;
      var ids = 0;

      setUp(() {
        ids = 0;
        c = Construction();
        final tool = CubeTool(newId: () => 'n${ids++}')
          ..onInput(ToolInput(const Vec2(-50, -50), objects: c.objects));
        (tool.onInput(
          ToolInput(const Vec2(50, -50), objects: c.objects),
        ) as ToolCommitted).command.apply(c);
        cube = c.objects.whereType<Prism>().single;
      });

      /// What adding objects to the cube's picture adds to its strokes:
      /// the cube's own dashed edges are not the curve's.
      late _Strokes bare;
      List<({Rect bounds, double alpha, double length, double width})> added(
        _Strokes now,
      ) => [
        for (final p in now.paths)
          if (!bare.paths.contains(p)) p,
      ];

      CircleCenterPoint circleAbout(Vec2 centre, double radius) {
        bare = _paint(c, _camera());
        final o = FreePoint(id: 'co', position: centre);
        final p = FreePoint(
          id: 'cp',
          position: Vec2(centre.x + radius, centre.y),
        );
        final circle = CircleCenterPoint(id: 'circle', center: o, onCircle: p);
        c
          ..add(o)
          ..add(p)
          ..add(circle);
        return circle;
      }

      double around(InkCurve curve) {
        var length = 0.0;
        for (var i = 0; i < curve.steps; i++) {
          length +=
              (curve.sample(i + 1).point - curve.sample(i).point).distance;
        }
        return length;
      }

      test('a circle under it, on the ground, is dashed whole', () {
        // Inside the cube's base, seen from above: the base is the
        // back face.
        final circle = circleAbout(const Vec2(0, 0), 30);
        final camera = _camera();
        final ring = added(_paint(c, camera)).single;
        expect(ring.alpha, closeTo(hiddenInkAlpha, 1e-6));
        expect(ring.bounds.width, closeTo(60, 0.5));
        // Dashes: half its length is ink.
        final whole = around(_curves(camera, circle)!.single);
        expect(ring.length, closeTo(whole / 2, whole * 0.05));
      });

      test('a circle round it is dashed where the cube is in front and '
          'whole elsewhere', () {
        final circle = circleAbout(const Vec2(0, 0), 90);
        final camera = _camera();
        final strokes = added(_paint(c, camera));
        final seen = strokes.where((p) => p.alpha == 1);
        final dashed = strokes.where((p) => p.alpha != 1);
        expect(seen, isNotEmpty);
        expect(dashed, isNotEmpty);
        // Seen and hidden together are the whole circle: the dashes
        // are half ink.
        final whole = around(_curves(camera, circle)!.single);
        expect(
          seen.fold<double>(0, (sum, p) => sum + p.length) +
              2 * dashed.fold<double>(0, (sum, p) => sum + p.length),
          closeTo(whole, whole * 0.05),
        );
      });

      test('a circle nothing is in front of is drawn by the call that '
          'always drew it', () {
        // Far off to the side of the cube.
        circleAbout(const Vec2(300, 0), 40);
        final camera = _camera();
        final withCube = _paint(c, camera);
        ChangeAttributesCommand({
          cube.id: cube.attributes.copyWith(visible: false),
        }).apply(c);
        final without = _paint(c, camera);
        expect(without.dimmed, isEmpty);
        expect(withCube.whole.toList(), without.whole.toList());
        expect(withCube.whole, hasLength(1));
        // And that call is the oval the sheet canvas maps, not a
        // polygon through sample points: its box is the oval's.
        final ellipse = _curves(camera, c.byId('circle')!)!.single;
        var sampled = Rect.fromPoints(
          ellipse.sample(0).point,
          ellipse.sample(0).point,
        );
        for (var i = 1; i < ellipse.steps; i++) {
          final at = ellipse.sample(i).point;
          sampled = sampled.expandToInclude(Rect.fromPoints(at, at));
        }
        expect(
          withCube.whole.single.bounds.width,
          greaterThanOrEqualTo(sampled.width),
        );
      });

      test('in the sphere around it the cube is drawn as the cube alone '
          'is (intent 034)', () {
        final around = CircumscribedSphere(id: 'around', solid: cube);
        c.add(around);
        expect(around.sphere3, isNotNull);
        void show(bool visible) => ChangeAttributesCommand({
          around.id: around.attributes.copyWith(visible: visible),
        }).apply(c);
        for (final camera in [
          _camera(),
          _camera(tilt: 1.3, rotation: 0.4),
          _camera(tilt: 2.0, rotation: 2.5),
        ]) {
          // A sphere that is not shown hides nothing.
          show(false);
          final alone = _paint(c, camera);
          // Some edge is whole and some dashed, or the test says
          // nothing.
          expect(alone.lines, isNotEmpty);
          expect(alone.dimmed, isNotEmpty);
          show(true);
          final inside = _paint(c, camera);
          expect(inside.lines, alone.lines);
          for (final path in alone.paths) {
            expect(inside.paths, contains(path));
          }
          // What the sphere adds is its own outline and its equator
          // (intent 035), whose far part is the one more dash.
          expect(inside.dimmed.length, alone.dimmed.length + 1);
          expect(
            inside.dimmed.where(
              (p) =>
                  p.width ==
                  around.attributes.strokeWidth *
                      GeometryPainter.equatorWidthShare,
            ),
            hasLength(1),
          );
        }
      });

      test('an angle\'s marker under the cube is dashed', () {
        bare = _paint(c, _camera());
        final v = FreePoint(id: 'av', position: const Vec2(-20, -20));
        final a = FreePoint(id: 'aa', position: const Vec2(30, -20));
        final b = FreePoint(id: 'ab', position: const Vec2(0, 30));
        c
          ..add(v)
          ..add(a)
          ..add(b)
          ..add(VertexAngle(id: 'angle', arm1: a, vertex: v, arm2: b));
        // Its two spokes and its rim, all three behind the top face.
        final marker = added(_paint(c, _camera()));
        expect(marker, hasLength(3));
        for (final stroke in marker) {
          expect(stroke.alpha, closeTo(hiddenInkAlpha, 1e-6));
        }
      });
    });
  });

  group('the equator a sphere is drawn with (intent 035)', () {
    late Construction c;
    late Sphere sphere;

    setUp(() {
      c = Construction();
      final o = FreePoint(id: 'o', position: Vec2.zero);
      final r = FreePoint(id: 'r', position: const Vec2(100, 0));
      sphere = Sphere(id: 'ball', centre: o, through: r);
      c
        ..add(o)
        ..add(r)
        ..add(sphere);
    });

    /// The hidden stretches of the equator, by the frame's own hiders.
    List<(double, double)> hiddenOf(CanvasViewport camera) {
      final curve = equatorInkOf(camera, sphere)!;
      final hiders = hidersOf(c.objects, camera, _size);
      return hiddenAlongCurve(
        curve.at,
        curve.steps,
        hiders.all,
        margin: hiders.margin,
        samples: curve.points,
      );
    }

    test('its ink is the great circle level with the centre', () {
      final camera = _camera();
      final curve = equatorInkOf(camera, sphere)!;
      expect(curve.closed, isTrue);
      expect(curve.chords, isFalse);
      final centre = camera.spaceToScreen(Vec3.zero);
      for (var i = 0; i <= curve.steps; i++) {
        final p = curve.sample(i).point - centre;
        // The ellipse of half-axes 100 and 100 cos tilt.
        final y = p.dy / math.cos(math.pi / 3);
        expect(math.sqrt(p.dx * p.dx + y * y), closeTo(100, 1e-6));
      }
      expect(equatorInkOf(_camera(tilt: 0, rotation: 0), sphere), isNull);
    });

    test('the far half is hidden by its own sphere, one stretch, wherever '
        'the camera is', () {
      final random = math.Random(35);
      for (var trial = 0; trial < 200; trial++) {
        // Clear of the views straight down and up, where it has none.
        final tilt = 0.3 + random.nextDouble() * (math.pi - 0.6);
        if ((tilt - math.pi / 2).abs() < 0.02) {
          continue;
        }
        final camera = _camera(
          tilt: tilt,
          rotation: random.nextDouble() * 2 * math.pi,
        );
        final curve = equatorInkOf(camera, sphere)!;
        final hidden = hiddenOf(camera);
        final reason = 'tilt $tilt, rotation ${camera.state.rotation}';
        // One stretch, or two that are one through the parameter's
        // start.
        expect(
          hidden.length == 1 ||
              (hidden.length == 2 &&
                  hidden.first.$1 == 0 &&
                  hidden.last.$2 == 1),
          isTrue,
          reason: '$reason: $hidden',
        );
        expect(
          hidden.fold<double>(0, (sum, run) => sum + run.$2 - run.$1),
          closeTo(0.5, 5e-3),
          reason: reason,
        );
        // And it is the far one.
        final middle = camera.depthOf(Vec3.zero);
        for (final (from, to) in hidden) {
          expect(
            curve.at((from + to) / 2).depth,
            lessThan(middle),
            reason: reason,
          );
        }
      }
    });

    test('as the camera turns past the places it touches the outline the '
        'hidden half turns with it and does not break up', () {
      for (var k = 0; k < 400; k++) {
        final camera = _camera(rotation: -0.5 + k * 1e-3);
        final hidden = hiddenOf(camera);
        expect(hidden.length, lessThanOrEqualTo(2), reason: 'at $k');
        expect(
          hidden.fold<double>(0, (sum, run) => sum + run.$2 - run.$1),
          closeTo(0.5, 5e-3),
          reason: 'at $k',
        );
      }
    });

    group('painted', () {
      test('a sphere alone: its outline, the near half whole and thinner, '
          'the far half dashed and dimmed', () {
        final camera = _camera();
        final strokes = _paint(c, camera);
        final centre = camera.spaceToScreen(Vec3.zero);
        final dimmed = strokes.dimmed.single;
        // The far half of the ellipse is its upper half on the screen.
        expect(dimmed.bounds.bottom, closeTo(centre.dy, 1));
        expect(
          dimmed.bounds.top,
          closeTo(centre.dy - 100 * math.cos(math.pi / 3), 1),
        );
        expect(dimmed.bounds.width, closeTo(200, 1));
        expect(strokes.whole, hasLength(2));
        final outline = strokes.whole.firstWhere((p) => p.bounds.height > 150);
        final near = strokes.whole.firstWhere((p) => p.bounds.height < 150);
        expect(near.bounds.top, closeTo(centre.dy, 1));
        expect(near.bounds.width, closeTo(200, 1));
        expect(
          near.width,
          closeTo(outline.width * GeometryPainter.equatorWidthShare, 1e-9),
        );
        expect(dimmed.width, near.width);
        // Dashed: about half its length is ink.
        expect(dimmed.length, closeTo(near.length / 2, near.length * 0.1));
      });

      test('in plan it is the outline alone', () {
        final strokes = _paint(c, _camera(tilt: 0, rotation: 0));
        expect(strokes.paths, hasLength(1));
      });

      test('a hidden sphere has none, and shown with the hidden objects '
          'its far half is dashed all the same', () {
        ChangeAttributesCommand({
          sphere.id: sphere.attributes.copyWith(visible: false),
        }).apply(c);
        expect(_paint(c, _camera()).paths, isEmpty);
        final strokes = _paint(c, _camera(), showHidden: true);
        // The outline, the near half, the far half: two strengths.
        expect(strokes.paths, hasLength(3));
        final alphas = {for (final p in strokes.paths) p.alpha}.toList()
          ..sort();
        expect(alphas, hasLength(2));
        expect(alphas.first, closeTo(alphas.last * hiddenInkAlpha, 1e-6));
      });

      test('a circle drawn on the equator is the equator: the sphere '
          'strokes none of its own, and strokes it again beside a circle '
          'that is elsewhere', () {
        final own =
            sphere.attributes.strokeWidth * GeometryPainter.equatorWidthShare;
        final level = SphereSectionCircle(id: 'level', sphere: sphere);
        c.add(level);
        expect(
          _paint(c, _camera()).paths.where((p) => p.width == own),
          isEmpty,
        );
        // Hidden, it is not drawn, and the sphere's own is.
        ChangeAttributesCommand({
          level.id: level.attributes.copyWith(visible: false),
        }).apply(c);
        expect(
          _paint(c, _camera()).paths.where((p) => p.width == own),
          hasLength(2),
        );
      });

      test('a selected sphere has no halo round its equator', () {
        final plain = _paint(c, _camera());
        final selected = _paint(c, _camera(), selectedIds: {sphere.id});
        expect(selected.paths.length, plain.paths.length + 1);
      });

      test('a cube in front of it dashes more of it', () {
        final alone = _paint(c, _camera()).dimmed.single.length;
        // A cube between the sphere and the viewer.
        var ids = 0;
        final tool = CubeTool(newId: () => 'n${ids++}')
          ..onInput(ToolInput(const Vec2(-40, -260), objects: c.objects));
        (tool.onInput(
          ToolInput(const Vec2(40, -260), objects: c.objects),
        ) as ToolCommitted).command.apply(c);
        final strokes = _paint(c, _camera(rotation: 0));
        final ofEquator = strokes.dimmed
            .where(
              (s) =>
                  s.width ==
                  sphere.attributes.strokeWidth *
                      GeometryPainter.equatorWidthShare,
            )
            .fold<double>(0, (sum, s) => sum + s.length);
        expect(ofEquator, greaterThan(alone * 1.05));
      });
    });

    test('a cap over the equator has none, and the rest of the sphere has '
        'it whole, its far half dashed', () {
      final parts = buildSphereCap();
      final cap = parts.byId('cap')! as GeoRoundSolid;
      final rest = parts.byId('rest')! as GeoRoundSolid;
      final camera = _camera();
      expect(equatorInkOf(camera, cap), isNull);
      final curve = equatorInkOf(camera, rest)!;
      expect(curve.closed, isTrue);
      final hiders = hidersOf(parts.objects, camera, _size);
      final hidden = hiddenAlongCurve(
        curve.at,
        curve.steps,
        hiders.all,
        margin: hiders.margin,
        samples: curve.points,
      );
      expect(
        hidden.fold<double>(0, (sum, run) => sum + run.$2 - run.$1),
        closeTo(0.5, 5e-3),
      );
    });
  });

  // Intent 031: the plane of a great-circle arc goes through the centre,
  // so it is seen edge-on whenever the two ends and the centre line up
  // on the screen, and a plane seen edge-on has no depth to read back
  // off the screen.
  group('an arc of a great circle seen edge-on', () {
    const centre = Vec3(20, 10, 60);
    const radius = 50.0;

    /// The hidden stretches of the arc between the two places of the
    /// sphere at `±spread` from [facing] towards [across], as the camera
    /// sees them.
    List<(double, double)> hiddenOf(
      CanvasViewport camera,
      Vec3 facing,
      Vec3 across,
      double spread,
    ) {
      final o = FreePoint(id: 'o', position: const Vec2(20, 10), height: 60);
      final r = FreePoint(id: 'r', position: const Vec2(70, 10), height: 60);
      final ball = Sphere(id: 's', centre: o, through: r);
      PointOnSphere at(String id, double sign) => PointOnSphere.near(
        id: id,
        sphere: ball,
        position:
            centre +
            (facing * math.cos(spread) + across * (sign * math.sin(spread))) *
                radius,
      );
      final from = at('p', 1);
      final to = at('q', -1);
      final plane = GreatCirclePlane(
        id: 'pl',
        sphere: ball,
        start: from,
        end: to,
      );
      final arc = GreatCircleArc(id: 'arc', plane: plane);
      Construction()
        ..add(o)
        ..add(r)
        ..add(ball)
        ..add(from)
        ..add(to)
        ..add(plane)
        ..add(arc);
      expect(arc.isDefined, isTrue);
      final curve = _curves(camera, arc)!.single;
      return hiddenAlongCurve(curve.at, curve.steps, [
        _hiderOf(camera, ball),
      ], margin: _margin * 200);
    }

    test('in front it is seen whole, and round the back hidden whole, '
        'exactly edge-on and a little off it', () {
      for (final (tilt, rotation) in [
        (math.pi / 3, -0.5),
        (1.2, 3.0),
        (0.3, 1.2),
      ]) {
        final camera = _camera(tilt: tilt, rotation: rotation);
        final view = camera.towardsViewer;
        final side = view.cross(Vec3.unitZ).normalizedOrNull!;
        final up = view.cross(side);
        for (final turn in [0.0, 0.7, 2.0]) {
          // Any direction square to the view: the arc's plane then holds
          // the view, and is seen as a straight line through the centre.
          final across = side * math.cos(turn) + up * math.sin(turn);
          for (final lean in [0.0, 1e-9, 0.01, 0.04, -0.04, 0.2]) {
            // Leant a little out of the view: nearly edge-on.
            final facing = (view + up.cross(across) * lean).normalizedOrNull!;
            final reason = 'tilt $tilt, turn $turn, lean $lean';
            expect(
              hiddenOf(camera, facing, across, 0.7),
              isEmpty,
              reason: reason,
            );
            final behind = hiddenOf(camera, -facing, across, 0.7);
            expect(behind, hasLength(1), reason: reason);
            expect(behind.single.$1, closeTo(0, 1e-9), reason: reason);
            expect(behind.single.$2, closeTo(1, 1e-9), reason: reason);
          }
        }
      }
    });
  });
}

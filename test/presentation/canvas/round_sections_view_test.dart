// Intent 015: a section of a cone or a cylinder as it is drawn, picked,
// framed and labelled. Each of these once read a circle's or a conic's
// whole curve, which for a section is mostly not there.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/conic_shape.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/presentation/canvas/canvas_hit_tester.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/curve_ink.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/label_anchor.dart';
import 'package:regula/presentation/canvas/plane_patch.dart';
import 'package:regula/presentation/canvas/round_outline.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../../kitchen_sink.dart';

const _size = Size(800, 600);

/// The camera with the space point [at] in the middle of the canvas.
CanvasViewport _camera({
  double tilt = math.pi / 3,
  double rotation = -0.5,
  double scale = 1,
  Vec3 at = Vec3.zero,
}) {
  final probe = CanvasViewport(
    ViewportState(tilt: tilt, rotation: rotation, scale: scale),
  );
  return CanvasViewport(
    probe.pannedByScreen(_size.center(Offset.zero) - probe.spaceToScreen(at)),
  );
}

class _Paths implements Canvas {
  final List<({Rect bounds, double alpha, double length, Color color})>
  strokes = [];
  final List<({Path path, double alpha})> fills = [];

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.fill) {
      fills.add((path: path, alpha: paint.color.a));
      return;
    }
    strokes.add((
      bounds: path.getBounds(),
      alpha: paint.color.a,
      length: path.computeMetrics().fold(0, (sum, m) => sum + m.length),
      color: paint.color,
    ));
  }

  Iterable<({Rect bounds, double alpha, double length, Color color})>
  get dimmed => strokes.where((p) => (p.alpha - hiddenInkAlpha).abs() < 1e-6);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// What the painter hands over for [only], everything else made
/// invisible but [others].
_Paths _paint(
  Construction c,
  CanvasViewport viewport,
  Set<String> shown, {
  Set<String> selected = const {},
}) {
  for (final object in c.objects) {
    if (object.attributes.visible != shown.contains(object.id)) {
      ChangeAttributesCommand({
        object.id: object.attributes.copyWith(
          visible: shown.contains(object.id),
        ),
      }).apply(c);
    }
  }
  final recorder = _Paths();
  GeometryPainter(
    construction: c,
    viewport: viewport,
    revision: 0,
    defaultColor: const Color(0xFF000000),
    selectionColor: const Color(0xFF0000FF),
    selectedIds: selected,
  ).paint(recorder, _size);
  return recorder;
}

/// How squarely the side of [solid] faces [view] at its point [p]: the
/// cosine to the outward normal, which on a convex solid is positive
/// exactly where the surface is seen.
double _facing(DiscSolidShape solid, Vec3 p, Vec3 view) {
  final level = solid.normal.dot(p - solid.centre) / solid.height;
  final off = p - solid.centre - solid.rise * level;
  final angle = math.atan2(off.dot(solid.v), off.dot(solid.u));
  final out = solid.u * math.cos(angle) + solid.v * math.sin(angle);
  final along = solid.v * math.cos(angle) - solid.u * math.sin(angle);
  final generator = solid is ConeShape
      ? solid.far - solid.rim(angle)
      : solid.rise;
  var normal = along.cross(generator);
  if (normal.dot(out) < 0) {
    normal = normal * -1;
  }
  return normal.dot(view) / (normal.norm * view.norm);
}

void main() {
  /// A cone or a cylinder of radius 60 and height 120 on the ground,
  /// leaning by [lean], cut by the plane through three points.
  RoundSection cut(
    Construction c,
    bool cone,
    List<Vec3> plane, {
    double lean = 0,
  }) {
    final o = FreePoint(id: 'o', position: Vec2.zero);
    final r = FreePoint(id: 'r', position: const Vec2(60, 0));
    final a = FreePoint(id: 'a', position: Vec2(lean, 0), height: 120);
    final base = CircleCenterPoint(id: 'base', center: o, onCircle: r);
    final solid = cone
        ? Cone(id: 'k', base: base, apex: a)
        : Cylinder(id: 'k', base: base, top: a);
    final p = [
      for (final (i, at) in plane.indexed)
        FreePoint(id: 'p$i', position: Vec2(at.x, at.y), height: at.z),
    ];
    final pl = ThreePointPlane(
      id: 'pl',
      point1: p[0],
      point2: p[1],
      point3: p[2],
    );
    final section = RoundSection(id: 's', solid: solid, plane: pl);
    for (final object in <GeoObject>[o, r, a, base, solid, ...p, pl, section]) {
      c.add(object);
    }
    return section;
  }

  /// The plane through (x, 0, z), level across, at [slope] along x.
  List<Vec3> sloped(double x, double z, double slope) => [
    Vec3(x, 0, z),
    Vec3(x, 10, z),
    Vec3(x + 100, 0, z + 100 * slope),
  ];
  List<Vec3> upright(double x) => [
    Vec3(x, 0, 0),
    Vec3(x, 10, 0),
    Vec3(x, 0, 100),
  ];

  final figures = <String, (bool, List<Vec3>, double)>{
    'an ellipse on a cylinder': (false, sloped(0, 60, 0.5), 0),
    'an ellipse on a leaning cylinder': (false, sloped(20, 60, -0.4), 40),
    'a cylinder cut by both its ends': (false, sloped(0, 60, 4), 0),
    'an ellipse on a cone': (true, sloped(0, 40, 0.3), 0),
    'a parabola': (true, sloped(-20, 40, 2), 0),
    'a hyperbola': (true, upright(20), 0),
    'a hyperbola a thousandth off the apex': (true, upright(0.001), 0),
    'a hyperbola a millionth off the apex': (true, upright(1e-6), 0),
    'a triangle': (true, upright(0), 0),
    'a parallelogram': (false, upright(20), 0),
  };

  group('the ink', () {
    for (final MapEntry(key: name, value: (cone, plane, lean))
        in figures.entries) {
      test('$name: every drawn point is on the solid, at any zoom', () {
        final section = cut(Construction(), cone, plane, lean: lean);
        final solid = section.solid.shape! as DiscSolidShape;
        final frame = section.sheet.frame!;
        final shoulder = frame.lift(section.cut!.farthest(const Vec2(0, 1)));
        void expectOn(Vec3 p) {
          final level = solid.normal.dot(p - solid.centre) / solid.height;
          expect(level, inInclusiveRange(-1e-9, 1 + 1e-9));
          final reach = solid.radius * (solid is ConeShape ? 1 - level : 1);
          final off = p - solid.centre - solid.rise * level;
          expect(off.norm, lessThanOrEqualTo(reach + 1e-7));
        }

        for (final scale in const [0.2, 1.0, 40.0, 2000.0]) {
          final camera = _camera(scale: scale, at: shoulder);
          final view = camera.forObject(section);
          for (final p in roundSectionOutline(section.cut!, view.flat)) {
            expectOn(frame.lift(p));
          }
          final curves = curveInkOf(
            camera,
            section,
            box: view.visibleWorldBox(_size, margin: 8),
            conicFlatnessPx: 0.5,
          )!;
          expect(curves, isNotEmpty);
          for (final curve in curves) {
            // As many steps as can be seen, however deep the zoom.
            expect(curve.steps, lessThan(4000));
            for (var i = 0; i < curve.steps && !curve.chords; i++) {
              expect(
                (curve.sample(i + 1).point - curve.sample(i).point).distance,
                lessThanOrEqualTo(inkCurveStepPx + 1e-6),
              );
            }
          }
        }
      });

      test('$name: seen where the solid faces the viewer, hidden where it '
          'does not', () {
        final section = cut(Construction(), cone, plane, lean: lean);
        final solid = section.solid.shape! as DiscSolidShape;
        final frame = section.sheet.frame!;
        var seen = 0;
        var behind = 0;
        for (final (tilt, rotation) in [
          (math.pi / 3, -0.5),
          (math.pi / 3, 2.0),
          (1.45, 1.0),
          (2.0, -2.2),
        ]) {
          final camera = _camera(tilt: tilt, rotation: rotation, scale: 2);
          final view = camera.towardsViewer;
          final own = RoundHider(camera, solid, discSolidRegion(camera, solid));
          for (final arc in section.cut!.arcs) {
            for (final piece in arc.pieces) {
              for (var i = 1; i < 40; i++) {
                final p = frame.lift(piece.pointAt(i / 40));
                final facing = _facing(solid, p, view);
                if (solid is ConeShape && p.distanceTo(solid.far) < 0.01) {
                  continue; // a fiftieth of a pixel from the apex
                }
                if (facing.abs() < 0.03) {
                  continue; // the outline itself
                }
                facing > 0 ? seen++ : behind++;
                expect(
                  own.hides(
                    camera.spaceToScreen(p),
                    camera.depthOf(p),
                    hiddenDepthMargin * 300 + hiddenDepthFloor,
                  ),
                  facing < 0,
                  reason: 'at $p from $view',
                );
              }
            }
          }
        }
        if (section.cut!.arcs.isNotEmpty) {
          expect(seen, greaterThan(0));
          expect(behind, greaterThan(0));
        }
      });
    }

    test('the samples of a closed edge close, and an edge out of view is '
        'not walked', () {
      final section = cut(Construction(), false, sloped(0, 60, 0.5));
      List<InkCurve> curves(CanvasViewport camera) => curveInkOf(
        camera,
        section,
        box: camera.forObject(section).visibleWorldBox(_size, margin: 8),
        conicFlatnessPx: 0.5,
      )!;
      final whole = curves(_camera()).single;
      expect(whole.closed, isTrue);
      expect(
        (whole.sample(0).point - whole.sample(whole.steps).point).distance,
        lessThan(1e-9),
      );
      final far = curves(_camera(at: const Vec3(5000, 0, 0)));
      expect(far, isEmpty);
      final close = curves(_camera(scale: 300, at: const Vec3(60, 0, 90)));
      expect(close.every((curve) => !curve.closed), isTrue);
    });
  });

  group('the painter', () {
    test('strokes the closed outline and fills it, and nothing of the '
        'conic past the base', () {
      final c = buildRoundSections();
      final section = c.byId('parabola')! as RoundSection;
      final viewport = CanvasViewport(
        fittedViewport(c.objects, _size, rotation: -0.5, tilt: math.pi / 3)!,
      );
      final paths = _paint(c, viewport, {'parabola'});
      final points = [
        for (final p in section.cut!.outline(0.01))
          viewport.spaceToScreen(section.sheet.frame!.lift(p)),
      ];
      final bounds = points
          .map((p) => Rect.fromPoints(p, p))
          .reduce((a, b) => a.expandToInclude(b));
      final stroke = paths.strokes.single;
      final fill = paths.fills.single;
      expect(fill.alpha, closeTo(0.35, 1e-6));
      for (final drawn in [stroke.bounds, fill.path.getBounds()]) {
        expect((drawn.topLeft - bounds.topLeft).distance, lessThan(0.3));
        expect(
          (drawn.bottomRight - bounds.bottomRight).distance,
          lessThan(0.3),
        );
      }
    });

    test('a halo goes round the edges', () {
      final c = buildRoundSections();
      final viewport = CanvasViewport(
        fittedViewport(c.objects, _size, rotation: -0.5, tilt: math.pi / 3)!,
      );
      final paths = _paint(c, viewport, {'triangle'}, selected: {'triangle'});
      expect(paths.strokes, hasLength(2));
      expect(paths.strokes[0].length, closeTo(paths.strokes[1].length, 1e-3));
    });

    test('dashes an edge behind its own solid, and one behind another', () {
      final c = Construction();
      final section = cut(c, false, sloped(0, 60, 0.5));
      final alone = _paint(c, _camera(), {'s'});
      expect(alone.dimmed, isEmpty);
      final own = _paint(c, _camera(), {'s', 'k'});
      expect(own.dimmed, isNotEmpty);
      // A ball between the figure and the viewer.
      final view = _camera().towardsViewer;
      final middle = section.sheet.frame!.lift(section.cut!.centre);
      final at = middle + view * (300 / view.norm);
      final centre = FreePoint(
        id: 'bo',
        position: Vec2(at.x, at.y),
        height: at.z,
      );
      final on = FreePoint(
        id: 'br',
        position: Vec2(at.x + 20, at.y),
        height: at.z,
      );
      c
        ..add(centre)
        ..add(on)
        ..add(Sphere(id: 'ball', centre: centre, through: on));
      expect(_paint(c, _camera(), {'s'}).dimmed, isEmpty);
      // The ball is over the middle and touches no edge until it grows.
      c.moveFreePoint('br', Vec2(at.x + 65, at.y));
      expect(_paint(c, _camera(), {'s', 'ball'}).dimmed, isNotEmpty);
    });

    test('at the deepest zoom what is stroked is what can be seen', () {
      final c = Construction();
      final section = cut(c, false, sloped(0, 60, 0.5));
      ChangeAttributesCommand({'s': section.attributes.copyWith(dashPeriod: 8)})
          .apply(c);
      ChangeAttributesCommand({
        'k': section.solid.attributes.copyWith(colorArgb: 0xFF0000FF),
      }).apply(c);
      final arc = section.cut!.arcs.single;
      final at = section.sheet.frame!.lift(arc.pieces.first.shoulder);
      for (final shown in [
        {'s'},
        {'s', 'k'},
      ]) {
        final paths = _paint(
          c,
          _camera(scale: CanvasViewport.maxScale, at: at),
          shown,
        );
        final window = (Offset.zero & _size).inflate(2000);
        // The solid's own two lines are blue and not the question here.
        final strokes = paths.strokes
            .where((s) => s.length > 0 && s.color.b == 0)
            .toList();
        expect(strokes, isNotEmpty);
        for (final stroke in strokes) {
          expect(window.contains(stroke.bounds.topLeft), isTrue);
          expect(window.contains(stroke.bounds.bottomRight), isTrue);
        }
      }
    });
  });

  group('picking', () {
    test('in space: an edge takes a tap, the inside and the rest of the '
        'conic do not', () {
      final c = Construction();
      final section = cut(c, true, sloped(-20, 40, 2));
      final frame = section.sheet.frame!;
      final camera = _camera(
        scale: 4,
        rotation: 1.2,
        at: frame.lift(section.cut!.centre),
      );
      GeoObject? tap(Vec2 at) => const SpaceHitTester().hitTest(
        [section],
        camera,
        _size,
        camera.spaceToScreen(frame.lift(at)),
        8,
      );
      final arc = section.cut!.arcs.single;
      final chord = section.cut!.edges.whereType<CutChord>().single;
      expect(tap(arc.pieces.first.shoulder), same(section));
      expect(tap(chord.start.lerp(chord.end, 0.5)), same(section));
      expect(tap(section.cut!.centre), isNull);
      // The conic runs on below the base; the section does not.
      final on = section.ownParameter.pointAt(Complex(arc.from - 0.3));
      final past = Vec2(on.x.re, on.y.re);
      expect(ConicShape.of(section.conic!).distanceTo(past), lessThan(1e-6));
      expect(tap(past), isNull);
    });

    /// A cone lying down, its axis rising a little off the ground, cut by
    /// the base plane.
    (Construction, RoundSection) onTheGround() {
      final c = Construction();
      final wall = [
        FreePoint(id: 'w0', position: Vec2.zero),
        FreePoint(id: 'w1', position: const Vec2(0, 10)),
        FreePoint(id: 'w2', position: Vec2.zero, height: 10),
      ];
      final plane = ThreePointPlane(
        id: 'wall',
        point1: wall[0],
        point2: wall[1],
        point3: wall[2],
      );
      FreePoint onWall(String id, Vec3 at) =>
          FreePoint(id: id, position: plane.frame!.pull(at), plane: plane);
      final o = onWall('o', Vec3.zero);
      final r = onWall('r', const Vec3(0, 60, 0));
      final base = CircleCenterPoint(id: 'base', center: o, onCircle: r);
      final apex = FreePoint(id: 'a', position: const Vec2(150, 0), height: 15);
      final cone = Cone(id: 'k', base: base, apex: apex);
      final section = RoundSection(id: 's', solid: cone);
      for (final object in <GeoObject>[
        ...wall,
        plane,
        o,
        r,
        base,
        apex,
        cone,
        section,
      ]) {
        c.add(object);
      }
      return (c, section);
    }

    test('in the plan: the edges and not the inside', () {
      final (_, section) = onTheGround();
      expect(section.cut!.arcs, hasLength(1));
      expect(section.cut!.cutsBase, isTrue);
      const tester = CanvasHitTester();
      final arc = section.cut!.arcs.single;
      GeoObject? hit(Vec2 at) => tester.hitTest([section], at, 2);
      expect(hit(arc.pieces.first.pointAt(0.3)), same(section));
      expect(hit(const Vec2(0, 5)), same(section));
      expect(hit(section.cut!.centre), isNull);
      expect(hit(const Vec2(-20, 0)), isNull);
    });

    test('a band takes it when it holds all that is drawn, turned or '
        'not', () {
      final (_, section) = onTheGround();
      const tester = CanvasHitTester();
      for (final turn in const [0.0, 0.6]) {
        final axis = const Vec2(1, 0).rotated(turn);
        final across = const Vec2(0, 1).rotated(turn);
        final outline = section.cut!.outline(1e-6);
        double most(Vec2 d) => outline.map((p) => p.dot(d)).reduce(math.max);
        for (final slack in const [0.01, -0.01]) {
          final taken = tester.objectsContainedIn(
            [section],
            (p) =>
                p.dot(axis) <= most(axis) + slack &&
                p.dot(axis) >= -most(axis * -1) &&
                p.dot(across) <= most(across) + 0.01 &&
                p.dot(across) >= -most(across * -1) - 0.01 - 1e-9,
            cardinalAngle: turn,
          );
          // The lower side of the band is on the outline to rounding.
          if (slack < 0) {
            expect(taken, isEmpty);
          }
        }
        final generous = tester.objectsContainedIn(
          [section],
          (p) =>
              p.dot(axis) <= most(axis) + 0.01 &&
              p.dot(axis) >= -most(axis * -1) - 0.01 &&
              p.dot(across) <= most(across) + 0.01 &&
              p.dot(across) >= -most(across * -1) - 0.01,
          cardinalAngle: turn,
        );
        expect(generous, [section]);
      }
    });

    test('fit frames what is drawn, at any view angle', () {
      final (_, section) = onTheGround();
      for (final turn in const [0.0, 0.8]) {
        final box = visibleWorldBounds([section], rotation: turn)!;
        final turned = [
          for (final p in section.cut!.outline(1e-6)) p.rotated(turn),
        ];
        expect(
          box.min.x,
          closeTo(turned.map((p) => p.x).reduce(math.min), 1e-4),
        );
        expect(
          box.max.x,
          closeTo(turned.map((p) => p.x).reduce(math.max), 1e-4),
        );
        expect(
          box.min.y,
          closeTo(turned.map((p) => p.y).reduce(math.min), 1e-4),
        );
        expect(
          box.max.y,
          closeTo(turned.map((p) => p.y).reduce(math.max), 1e-4),
        );
      }
    });
  });

  test('a plane\'s patch reaches round its sections, and no farther than '
      'they do', () {
    final c = Construction();
    final section = cut(c, true, upright(20));
    final plane = section.plane!;
    final corners = planePatch(plane, [section], minHalfExtent: 0)!;
    final frame = plane.frame!;
    final loop = [for (final p in corners) frame.pull(p)];
    final centre = loop.reduce((a, b) => a + b) / 4;
    for (final p in section.cut!.outline(0.01)) {
      for (var i = 0; i < 4; i++) {
        final a = loop[i];
        final along = loop[(i + 1) % 4] - a;
        expect(
          along.cross(p - a).sign,
          along.cross(centre - a).sign,
          reason: '$p is outside',
        );
      }
    }
    final size = corners[0].distanceTo(corners[2]);
    // Cut from the cone 120 high and 120 across, with its padding.
    expect(size, lessThan(120 * math.sqrt2 * 1.8));
  });

  test('the name hangs inside', () {
    for (final (cone, plane, lean) in figures.values) {
      final section = cut(Construction(), cone, plane, lean: lean);
      final at = section.sheet.frame!.lift(labelAnchor(section));
      expect(section.solid.shape!.contains(at), isTrue);
    }
  });

  test('the ink a label is laid out around is the edges', () {
    final section = cut(Construction(), true, sloped(-20, 40, 2));
    final camera = _camera();
    final ink = screenInkOf([section], camera, _size, section);
    expect(ink.fill, isNull);
    expect(ink.segments.first.$1, ink.segments.last.$2);
    final outline = roundSectionOutline(
      section.cut!,
      camera.forObject(section).flat,
    );
    expect(ink.segments, hasLength(outline.length));
  });
}

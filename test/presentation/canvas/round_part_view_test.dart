// Intent 021, stage C: a part of a round solid is drawn, picked, fitted
// and hides as the convex solid it is.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/curve_ink.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hiders.dart';
import 'package:regula/presentation/canvas/round_outline.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';

import '../../kitchen_sink.dart';

const _size = Size(900, 600);

class _Recorder implements Canvas {
  final List<Rect> strokes = [];
  final List<Rect> fills = [];
  int lines = 0;

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => lines++;

  @override
  void drawPath(Path path, Paint paint) {
    (paint.style == PaintingStyle.stroke ? strokes : fills).add(
      path.getBounds(),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// How far [p] is outside the convex polygon [hull]; 0 inside.
double _outside(List<Offset> hull, Offset p) {
  // The orientation of the hull, by its area.
  var twice = 0.0;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i];
    final b = hull[(i + 1) % hull.length];
    twice += a.dx * b.dy - b.dx * a.dy;
  }
  var worst = 0.0;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i];
    final b = hull[(i + 1) % hull.length];
    final edge = b - a;
    if (edge.distance == 0) {
      continue;
    }
    final cross = edge.dx * (p.dy - a.dy) - edge.dy * (p.dx - a.dx);
    worst = math.max(worst, -cross * twice.sign / edge.distance);
  }
  return worst;
}

double _area(List<Offset> hull) {
  var twice = 0.0;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i];
    final b = hull[(i + 1) % hull.length];
    twice += a.dx * b.dy - b.dx * a.dy;
  }
  return twice.abs() / 2;
}

void main() {
  late Construction c;

  CanvasViewport camera({double tilt = math.pi / 3, double rotation = 0.4}) =>
      CanvasViewport(
        fittedViewport(c.objects, _size, rotation: rotation, tilt: tilt)!,
      );

  RoundPart part(String id) => c.byId(id)! as RoundPart;

  setUp(() => c = buildRoundParts());

  const views = [
    (tilt: math.pi / 3, rotation: 0.4),
    (tilt: 0.0, rotation: 0.0),
    (tilt: 1.2, rotation: -2.1),
    (tilt: math.pi / 2, rotation: 1.0),
    (tilt: 2.2, rotation: 0.3),
  ];

  /// Points of [shape]: all over its solid, kept where the part has
  /// them.
  List<Vec3> pointsOf(CutRoundShape shape, math.Random random) {
    final box = roundPartExtents(shape);
    final low = box.reduce(
      (a, b) =>
          Vec3(math.min(a.x, b.x), math.min(a.y, b.y), math.min(a.z, b.z)),
    );
    final high = box.reduce(
      (a, b) =>
          Vec3(math.max(a.x, b.x), math.max(a.y, b.y), math.max(a.z, b.z)),
    );
    final points = <Vec3>[];
    var tries = 0;
    while (points.length < 300 && tries++ < 200000) {
      final p = Vec3(
        low.x + (high.x - low.x) * random.nextDouble(),
        low.y + (high.y - low.y) * random.nextDouble(),
        low.z + (high.z - low.z) * random.nextDouble(),
      );
      if (shape.contains(p)) {
        points.add(p);
      }
    }
    expect(points, hasLength(300));
    return points;
  }

  test('the region holds every point of the part, in every view, and is '
      'a part of the whole solid\'s', () {
    final random = math.Random(11);
    for (final p in c.objects.whereType<RoundPart>()) {
      final shape = p.shape!;
      final points = pointsOf(shape, random);
      for (final view in views) {
        final viewport = camera(tilt: view.tilt, rotation: view.rotation);
        final picture = roundPartPicture(viewport, shape);
        expect(picture.region.length, greaterThanOrEqualTo(3));
        for (final point in points) {
          expect(
            _outside(picture.region, viewport.spaceToScreen(point)),
            lessThan(1),
            reason: '${p.id} at $view: $point',
          );
        }
        final whole = switch (shape.whole) {
          final SphereShape s =>
            math.pi * math.pow(sphereOutline(viewport, s).radius, 2),
          final DiscSolidShape s => _area(discSolidRegion(viewport, s)),
        };
        expect(_area(picture.region), lessThan(whole + 1), reason: p.id);
      }
    }
  });

  test('the extents bound the part and are points of it', () {
    final random = math.Random(12);
    for (final p in c.objects.whereType<RoundPart>()) {
      final shape = p.shape!;
      final extents = roundPartExtents(shape);
      expect(extents, isNotEmpty);
      for (final at in extents) {
        expect(shape.heightOf(at), greaterThan(-1e-6), reason: p.id);
      }
      for (final axis in const [Vec3.unitX, Vec3.unitY, Vec3.unitZ]) {
        final reach = extents.map((e) => e.dot(axis));
        final low = reach.reduce(math.min);
        final high = reach.reduce(math.max);
        for (final point in pointsOf(shape, random)) {
          // The rims are sampled: a point may be past the box by the
          // sagitta of one step, and no more.
          expect(point.dot(axis), greaterThan(low - 1.5), reason: p.id);
          expect(point.dot(axis), lessThan(high + 1.5), reason: p.id);
        }
      }
    }
    // A cap is bounded by itself and not by a ball: the hidden sphere
    // is no part of the figure's reach.
    expect(visibleBalls(c.objects), isEmpty);
    expect(roundSolidExtents(c.objects), isNotEmpty);
  });

  test('a frustum strokes its base, its two sides up to the cut, and the '
      'cut; a tip its two sides and the cut', () {
    final viewport = camera();
    final frustum = roundPartPicture(viewport, part('frustum').shape!);
    expect(frustum.strokes, hasLength(4));
    final closed = frustum.strokes.where((s) => s.first == s.last).toList();
    expect(closed, hasLength(2));
    expect(closed[0].every((p) => p.z.abs() < 1e-9), isTrue);
    expect(closed[1].every((p) => (p.z - 80).abs() < 1e-6), isTrue);
    final sides = frustum.strokes.where((s) => s.length == 2).toList();
    expect(sides, hasLength(2));
    for (final side in sides) {
      expect(side.first.z, closeTo(0, 1e-9));
      expect(side.last.z, closeTo(80, 1e-9));
    }
    expect(frustum.faces.map((f) => f.face), [0, 1]);

    final tip = roundPartPicture(viewport, part('tip').shape!);
    expect(tip.strokes, hasLength(3));
    for (final stroke in tip.strokes) {
      expect(stroke.every((p) => p.z > 80 - 1e-6), isTrue);
    }
    for (final side in tip.strokes.where((s) => s.length == 2)) {
      expect(side.first.z, closeTo(80, 1e-9));
      expect(side.last.z, closeTo(160, 1e-9));
    }
    expect(tip.faces.map((f) => f.face), [1]);
  });

  test('a cap strokes what it keeps of the sphere\'s outline and the '
      'circle of the cut; from straight above only the circle', () {
    final cap = part('cap').shape!;
    final sphere = cap.whole as SphereShape;
    final oblique = roundPartPicture(camera(), cap);
    expect(oblique.strokes, hasLength(2));
    final outline = oblique.strokes[0];
    expect(outline.first == outline.last, isFalse);
    for (final p in outline) {
      expect(p.distanceTo(sphere.centre), closeTo(sphere.radius, 1e-9));
      expect(cap.heightOf(p), greaterThan(-1e-9));
    }
    expect(cap.heightOf(outline.first), closeTo(0, 1e-9));
    expect(cap.heightOf(outline.last), closeTo(0, 1e-9));
    final circle = oblique.strokes[1];
    expect(circle.first, circle.last);
    for (final p in circle) {
      expect(cap.heightOf(p), closeTo(0, 1e-9));
      expect(p.distanceTo(sphere.centre), closeTo(sphere.radius, 1e-9));
    }
    expect(oblique.faces.single.face, 0);

    final above = camera(tilt: 0, rotation: 0);
    final top = roundPartPicture(above, cap);
    expect(top.strokes, hasLength(1));
    // Its region is the disc of the cut: radius 80·sin(acos(½)).
    final radius = math.sqrt(80 * 80 - 40 * 40) * above.state.scale;
    expect(
      _area(top.region),
      closeTo(math.pi * radius * radius, 0.01 * radius * radius),
    );
    // The rest, from above, is the whole outline and the cut inside it.
    final rest = roundPartPicture(above, part('rest').shape!);
    expect(rest.strokes, hasLength(2));
    expect(rest.strokes[0].first, rest.strokes[0].last);
  });

  test('a wedge and a stump: the faces each keeps, by the cylinder\'s '
      'numbers, the cut after them', () {
    final viewport = camera();
    final wedge = roundPartPicture(viewport, part('wedge').shape!);
    final stump = roundPartPicture(viewport, part('stump').shape!);
    expect(wedge.faces.map((f) => f.face), [1, 2]);
    expect(stump.faces.map((f) => f.face), [0, 1, 2]);
    // The far rim is shared out between them.
    double far(RoundPartPicture picture) {
      final loop = picture.faces.firstWhere((f) => f.face == 1).loop;
      var twice = Vec3.zero;
      for (var i = 0; i < loop.length; i++) {
        twice += loop[i].cross(loop[(i + 1) % loop.length]);
      }
      return twice.norm / 2;
    }

    expect(far(wedge) + far(stump), closeTo(math.pi * 3600, 40));
  });

  test('its ink: the strokes, the region, and its faces by number', () {
    final viewport = camera();
    final frustum = part('frustum');
    final ink = screenInkOf(c.objects, viewport, _size, frustum);
    expect(ink.fill, isNotNull);
    expect(ink.faces, hasLength(2));
    expect(ink.faceIds, [0, 1]);
    expect(ink.segments, isNotEmpty);
    // Seen from above: the cut is on top, and is the face under a tap
    // on its middle. The base is under the solid and is not.
    final cut = viewport.spaceToScreen(frustum.faceAnchor(1)!);
    expect(ink.faceAt(cut), 1);
    expect(ink.distanceTo(cut), 0);
    expect(ink.distanceTo(const Offset(2, 2)), greaterThan(50));
    // The tip, from above: its cut is underneath, behind its side.
    final tip = part('tip');
    final tipInk = screenInkOf(c.objects, viewport, _size, tip);
    expect(tipInk.faceIds, [1]);
    expect(tipInk.faceAt(viewport.spaceToScreen(tip.spaceCentre!)), isNull);
    expect(tipInk.distanceTo(viewport.spaceToScreen(tip.spaceCentre!)), 0);
    // From below it is the other way round.
    final under = camera(tilt: 2.2);
    final below = screenInkOf(c.objects, under, _size, tip);
    expect(below.faceAt(under.spaceToScreen(tip.faceAnchor(1)!)), 1);
  });

  test('the point of a round solid under a tap is where the view enters '
      'it: on the sphere for the cap, on the cut for what is under it', () {
    final viewport = camera();
    final cap = part('cap');
    final rest = part('rest');
    final sphere = cap.shape!.whole as SphereShape;
    // Through the middle of the cut.
    final pole = viewport.spaceToScreen(cap.faceAnchor(0)!);
    final on = surfacePointUnder(c.objects, viewport, _size, cap, pole)!;
    expect(on.distanceTo(sphere.centre), closeTo(sphere.radius, 1e-6));
    expect(cap.shape!.heightOf(on), greaterThan(0));
    final under = surfacePointUnder(c.objects, viewport, _size, rest, pole)!;
    expect(under.distanceTo(cap.faceAnchor(0)!), lessThan(1e-6));
    // The whole sphere, hidden or not, answers too; and a miss is null.
    final whole = surfacePointUnder(
      c.objects,
      viewport,
      _size,
      c.byId('sphere')! as GeoSolid,
      pole,
    )!;
    expect(whole.distanceTo(on), lessThan(1e-6));
    expect(
      surfacePointUnder(c.objects, viewport, _size, cap, const Offset(3, 3)),
      isNull,
    );
  });

  test('it hides as one convex thing: what is behind it, and not what is '
      'in front or beside', () {
    final viewport = camera();
    final hiders = hidersOf(c.objects, viewport, _size);
    // Six parts; the solids they were cut from are hidden and hide
    // nothing.
    expect(hiders.all.whereType<RoundHider>(), hasLength(6));
    for (final p in c.objects.whereType<RoundPart>()) {
      // A part is not exempt from itself, as a whole solid is: it
      // hides the far side of its own rims.
      expect(hiders.own[p.id], isNull);
      final hider = hiders.all.whereType<RoundHider>().singleWhere(
        (h) => h.shape == p.shape,
      );
      final centre = p.spaceCentre!;
      final at = viewport.spaceToScreen(centre);
      final depth = viewport.depthOf(centre);
      expect(hider.hides(at, depth - 500, hiders.margin), isTrue);
      expect(hider.hides(at, depth + 500, hiders.margin), isFalse);
      expect(hider.inFrontOf(at, depth), greaterThan(0));
      expect(hider.hides(const Offset(2, 2), depth - 500, 0), isFalse);
    }
  });

  test('its curved ink for the hidden pass is its strokes', () {
    final viewport = camera();
    for (final p in c.objects.whereType<RoundPart>()) {
      final picture = roundPartPicture(viewport, p.shape!);
      final curves = curveInkOf(
        viewport,
        p,
        box: (min: const Vec2(-1e4, -1e4), max: const Vec2(1e4, 1e4)),
        conicFlatnessPx: 0.25,
      )!;
      expect(curves, hasLength(picture.strokes.length));
      for (final (i, curve) in curves.indexed) {
        final stroke = picture.strokes[i];
        expect(curve.closed, stroke.length > 2 && stroke.first == stroke.last);
        expect(curve.at(0).point, viewport.spaceToScreen(stroke.first));
        expect(curve.at(0).depth, viewport.depthOf(stroke.first));
      }
    }
  });

  test('painted: each part tinted and stroked; a part that is nothing '
      'paints nothing', () {
    final viewport = camera();
    _Recorder paint() {
      final recorder = _Recorder();
      GeometryPainter(
        construction: c,
        viewport: viewport,
        revision: 0,
        defaultColor: const Color(0xFF000000),
        selectionColor: const Color(0xFF0000FF),
        selectedIds: const {},
        highlightedIds: const {},
      ).paint(recorder, _size);
      return recorder;
    }

    Rect boundsOf(String id) {
      final region = roundPartPicture(viewport, part(id).shape!).region;
      return region
          .map((p) => Rect.fromPoints(p, p))
          .reduce((a, b) => a.expandToInclude(b));
    }

    bool has(List<Rect> among, Rect bounds) => among.any(
      (r) =>
          (r.left - bounds.left).abs() < 0.5 &&
          (r.right - bounds.right).abs() < 0.5 &&
          (r.top - bounds.top).abs() < 0.5 &&
          (r.bottom - bounds.bottom).abs() < 0.5,
    );

    final all = paint();
    for (final p in c.objects.whereType<RoundPart>()) {
      expect(has(all.fills, boundsOf(p.id)), isTrue, reason: p.id);
    }
    final tip = boundsOf('tip');
    // The plane lifted over the apex: no tip.
    for (var i = 0; i < 3; i++) {
      c.setFreePointHeight('level$i', 400);
    }
    expect(part('tip').isDefined, isFalse);
    final none = paint();
    expect(has(none.fills, tip), isFalse);
    expect(none.fills.length, lessThan(all.fills.length));
  });
}

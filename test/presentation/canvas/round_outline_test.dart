// Intent 004, milestone 5, stage C: the outline of a cone and of a
// cylinder — where the view grazes them — and the region they cover.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/round_outline.dart';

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

/// The distance from [p] to the line through [a] and [b].
double _off(Offset p, Offset a, Offset b) {
  final along = b - a;
  final from = p - a;
  return (along.dx * from.dy - along.dy * from.dx).abs() / along.distance;
}

void main() {
  const cylinder = CylinderShape(
    Vec3(20, -10, 0),
    Vec3.unitX,
    Vec3.unitY,
    60,
    Vec3(0, 0, 150),
  );
  const cone = ConeShape(
    Vec3(20, -10, 0),
    Vec3.unitX,
    Vec3.unitY,
    60,
    Vec3(0, 0, 150),
  );

  test('the view direction is a unit step of depth', () {
    for (final (tilt, rotation) in [(0.0, 0.0), (1.0, -0.5), (2.2, 2.0)]) {
      final camera = _camera(tilt: tilt, rotation: rotation);
      final view = camera.towardsViewer;
      expect(view.norm, closeTo(1, 1e-12));
      const p = Vec3(3, -7, 11);
      expect(camera.depthOf(p + view) - camera.depthOf(p), closeTo(1, 1e-12));
      // And a step along it does not move the picture.
      expect(
        (camera.spaceToScreen(p + view * 40) - camera.spaceToScreen(p))
            .distance,
        lessThan(1e-9),
      );
    }
  });

  group('a cylinder', () {
    test('has two generators, opposite on the rim, each tangent on the '
        'screen to both ends', () {
      for (final (tilt, rotation) in [(1.0, -0.5), (0.4, 2.0), (2.0, 1.0)]) {
        final camera = _camera(tilt: tilt, rotation: rotation);
        final angles = grazingAngles(cylinder, camera.towardsViewer)!;
        expect(
          (angles.$1 - angles.$2).abs(),
          closeTo(math.pi, 1e-12),
          reason: 'tilt $tilt',
        );
        final generators = outlineGenerators(cylinder, camera.towardsViewer);
        expect(generators, hasLength(2));
        for (final (from, to) in generators) {
          expect((to - from - cylinder.rise).norm, lessThan(1e-9));
          final a = camera.spaceToScreen(from);
          final b = camera.spaceToScreen(to);
          // No point of either rim is across the generator's line: all
          // are on one side of it, and one touches.
          for (final far in [false, true]) {
            final sides = <double>[];
            for (final p in rimPoints(cylinder, far: far, samples: 720)) {
              final s = camera.spaceToScreen(p);
              final along = b - a;
              final off = s - a;
              sides.add(along.dx * off.dy - along.dy * off.dx);
            }
            final least = sides.reduce(math.min);
            final most = sides.reduce(math.max);
            expect(
              least > -1e-2 * along(a, b) || most < 1e-2 * along(a, b),
              isTrue,
              reason: 'tilt $tilt: the rim crosses the generator',
            );
          }
        }
      }
    });

    test('seen along its axis it has none', () {
      expect(
        outlineGenerators(cylinder, _camera(tilt: 0).towardsViewer),
        isEmpty,
      );
      expect(grazingAngles(cylinder, Vec3.unitZ), isNull);
      // A hair off the axis it has two, a hair long on the screen.
      final nearly = _camera(tilt: 1e-6);
      final generators = outlineGenerators(cylinder, nearly.towardsViewer);
      expect(generators, hasLength(2));
      final (from, to) = generators.first;
      expect(
        (nearly.spaceToScreen(to) - nearly.spaceToScreen(from)).distance,
        lessThan(1e-3),
      );
    });

    test('oblique: the generators run along the rise', () {
      const leaning = CylinderShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        50,
        Vec3(80, 30, 120),
      );
      final camera = _camera();
      for (final (from, to) in outlineGenerators(
        leaning,
        camera.towardsViewer,
      )) {
        expect((to - from - leaning.rise).norm, lessThan(1e-9));
        expect((from - leaning.centre).norm, closeTo(50, 1e-9));
      }
    });
  });

  group('a cone', () {
    test('has two generators through the apex, each tangent on the screen '
        'to the base', () {
      for (final (tilt, rotation) in [(1.2, -0.5), (1.0, 2.0), (2.0, 1.0)]) {
        final camera = _camera(tilt: tilt, rotation: rotation);
        final generators = outlineGenerators(cone, camera.towardsViewer);
        expect(generators, hasLength(2), reason: 'tilt $tilt');
        for (final (from, to) in generators) {
          expect(to, cone.apex);
          final a = camera.spaceToScreen(from);
          final b = camera.spaceToScreen(to);
          var least = double.infinity;
          var most = double.negativeInfinity;
          for (final p in rimPoints(cone, samples: 720)) {
            final s = camera.spaceToScreen(p);
            final side = (b - a).dx * (s - a).dy - (b - a).dy * (s - a).dx;
            least = math.min(least, side);
            most = math.max(most, side);
          }
          expect(
            least > -1e-2 * along(a, b) || most < 1e-2 * along(a, b),
            isTrue,
            reason: 'tilt $tilt: the base crosses the generator',
          );
        }
      }
    });

    test('with its apex seen inside its base it has none', () {
      // From nearly above, the apex of a squat cone is over the base.
      const squat = ConeShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        100,
        Vec3(0, 0, 30),
      );
      expect(
        outlineGenerators(squat, _camera(tilt: 0.3).towardsViewer),
        isEmpty,
      );
      expect(
        outlineGenerators(squat, _camera(tilt: 1.4).towardsViewer),
        hasLength(2),
      );
      // Straight down the axis of any cone.
      expect(outlineGenerators(cone, Vec3.unitZ), isEmpty);
    });

    test('the two appear together, as the apex leaves the base\'s '
        'picture', () {
      const squat = ConeShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        100,
        Vec3(0, 0, 30),
      );
      // The apex is on the base's ellipse when tan(tilt) = r / h.
      final edge = math.atan(100 / 30);
      expect(
        outlineGenerators(squat, _camera(tilt: edge - 1e-6).towardsViewer),
        isEmpty,
      );
      final just = outlineGenerators(
        squat,
        _camera(tilt: edge + 1e-6).towardsViewer,
      );
      expect(just, hasLength(2));
      // Together: they start from nearly the same point of the rim.
      expect((just[0].$1 - just[1].$1).norm, lessThan(1));
    });
  });

  test('random solids and views: at each grazing point the surface is '
      'edge-on', () {
    final random = math.Random(21);
    double next(double scale) => (random.nextDouble() * 2 - 1) * scale;
    var checked = 0;
    for (var n = 0; n < 2000; n++) {
      final normal = Vec3(next(1), next(1), next(1)).normalizedOrNull;
      final seed = Vec3(next(1), next(1), next(1));
      final u = normal == null
          ? null
          : (seed - normal * seed.dot(normal)).normalizedOrNull;
      final view = Vec3(next(1), next(1), next(1)).normalizedOrNull;
      if (normal == null || u == null || view == null) {
        continue;
      }
      final v = normal.cross(u);
      final centre = Vec3(next(50), next(50), next(50));
      final radius = 1 + random.nextDouble() * 30;
      final rise = normal * next(60) + u * next(40) + v * next(40);
      final shape = n.isEven
          ? ConeShape(centre, u, v, radius, rise) as DiscSolidShape
          : CylinderShape(centre, u, v, radius, rise);
      final angles = grazingAngles(shape, view);
      if (angles == null) {
        continue;
      }
      for (final angle in [angles.$1, angles.$2]) {
        // The surface there is spanned by the rim's tangent and the
        // generator; its normal is square to the view.
        final tangent = u * -math.sin(angle) + v * math.cos(angle);
        final generator = shape is ConeShape
            ? shape.far - shape.rim(angle)
            : shape.rise;
        final across = tangent.cross(generator);
        if (across.norm < 1e-9) {
          continue;
        }
        expect(
          (across.dot(view) / across.norm).abs(),
          lessThan(1e-9),
          reason: 'case $n',
        );
        checked++;
      }
    }
    expect(checked, greaterThan(2000));
  });

  group('a sphere\'s equator (intent 035)', () {
    const sphere = SphereShape(Vec3(30, -20, 40), 100);

    test('is the great circle level with the centre, once round', () {
      final equator = roundEquator(_camera(), sphere)!;
      expect(equator.closed, isTrue);
      expect(equator.lengthPx, closeTo(2 * math.pi * 100, 1e-9));
      for (var i = 0; i <= 64; i++) {
        final p = equator.at(i / 64);
        expect((p - sphere.centre).norm, closeTo(100, 1e-9));
        expect(p.z, closeTo(sphere.centre.z, 1e-9));
      }
      final quarter = equator.at(0.25) - sphere.centre;
      final start = equator.at(0) - sphere.centre;
      expect(quarter.dot(start), closeTo(0, 1e-9));
      expect((equator.at(1) - equator.at(0)).norm, closeTo(0, 1e-9));
    });

    test('has none in plan, nor where it would lie on the outline', () {
      expect(roundEquator(_camera(tilt: 0), sphere), isNull);
      // The gap is the radius in pixels times 1 − |cos tilt|.
      final tilt = math.acos(1 - 0.5 * equatorGapPx / 100);
      expect(roundEquator(_camera(tilt: tilt), sphere), isNull);
      expect(
        roundEquator(
          _camera(tilt: math.acos(1 - 2 * equatorGapPx / 100)),
          sphere,
        ),
        isNotNull,
      );
      // From below it is as from above.
      expect(roundEquator(_camera(tilt: math.pi - tilt), sphere), isNull);
      expect(roundEquator(_camera(tilt: 2.2), sphere), isNotNull);
    });

    test('has none for a sphere too large to walk, and none for a cone or '
        'a cylinder', () {
      expect(roundEquator(_camera(scale: 30), sphere), isNull);
      expect(
        roundEquator(
          _camera(),
          const CylinderShape(
            Vec3.zero,
            Vec3.unitX,
            Vec3.unitY,
            50,
            Vec3(0, 0, 80),
          ),
        ),
        isNull,
      );
    });

    test('a part keeps the stretch on its side of the plane', () {
      // The upper cap from 40 over the centre: the equator is under it.
      expect(
        roundEquator(
          _camera(),
          const CutRoundShape(sphere, Vec3(30, -20, 80), Vec3.unitZ),
        ),
        isNull,
      );
      // The part over a plane under the centre keeps it whole.
      final whole = roundEquator(
        _camera(),
        const CutRoundShape(sphere, Vec3(30, -20, 0), Vec3.unitZ),
      )!;
      expect(whole.closed, isTrue);
      // An upright plane through x = 80 keeps the side where x is less:
      // the arc between the two points where the equator meets it.
      const part = CutRoundShape(sphere, Vec3(80, 0, 0), Vec3(-1, 0, 0));
      final arc = roundEquator(_camera(), part)!;
      expect(arc.closed, isFalse);
      for (final end in [arc.at(0), arc.at(1)]) {
        expect(end.x, closeTo(80, 1e-9));
        expect((end - sphere.centre).norm, closeTo(100, 1e-9));
      }
      for (var i = 0; i <= 32; i++) {
        final p = arc.at(i / 32);
        expect(part.heightOf(p), greaterThan(-1e-9));
        expect(p.z, closeTo(sphere.centre.z, 1e-9));
      }
      // Two thirds of the turn: the plane is half a radius from the
      // centre.
      expect(arc.lengthPx, closeTo(2 * math.pi * 100 * 2 / 3, 1e-6));
    });
  });

  group('the region', () {
    test('a convex hull keeps the corners and drops what is inside', () {
      final hull = convexHull(const [
        Offset(0, 0),
        Offset(10, 0),
        Offset(5, 2),
        Offset(10, 10),
        Offset(0, 10),
        Offset(5, 5),
        Offset(5, 0),
      ]);
      expect(hull.toSet(), {
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(10, 10),
        const Offset(0, 10),
      });
      expect(hull, hasLength(4));
      expect(convexHull(const [Offset(1, 1), Offset(2, 2)]), hasLength(2));
    });

    test('a cylinder\'s holds both rims, and its generators are its '
        'straight sides', () {
      final camera = _camera();
      final region = discSolidRegion(camera, cylinder);
      final box = region.fold<Rect>(
        Rect.fromPoints(region.first, region.first),
        (b, p) => b.expandToInclude(Rect.fromPoints(p, p)),
      );
      for (final far in [false, true]) {
        for (final p in rimPoints(cylinder, far: far)) {
          expect(box.inflate(1e-9).contains(camera.spaceToScreen(p)), isTrue);
        }
      }
      // Each generator's two ends are within a sample's sag of the
      // hull.
      for (final (from, to) in outlineGenerators(
        cylinder,
        camera.towardsViewer,
      )) {
        for (final end in [from, to]) {
          final s = camera.spaceToScreen(end);
          var nearest = double.infinity;
          for (var i = 0; i < region.length; i++) {
            nearest = math.min(
              nearest,
              _off(s, region[i], region[(i + 1) % region.length]),
            );
          }
          expect(nearest, lessThan(0.2));
        }
      }
    });

    test('a cone\'s has its apex for a corner when the apex is outside '
        'the base, and is the base alone when inside', () {
      final camera = _camera(tilt: 1.2);
      final apex = camera.spaceToScreen(cone.apex);
      expect(discSolidRegion(camera, cone), contains(apex));
      const squat = ConeShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        100,
        Vec3(0, 0, 30),
      );
      final above = _camera(tilt: 0.3);
      final region = discSolidRegion(above, squat);
      expect(region, isNot(contains(above.spaceToScreen(squat.apex))));
      expect(region, hasLength(discRimSamples));
    });
  });

  group('the view ray through a point of the screen', () {
    test('enters and leaves a cylinder at its surface', () {
      final camera = _camera();
      // Through the middle of the axis.
      final through = cylinder.centre + cylinder.rise * 0.5;
      final span = roundSpanUnder(
        camera,
        cylinder,
        camera.spaceToScreen(through),
      )!;
      final middle = camera.depthOf(through);
      // Symmetric about the axis, and a chord of the section seen at
      // the tilt: r / sin(tilt) each way.
      expect(span.near - middle, closeTo(60 / math.sin(math.pi / 3), 1e-9));
      expect(middle - span.far, closeTo(60 / math.sin(math.pi / 3), 1e-9));
      expect(
        roundSpanUnder(camera, cylinder, const Offset(-500, -500)),
        isNull,
      );
    });

    test('the hider: a rim point is seen on the near side and hidden on '
        'the far side; a point inside is seen (intent 034)', () {
      final camera = _camera();
      final hider = RoundHider(
        camera,
        cylinder,
        discSolidRegion(camera, cylinder),
      );
      const margin = 1e-4;
      var near = 0;
      var far = 0;
      for (final p in rimPoints(cylinder, samples: 360)) {
        final lead =
            (p - cylinder.centre).dot(camera.towardsViewer) / cylinder.radius;
        // Clear of the two grazing points.
        if (lead.abs() < 0.05) {
          continue;
        }
        final hidden = hider.hides(
          camera.spaceToScreen(p),
          camera.depthOf(p),
          margin,
        );
        expect(hidden, lead < 0, reason: 'lead $lead');
        lead < 0 ? far++ : near++;
      }
      expect(near, greaterThan(100));
      expect(far, greaterThan(100));
      final inside = cylinder.centre + cylinder.rise * 0.5;
      expect(
        hider.hides(
          camera.spaceToScreen(inside),
          camera.depthOf(inside),
          margin,
        ),
        isFalse,
      );
      // Along the view through that point: hidden behind the solid and
      // where the ray goes in, seen from there on.
      final span = roundSpanUnder(
        camera,
        cylinder,
        camera.spaceToScreen(inside),
      )!;
      final at = camera.spaceToScreen(inside);
      expect(hider.hides(at, span.far - 5, margin), isTrue);
      expect(hider.hides(at, span.far, margin), isTrue);
      expect(hider.hides(at, span.far + 2 * margin, margin), isFalse);
      expect(hider.hides(at, span.near, margin), isFalse);
      expect(hider.hides(at, span.near + 5, margin), isFalse);
      // Ink in the base, seen from above, is on the far surface.
      final inBase = cylinder.centre + const Vec3(10, 15, 0);
      expect(
        hider.hides(
          camera.spaceToScreen(inBase),
          camera.depthOf(inBase),
          margin,
        ),
        isTrue,
      );
      // The far end's rim, seen from above, is all on the near side.
      for (final p in rimPoints(cylinder, far: true, samples: 90)) {
        expect(
          hider.hides(camera.spaceToScreen(p), camera.depthOf(p), margin),
          isFalse,
        );
      }
    });

    test('a cone\'s base: hidden over its far half from above, and not '
        'at all from below', () {
      const margin = 1e-4;
      for (final (tilt, fromAbove) in [(1.0, true), (2.2, false)]) {
        final camera = _camera(tilt: tilt);
        final hider = RoundHider(camera, cone, discSolidRegion(camera, cone));
        var hiddenCount = 0;
        for (final p in rimPoints(cone, samples: 360)) {
          if (hider.hides(camera.spaceToScreen(p), camera.depthOf(p), margin)) {
            hiddenCount++;
          }
        }
        if (fromAbove) {
          expect(hiddenCount, inInclusiveRange(100, 260));
        } else {
          expect(hiddenCount, 0);
        }
      }
    });

    test('random strokes through a cone and a cylinder: the intervals '
        'are the predicate, to a pixel', () {
      final random = math.Random(31);
      const margin = 1e-4;
      var checked = 0;
      var hiddenSomewhere = 0;
      for (var n = 0; n < 400; n++) {
        final camera = _camera(
          tilt: 0.2 + random.nextDouble() * 2.6,
          rotation: random.nextDouble() * 6,
        );
        final shape = n.isEven ? cone as DiscSolidShape : cylinder;
        final hider = RoundHider(camera, shape, discSolidRegion(camera, shape));
        Vec3 somewhere() => Vec3(
          20 + (random.nextDouble() * 2 - 1) * 150,
          -10 + (random.nextDouble() * 2 - 1) * 150,
          75 + (random.nextDouble() * 2 - 1) * 150,
        );
        final p = somewhere();
        final q = somewhere();
        final a = camera.spaceToScreen(p);
        final b = camera.spaceToScreen(q);
        final da = camera.depthOf(p);
        final db = camera.depthOf(q);
        final got = hiddenBehind(a, b, da, db, [hider], margin: margin);
        if (got.isNotEmpty) {
          hiddenSomewhere++;
        }
        final length = (b - a).distance;
        if (length < 5) {
          continue;
        }
        final pixel = 1 / length;
        for (var i = 0; i <= 300; i++) {
          final t = i / 300;
          if (got.any(
            (run) => (t - run.$1).abs() < pixel || (t - run.$2).abs() < pixel,
          )) {
            continue;
          }
          final brute = hider.hides(
            Offset.lerp(a, b, t)!,
            da + (db - da) * t,
            margin,
          );
          // A hidden stretch shorter than two pixels is between two
          // cuts the test cannot stand clear of.
          final said = got.any((run) => t > run.$1 && t < run.$2);
          if (said != brute) {
            // Allowed only within a pixel of the outline polygon.
            fail('case $n at $t: said $said, is $brute; runs $got');
          }
          checked++;
        }
      }
      expect(checked, greaterThan(80000));
      expect(hiddenSomewhere, greaterThan(150));
    });
  });
}

double along(Offset a, Offset b) => (b - a).distance * 60;

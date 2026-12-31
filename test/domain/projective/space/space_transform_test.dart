// Intent 026: the similarities of space a figure is transformed by.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/plane_frame.dart';
import 'package:regula/domain/projective/space/space_transform.dart';

void main() {
  void close(Vec3 actual, Vec3 expected, [double eps = 1e-12]) {
    expect(
      actual.distanceTo(expected),
      lessThan(eps),
      reason: '$actual is not $expected',
    );
  }

  const p = Vec3(1, 2, 3);
  const q = Vec3(-4, 0.5, 2);
  final random = math.Random(26);
  Vec3 any() => Vec3(
    random.nextDouble() * 20 - 10,
    random.nextDouble() * 20 - 10,
    random.nextDouble() * 20 - 10,
  );

  test('a translation moves every point by its vector, and no vector', () {
    const t = SpaceTransform.translation(Vec3(1, -2, 5));
    close(t.apply(p), const Vec3(2, 0, 8));
    close(t.applyVector(p), p);
    expect(t.scale, 1);
    expect(t.reversesOrientation, isFalse);
  });

  test('a point reflection puts its centre midway, and reverses '
      'orientation', () {
    final t = SpaceTransform.pointReflection(q);
    close((t.apply(p) + p) / 2, q);
    close(t.apply(q), q);
    close(t.apply(t.apply(p)), p);
    expect(t.scale, 1);
    expect(t.reversesOrientation, isTrue);
  });

  test('a homothety scales from its centre', () {
    for (final ratio in [2.0, 0.5, -0.5, -3.0]) {
      final t = SpaceTransform.homothety(q, ratio);
      close(t.apply(p), q + (p - q) * ratio);
      close(t.apply(q), q);
      expect(t.scale, ratio.abs());
      expect(t.reversesOrientation, ratio < 0);
      expect(t.isSingular, isFalse);
    }
    expect(SpaceTransform.homothety(q, 0).isSingular, isTrue);
    expect(SpaceTransform.homothety(q, 0).applyFrame(PlaneFrame.base), isNull);
  });

  test('a reflection in a plane fixes the plane, flips the height and is '
      'its own inverse', () {
    final frame = PlaneFrame.throughPoints(
      const Vec3(1, 0, 0),
      const Vec3(0, 2, 0),
      const Vec3(0, 0, 3),
    )!;
    final t = SpaceTransform.reflection(frame.origin, frame.normal);
    close(
      t.apply(frame.lift(const Vec2(0.3, -1.2))),
      frame.lift(const Vec2(0.3, -1.2)),
    );
    for (var i = 0; i < 20; i++) {
      final x = any();
      final image = t.apply(x);
      expect(frame.heightOf(image), closeTo(-frame.heightOf(x), 1e-12));
      expect(frame.pull(image).distanceTo(frame.pull(x)), lessThan(1e-12));
      close(t.apply(image), x, 1e-11);
    }
    expect(t.scale, 1);
    expect(t.reversesOrientation, isTrue);
  });

  test('a rotation fixes its axis, keeps distances and turns by the right '
      'hand', () {
    // A quarter turn about the z axis takes x to y.
    final quarter = SpaceTransform.rotation(Vec3.zero, Vec3.unitZ, math.pi / 2);
    close(quarter.apply(Vec3.unitX), Vec3.unitY);
    close(quarter.apply(Vec3.unitY), -Vec3.unitX);

    final axis = const Vec3(1, 2, -2) / 3;
    const on = Vec3(4, -1, 2);
    final t = SpaceTransform.rotation(on, axis, 0.7);
    final back = SpaceTransform.rotation(on, axis, -0.7);
    close(t.apply(on + axis * 5), on + axis * 5);
    for (var i = 0; i < 20; i++) {
      final x = any();
      final y = any();
      expect(
        t.apply(x).distanceTo(t.apply(y)),
        closeTo(x.distanceTo(y), 1e-11),
      );
      close(back.apply(t.apply(x)), x, 1e-11);
      // The angle seen along the axis is the angle asked for.
      final from = (x - on) - axis * (x - on).dot(axis);
      final to = (t.apply(x) - on) - axis * (t.apply(x) - on).dot(axis);
      expect(
        math.atan2(from.cross(to).dot(axis), from.dot(to)),
        closeTo(0.7, 1e-9),
      );
    }
    expect(t.scale, 1);
    expect(t.reversesOrientation, isFalse);
  });

  test('three turns of 120 degrees are the identity', () {
    final axis = const Vec3(1, 1, 1) / math.sqrt(3);
    final t = SpaceTransform.rotation(p, axis, 2 * math.pi / 3);
    close(t.apply(Vec3.unitX + p), Vec3.unitY + p);
    close(t.apply(t.apply(t.apply(q))), q, 1e-11);
  });

  test('a frame keeps its coordinates, times the scale', () {
    final frame = PlaneFrame.throughPoints(
      const Vec3(1, 0, 0),
      const Vec3(0, 2, 0),
      const Vec3(0, 0, 3),
    )!;
    final maps = [
      const SpaceTransform.translation(Vec3(1, -2, 5)),
      SpaceTransform.pointReflection(q),
      SpaceTransform.homothety(q, 2.5),
      SpaceTransform.homothety(q, -0.4),
      SpaceTransform.reflection(p, const Vec3(2, -1, 2) / 3),
      SpaceTransform.rotation(p, const Vec3(2, -1, 2) / 3, 1.9),
    ];
    for (final t in maps) {
      final image = t.applyFrame(frame)!;
      expect(image.u.norm, closeTo(1, 1e-12));
      expect(image.v.norm, closeTo(1, 1e-12));
      expect(image.u.dot(image.v), closeTo(0, 1e-12));
      for (final at in [Vec2.zero, const Vec2(1.5, -2), const Vec2(-3, 0.25)]) {
        close(image.lift(at * t.scale), t.apply(frame.lift(at)), 1e-11);
      }
    }
  });
}

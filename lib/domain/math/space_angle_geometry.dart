import 'dart:math' as math;

import 'vec3.dart';

/// An angle of space as drawable geometry: a [vertex] and two unit
/// arms, [arm1] and [arm2] (intent 004, milestone 4).
///
/// The space sibling of `AngleGeometry`, and what a `GeoAngle` with no
/// value in a sheet exposes. There is no counter-clockwise in space
/// without a plane to look at it from, so the angle is the one between
/// the two arms, in [0, π], and swapping them changes nothing.
class SpaceAngleGeometry {
  const SpaceAngleGeometry(this.vertex, this.arm1, this.arm2);

  /// The angle at [vertex] between the rays towards [towards1] and
  /// [towards2]; null when either coincides with the vertex.
  static SpaceAngleGeometry? fromRays(
    Vec3 towards1,
    Vec3 vertex,
    Vec3 towards2,
  ) => betweenDirections(vertex, towards1 - vertex, towards2 - vertex);

  /// The angle at [vertex] between two directions, read as given; null
  /// when either is zero.
  static SpaceAngleGeometry? betweenDirections(Vec3 vertex, Vec3 d1, Vec3 d2) {
    final a1 = d1.normalizedOrNull;
    final a2 = d2.normalizedOrNull;
    if (a1 == null || a2 == null) {
      return null;
    }
    return SpaceAngleGeometry(vertex, a1, a2);
  }

  final Vec3 vertex;
  final Vec3 arm1;
  final Vec3 arm2;

  /// The angle between the arms in radians, in [0, π].
  double get measure => math.atan2(arm1.cross(arm2).norm, arm1.dot(arm2));

  /// The unit vector in the arms' plane at angle [t] from [arm1]
  /// towards [arm2]: what a marker arc is sampled along. When the arms
  /// are parallel or opposite there is no such plane and this is [arm1].
  Vec3 directionAt(double t) {
    final across = (arm2 - arm1 * arm1.dot(arm2)).normalizedOrNull;
    if (across == null) {
      return arm1;
    }
    return arm1 * math.cos(t) + across * math.sin(t);
  }

  /// The unit bisector of the arms, where the value is placed.
  Vec3 get bisector => directionAt(measure / 2);

  @override
  bool operator ==(Object other) =>
      other is SpaceAngleGeometry &&
      other.vertex == vertex &&
      other.arm1 == arm1 &&
      other.arm2 == arm2;

  @override
  int get hashCode => Object.hash(vertex, arm1, arm2);

  @override
  String toString() => 'SpaceAngleGeometry($vertex, $arm1, $arm2)';
}

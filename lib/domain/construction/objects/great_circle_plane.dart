import 'dart:math' as math;

import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/plane3.dart';
import '../../projective/space/plane_frame.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The plane of an arc of a great circle (intent 031, DECISIONS §"A
/// great-circle arc holds its side under a finger"): through the centre
/// of [sphere] and the two ends, [start] and [end], which are points of
/// the sphere.
///
/// **Scaffolding** ([isInternal]), as a `FacePlane` is: the arc is its
/// picture. It is a plane so that the arc has a sheet, and a point glued
/// to the arc, a line that meets it and its hidden ink are the planar
/// kernel's, as they are for any circle drawn on a sphere.
///
/// **Which arc.** Two points of a sphere that are not opposite bound two
/// arcs of one great circle. At rest this is the shorter one, or the
/// longer one when [long] is set: a function of the ends and that flag.
/// While a gesture holds the construction's arcs (`ArcHold`) it is the
/// arc whose middle is nearer the middle it had at the last recompute.
/// An end carried through the place opposite the other makes the sum of
/// the two directions pass through nothing and come out reversed; the
/// arc keeps its middle, and so its side, and is longer than half the
/// circle until the gesture ends.
///
/// The frame has its origin at the centre, `u` towards [start], and its
/// normal turned so that the arc runs counter-clockwise from angle 0 to
/// [sweep]. While a side is held the normal does not turn over at the
/// opposite place, so what is glued to the arc stays where it is.
///
/// Undefined exactly when the two directions are parallel, the ends
/// opposite or in one place, when an end is the centre, and while a
/// parent is undefined. The remembered middle outlives such a frame.
class GreatCirclePlane extends GeoPlane {
  GreatCirclePlane({
    required super.id,
    required this.sphere,
    required this.start,
    required this.end,
    this.long = false,
  }) {
    recompute();
  }

  final GeoSphere sphere;
  final GeoPoint start;
  final GeoPoint end;

  /// Whether the arc at rest is the longer of the two. Mutated only by
  /// `Construction.setArcWay` (via `SetArcWayCommand`).
  bool long;

  PlaneFrame? _frame;
  double? _sweep;
  double? _radius;
  bool _longNow = false;

  /// The direction from the centre to the middle of the arc as last
  /// computed: what a held arc stays near.
  Vec3? _middle;

  @override
  bool get isInternal => true;

  @override
  PlaneFrame? get frame => _frame;

  @override
  Plane3? get spacePlane => _frame?.plane;

  /// The angle the arc turns through about the centre, counter-clockwise
  /// in [frame] from [start]: below π on the shorter arc and above it on
  /// the longer. Null while undefined.
  double? get sweep => _sweep;

  /// The sphere's radius, which is the arc's. Null while undefined.
  double? get radius => _radius;

  /// Whether the arc as it stands is the longer one: [long] at rest, and
  /// whichever side a gesture is holding it on.
  bool get isLongNow => _frame != null && _longNow;

  /// Whether the arc stands on the side a gesture held it on and a solve
  /// at rest would not put it. The construction recomputes such a plane
  /// when the last hold is given up.
  bool get isHeldOffRest => _frame != null && _longNow != long;

  @override
  List<GeoObject> get parents => [sphere, start, end];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _frame = null;
    _sweep = null;
    _radius = null;
    final ball = sphere.sphere3;
    final p = start.spacePosition;
    final q = end.spacePosition;
    if (ball == null || p == null || q == null || !absolute.isEuclidean) {
      return;
    }
    final a = _unit(p - ball.centre);
    final b = _unit(q - ball.centre);
    if (a == null || b == null) {
      return;
    }
    final cross = a.cross(b);
    final normal = _unit(cross);
    if (normal == null) {
      return;
    }
    // The angle between the ends, in (0, π): the shorter arc's sweep.
    final between = math.atan2(cross.norm, a.dot(b));
    // The middle of the shorter arc. Built from the frame and not from
    // `a + b`, which has no direction left near the opposite place.
    final side = normal.cross(a);
    final shortMiddle =
        a * math.cos(between / 2) + side * math.sin(between / 2);
    final last = _middle;
    final held = (kernelFrame?.arcHolds ?? 0) > 0 && last != null;
    final longNow = held ? last.dot(shortMiddle) < 0 : long;
    _longNow = longNow;
    _middle = longNow ? -shortMiddle : shortMiddle;
    _sweep = longNow ? 2 * math.pi - between : between;
    _radius = ball.radius;
    _frame = PlaneFrame(ball.centre, a, longNow ? -side : side);
  }

  /// [v] at unit length, or null when it is exactly zero or not finite.
  static Vec3? _unit(Vec3 v) {
    final norm = v.norm;
    if (norm == 0 || !norm.isFinite) {
      return null;
    }
    return v / norm;
  }
}

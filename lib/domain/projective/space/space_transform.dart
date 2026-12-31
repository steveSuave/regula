import 'dart:math' as math;

import '../../math/vec3.dart';
import 'plane_frame.dart';

/// A similarity of space (intent 026): `p ↦ M·p + shift`, with `M` a
/// rotation or a reflection times a scale.
///
/// The five maps a figure of space is transformed by: a translation, a
/// reflection in a point, a homothety, a reflection in a plane and a
/// rotation about a line. Each is what one kind of image point applies
/// to its source, and what an `ImagePlane` applies to a plane's frame, so
/// the two cannot disagree about where the image of a plane is.
///
/// Euclidean chart values, like every metric construction of space: a
/// document with space content is Euclidean.
class SpaceTransform {
  const SpaceTransform._(this._ex, this._ey, this._ez, this.shift, this.scale);

  /// Every point moved by [by].
  const SpaceTransform.translation(Vec3 by)
    : this._(Vec3.unitX, Vec3.unitY, Vec3.unitZ, by, 1);

  /// The half turn about [centre]: `p ↦ 2·centre − p`.
  factory SpaceTransform.pointReflection(Vec3 centre) =>
      SpaceTransform.homothety(centre, -1);

  /// `p ↦ centre + ratio·(p − centre)`. A negative [ratio] lands on the
  /// far side of [centre]; zero sends everything to it, and is not a
  /// similarity ([isSingular]).
  factory SpaceTransform.homothety(Vec3 centre, double ratio) =>
      SpaceTransform._(
        Vec3.unitX * ratio,
        Vec3.unitY * ratio,
        Vec3.unitZ * ratio,
        centre * (1 - ratio),
        ratio.abs(),
      );

  /// The mirror image in the plane through [on] with unit normal
  /// [normal]: `p ↦ p − 2·((p − on)·n)·n`.
  factory SpaceTransform.reflection(Vec3 on, Vec3 normal) {
    Vec3 column(Vec3 e) => e - normal * (2 * e.dot(normal));
    return SpaceTransform._(
      column(Vec3.unitX),
      column(Vec3.unitY),
      column(Vec3.unitZ),
      normal * (2 * on.dot(normal)),
      1,
    );
  }

  /// The turn by [angle] radians about the line through [on] along the
  /// unit vector [axis], anticlockwise seen from the side [axis] points
  /// to (the right-hand rule): Rodrigues' formula.
  factory SpaceTransform.rotation(Vec3 on, Vec3 axis, double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    Vec3 column(Vec3 e) =>
        e * c + axis.cross(e) * s + axis * (axis.dot(e) * (1 - c));
    final ex = column(Vec3.unitX);
    final ey = column(Vec3.unitY);
    final ez = column(Vec3.unitZ);
    // `on` stays where it is: shift = on − M·on.
    final moved = ex * on.x + ey * on.y + ez * on.z;
    return SpaceTransform._(ex, ey, ez, on - moved, 1);
  }

  /// The images of the three unit vectors: the columns of `M`.
  final Vec3 _ex;
  final Vec3 _ey;
  final Vec3 _ez;

  /// The image of the origin.
  final Vec3 shift;

  /// What every length is multiplied by; never negative.
  final double scale;

  /// Whether the map collapses space to a point (a homothety of ratio
  /// zero): it has no image of a direction or of a frame.
  bool get isSingular => scale == 0;

  /// Whether the map turns a right hand into a left one: a reflection in
  /// a plane, a reflection in a point, a homothety of negative ratio.
  bool get reversesOrientation => _ex.cross(_ey).dot(_ez) < 0;

  /// The image of the point [p].
  Vec3 apply(Vec3 p) => applyVector(p) + shift;

  /// The image of the vector [v]: `M·v`, with no shift.
  Vec3 applyVector(Vec3 v) => _ex * v.x + _ey * v.y + _ez * v.z;

  /// The image of [frame]: its origin carried, its axes carried and made
  /// unit again. A figure has the same coordinates in the image frame as
  /// in [frame], times [scale]. Null when the map [isSingular].
  PlaneFrame? applyFrame(PlaneFrame frame) {
    if (isSingular) {
      return null;
    }
    return PlaneFrame(
      apply(frame.origin),
      applyVector(frame.u) / scale,
      applyVector(frame.v) / scale,
    );
  }
}

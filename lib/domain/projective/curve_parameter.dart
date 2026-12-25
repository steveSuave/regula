import '../math/vec2.dart';
import 'complex.dart';
import 'proj_point.dart';

/// The parameter a curve brings of its own (intent 015): an angle that
/// names its points, where neither a circle's polar angle nor a conic's
/// pencil angle will do.
///
/// It is one real number, stored by the point glued to the curve, and
/// has the period 2π. It needs no frame: the same number means the same
/// thing before and after the curve moves, so nothing re-expresses it
/// during a drag.
abstract interface class CurveParameter {
  /// Whether the curve has no points to name now. The number a glued
  /// point stores is kept, and means its point again when there are.
  bool get isEmpty;

  /// The point at [angle], in the coordinates of the curve's sheet, with
  /// `w` exactly one wherever it is finite. Holomorphic, so that a drag's
  /// detour can go through it; a real angle gives a real point. Not
  /// clamped. Only for a curve that is not empty.
  ProjPoint pointAt(Complex angle);

  /// The angle of the drawn point nearest [position]; null when empty.
  /// With [on], only the drawn stretch that angle is on is looked at, so
  /// a point sliding along one stretch does not jump to another.
  double? near(Vec2 position, {double? on});

  /// [angle] where it names a drawn point, and otherwise the nearest
  /// angle that does, on the same turn.
  double clamp(double angle);

  /// The drawn stretch the clamped [angle] is on, as `(start, sweep)`
  /// counter-clockwise, or null when that is the whole turn.
  (double, double)? stretchAt(double angle);
}

/// The parameter of a curve that has no points now.
class NoCurveParameter implements CurveParameter {
  const NoCurveParameter();

  @override
  bool get isEmpty => true;

  @override
  ProjPoint pointAt(Complex angle) =>
      throw StateError('No curve to take a point of');

  @override
  double? near(Vec2 position, {double? on}) => null;

  @override
  double clamp(double angle) => angle;

  @override
  (double, double)? stretchAt(double angle) => null;
}

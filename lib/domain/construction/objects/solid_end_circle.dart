import '../../math/circle_eq.dart';
import '../../math/vec2.dart';
import '../../projective/absolute.dart';
import '../../projective/conic_matrix.dart';
import '../geo_object.dart';
import 'cylinder.dart';
import 'face_plane.dart';

/// The circle of a cylinder's far end (intent 004, milestone 5): a
/// circle on the far end's own sheet, about its origin, of the base's
/// radius.
///
/// **An object, where a cone's outline is not.** The far circle is part
/// of the figure whatever the view: points are put on it, it is cut and
/// measured like the base it copies. So the Cylinder tool adds it beside
/// the solid, on the far end's `FacePlane`, and that plane is saved with
/// the document because this hangs from it.
class SolidEndCircle extends GeoCircle {
  SolidEndCircle({required super.id, required this.plane, super.attributes}) {
    if (plane.solid is! Cylinder || plane.face != Cylinder.farEnd) {
      throw ArgumentError.value(
        plane,
        'plane',
        'Not the far end of a cylinder',
      );
    }
    recompute();
  }

  /// The far end of the cylinder, as the plane it is.
  final FacePlane plane;

  Cylinder get cylinder => plane.solid as Cylinder;

  ConicMatrix? _conic;
  CircleEq? _circle;

  @override
  ConicMatrix? get conic => _conic;

  @override
  CircleEq? get circle => _circle;

  @override
  Sheet get sheet => Sheet.of(plane);

  @override
  List<GeoObject> get parents => [plane];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _conic = null;
    _circle = null;
    final shape = cylinder.shape;
    if (shape == null || !absolute.isEuclidean) {
      return;
    }
    final circle = CircleEq(Vec2.zero, shape.radius);
    _circle = circle;
    _conic = ConicMatrix.lift(circle);
  }
}

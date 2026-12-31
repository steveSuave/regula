import '../../projective/absolute.dart';
import '../../projective/space/plane3.dart';
import '../../projective/space/plane_frame.dart';
import '../geo_object.dart';
import '../space_incidence.dart';
import 'geo_sphere.dart';

/// The plane that touches [sphere] at [point] (intent 019): through the
/// point, perpendicular to the radius there.
///
/// The point must be on the sphere by construction (`onSphere`). One that
/// only happens to be there would leave it at the next drag, and the
/// plane through it would then cut the sphere while calling itself
/// tangent: such a plane is never defined.
///
/// The frame has its origin at the point, its normal away from the centre
/// and a level `u`, as every plane given by a normal alone.
class SphereTangentPlane extends GeoPlane {
  SphereTangentPlane({
    required super.id,
    required this.sphere,
    required this.point,
    super.attributes,
  }) {
    recompute();
  }

  final GeoSphere sphere;
  final GeoPoint point;

  /// Parent ties, which do not change.
  late final bool _touches = onSphere(point, sphere);

  PlaneFrame? _frame;

  @override
  PlaneFrame? get frame => _frame;

  @override
  Plane3? get spacePlane => _frame?.plane;

  @override
  List<GeoObject> get parents => [sphere, point];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final centre = sphere.spaceCentre;
    final at = point.spacePosition;
    _frame = centre == null || at == null || !_touches
        ? null
        : PlaneFrame.horizontal(at, at - centre);
  }
}

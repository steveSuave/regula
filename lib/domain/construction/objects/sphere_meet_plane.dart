import '../../projective/absolute.dart';
import '../../projective/space/plane3.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The plane two spheres share (intent 019): the one their common circle
/// is in, and the plane of equal tangents when they have none.
///
/// **It does not wait for the spheres to meet.** Two spheres with two
/// centres have it always, so what is drawn in it stays where it is while
/// they part and come together again, and the circle is found again as the
/// same object. Only spheres about one centre have none.
///
/// The frame has its origin on the line of centres, its normal from
/// [sphere1]'s centre to [sphere2]'s, and a level `u`.
class SphereMeetPlane extends GeoPlane {
  SphereMeetPlane({
    required super.id,
    required this.sphere1,
    required this.sphere2,
    super.attributes,
  }) {
    recompute();
  }

  final GeoSphere sphere1;
  final GeoSphere sphere2;

  SphereMeet? _meet;

  /// Where the spheres meet, with the plane as its frame.
  SphereMeet? get meet => _meet;

  @override
  PlaneFrame? get frame => _meet?.frame;

  @override
  Plane3? get spacePlane => frame?.plane;

  @override
  List<GeoObject> get parents => [sphere1, sphere2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final a = sphere1.sphere3;
    final b = sphere2.sphere3;
    _meet = a == null || b == null ? null : a.meetSphere(b);
  }
}

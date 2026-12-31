import '../../projective/absolute.dart';
import '../../projective/space/plane3.dart';
import '../../projective/space/plane_frame.dart';
import '../geo_object.dart';
import '../space_image.dart';

/// The image of a plane under a similarity of space (intent 026): what a
/// plane becomes when it is translated, mirrored, turned or dilated.
///
/// [source] is the plane, or null for the base plane. [transform] names
/// the map the way an image point does: the kind, the parents the map is
/// read from, and its angle or ratio. So the plane's parents can be read
/// off the figure: the plane it is the image of, and the mirror, the
/// axis, the centre or the vector.
///
/// **The frame is the source's frame, carried by the map.** A figure has
/// the same coordinates here as in the source, times the map's scale:
/// nothing in the image plane is mirrored in its own coordinates, even
/// under a reflection, because the frame was reflected with it.
///
/// **It is how the figure knows that an image is flat.** A point that is
/// the image, under this same map, of a point of the source lies in this
/// plane by construction (`liesIn`), and so the image of a solid's base
/// is a base.
///
/// Undefined while the source, or a parent the map is read from, is.
class ImagePlane extends GeoPlane {
  ImagePlane({
    required super.id,
    required this.source,
    required this.transform,
    super.attributes,
  }) {
    if (!transform.isWellFormed) {
      throw ArgumentError.value(
        transform.kind,
        'transform',
        'The parents or the number are not what this transform takes',
      );
    }
    recompute();
  }

  /// The plane this is the image of; null for the base plane.
  final GeoPlane? source;

  final TransformSignature transform;

  PlaneFrame? _frame;

  @override
  PlaneFrame? get frame => _frame;

  @override
  Plane3? get spacePlane => _frame?.plane;

  @override
  List<GeoObject> get parents => [?source, ...transform.parents];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final from = source == null ? PlaneFrame.base : source!.frame;
    final map = transform.spaceTransform;
    final image = from == null || map == null ? null : map.applyFrame(from);
    _frame = image != null && _isFinite(image) ? image : null;
  }

  static bool _isFinite(PlaneFrame frame) =>
      frame.origin.x.isFinite &&
      frame.origin.y.isFinite &&
      frame.origin.z.isFinite &&
      frame.u.x.isFinite &&
      frame.u.y.isFinite &&
      frame.u.z.isFinite &&
      frame.v.x.isFinite &&
      frame.v.y.isFinite &&
      frame.v.z.isFinite;
}

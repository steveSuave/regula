import 'dart:math' as math;

import '../../math/round_shape.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/round_part_measure.dart';
import '../geo_object.dart';

/// The part of a sphere, a cone or a cylinder on one side of a plane
/// (intent 021): a cap, a frustum, a wedge.
///
/// It is its solid, its plane and a side, and nothing else: [side] is
/// +1 for the side the plane's normal points to and −1 for the other,
/// and a null [plane] is the base plane, as it is for a section. Its
/// shape, its measures and its picture are found again at every
/// recompute.
///
/// **Defined while the plane leaves something of the solid on its
/// side.** A plane that misses the solid leaves it whole on one side
/// and nothing, which is undefined, on the other.
///
/// **Its faces are the solid's and one more.** A flat end of the solid
/// keeps its number and its coordinates for as long as any of it is on
/// this side; the face the plane made comes after them, [cutFace], and
/// lies in the plane's own sheet.
///
/// A part is not cut again: [solid] is a whole solid.
class RoundPart extends GeoRoundSolid {
  RoundPart({
    required super.id,
    required this.solid,
    required this.plane,
    required this.side,
    super.attributes,
  }) {
    if (side != 1 && side != -1) {
      throw ArgumentError.value(side, 'side', 'A side is 1 or -1');
    }
    if (solid is RoundPart) {
      throw ArgumentError.value(solid, 'solid', 'A round part is not cut');
    }
    recompute();
  }

  final GeoRoundSolid solid;

  /// The cutting plane; null for the base plane.
  final GeoPlane? plane;

  final int side;

  CutRoundShape? _shape;
  RoundPartMeasure? _measure;
  Vec3? _centre;
  Vec3? _cutCentre;

  @override
  CutRoundShape? get shape => _shape;

  /// The number of the face the plane made.
  int get cutFace => solid.faceCount;

  @override
  double? get volume => _measure?.volume;

  /// The kept part of the curved surface: a cap's, a frustum's side. It
  /// leaves out the solid's own ends and the face the plane made.
  @override
  double? get lateralArea => _measure?.side;

  @override
  double? get surfaceArea => _measure?.surface;

  /// The area of the face the plane made; 0 when the plane misses the
  /// solid and the part is the whole.
  double? get cutArea => _measure?.cut;

  /// Inside the part: half way from the middle of the cut to the end
  /// of the solid's axis that is farther on this side, or, when the
  /// part has neither end, to its point farthest from the plane. The
  /// whole's own centre when the plane misses it.
  @override
  Vec3? get spaceCentre => _centre;

  @override
  int get faceCount => solid.faceCount + 1;

  /// Whether any of the solid's flat end [index] is on this side.
  bool _keeps(int index) => _shape?.keptRim(far: index != 0) != null;

  /// The solid's frame for an end it has, the plane's for the cut face;
  /// null while none of that face is on this side, which for the cut
  /// is while the plane misses the solid.
  @override
  PlaneFrame? faceFrame(int index) {
    if (_shape == null) {
      return null;
    }
    if (index == cutFace) {
      if (_cutCentre == null) {
        return null;
      }
      return plane == null ? PlaneFrame.base : plane!.frame;
    }
    return _keeps(index) ? solid.faceFrame(index) : null;
  }

  @override
  Vec3? faceAnchor(int index) {
    if (_shape == null) {
      return null;
    }
    if (index == cutFace) {
      return _cutCentre;
    }
    return _keeps(index) ? solid.faceAnchor(index) : null;
  }

  /// The cut face lies in the plane's sheet, which is there already.
  @override
  Sheet? faceSheet(int index) => index == cutFace
      ? (plane == null ? Sheet.base : Sheet.of(plane!))
      : solid.faceSheet(index);

  @override
  List<GeoObject> get parents => [?plane, solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _shape = null;
    _measure = null;
    _centre = null;
    _cutCentre = null;
    final whole = solid.shape;
    final frame = plane == null ? PlaneFrame.base : plane!.frame;
    if (whole is! WholeRoundShape || frame == null) {
      return;
    }
    final shape = CutRoundShape(
      whole,
      frame.origin,
      frame.normal * side.toDouble(),
    );
    final measure = measureRoundPart(shape);
    if (measure == null) {
      return;
    }
    _shape = shape;
    _measure = measure;
    final Vec3? cutCentre;
    final Vec3 farthest;
    switch (whole) {
      case SphereShape(:final centre, :final radius):
        final over = shape.heightOf(centre);
        cutCentre = over.abs() < radius ? centre - shape.normal * over : null;
        farthest = centre + shape.normal * radius;
      case final DiscSolidShape disc:
        final cut = roundPartCut(shape);
        cutCentre = cut == null ? null : cutFrameOf(shape).lift(cut.centre);
        // The end of the axis that is higher over the plane, when the
        // part has it. Else, for a wedge off to one side of the axis,
        // the point of a rim highest over the plane. The axis comes
        // first because a level cut leaves every point of a rim as
        // high as the next, and rounding would pick one.
        final end = shape.heightOf(disc.far) >= shape.heightOf(disc.centre)
            ? disc.far
            : disc.centre;
        if (shape.heightOf(end) > 0) {
          farthest = end;
        } else {
          final a = shape.normal.dot(disc.u);
          final b = shape.normal.dot(disc.v);
          final lean = math.sqrt(a * a + b * b);
          final out = lean == 0
              ? Vec3.zero
              : (disc.u * a + disc.v * b) * (disc.radius / lean);
          final onBase = disc.centre + out;
          final onFar = disc is ConeShape ? disc.far : disc.far + out;
          farthest = shape.heightOf(onBase) >= shape.heightOf(onFar)
              ? onBase
              : onFar;
        }
    }
    _cutCentre = cutCentre;
    _centre = cutCentre == null
        ? solid.spaceCentre
        : (cutCentre + farthest) / 2.0;
  }
}

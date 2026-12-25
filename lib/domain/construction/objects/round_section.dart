import '../../math/circle_eq.dart';
import '../../math/round_shape.dart';
import '../../projective/absolute.dart';
import '../../projective/conic_matrix.dart';
import '../../projective/curve_parameter.dart';
import '../../projective/space/round_section.dart';
import '../geo_object.dart';
import 'cone.dart';
import 'cylinder.dart';

/// The region in which a plane cuts a cone or a cylinder (intent 015):
/// its curved edges and its straight ones, one object on the plane's
/// sheet, in the plane's coordinates.
///
/// [cut] is what is drawn, picked and measured. It has the plane's true
/// cut for every position of the plane, and is null while the plane
/// misses the solid or only touches it.
///
/// [conic] is the cut of the whole side, both halves of a double cone
/// and past both ends of a cylinder. It is there for every plane, so a
/// line of the plane keeps its two meets with this curve while the plane
/// is off the solid, complex or real, as with a sphere's section. The
/// meets are the conic's: one can fall past a straight edge, as an arc's
/// can fall off the arc.
///
/// **[circle] is null even when the section is one.** A reader of
/// `circle` takes the whole turn, and a circle here can have a side cut
/// off by the base. It would also change what a glued point's number
/// means at the moment the plane comes level.
///
/// A switch over kinds must ask for a `RoundSection` **before**
/// `GeoCircle` wherever ink, extent or size is read. One that does not
/// still compiles, and takes it for its whole conic.
class RoundSection extends GeoCircle {
  RoundSection({
    required super.id,
    required this.solid,
    this.plane,
    super.attributes,
  }) {
    if (solid is! Cone && solid is! Cylinder) {
      throw ArgumentError('RoundSection requires a cone or a cylinder');
    }
    recompute();
  }

  /// The cutting plane, or null for the base plane.
  final GeoPlane? plane;

  /// A [Cone] or a [Cylinder] (enforced in the constructor).
  final GeoRoundSolid solid;

  ConicMatrix? _conic;
  RoundCut? _cut;

  /// The region now; null while the plane does not go into the solid.
  RoundCut? get cut => _cut;

  @override
  ConicMatrix? get conic => _conic;

  @override
  CircleEq? get circle => null;

  /// The base circle's own angle: see [RoundCut].
  @override
  CurveParameter get ownParameter =>
      _cut?.parameter ?? const NoCurveParameter();

  @override
  bool get isClosedCurve => _cut?.edges.length == 1;

  @override
  Sheet get sheet => switch (plane) {
    null => Sheet.base,
    final plane => Sheet.of(plane),
  };

  @override
  bool get isDefined => _cut != null;

  @override
  List<GeoObject> get parents => [?plane, solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _conic = null;
    _cut = null;
    final frame = sheet.frame;
    final shape = solid.shape;
    if (frame == null || shape is! DiscSolidShape || !absolute.isEuclidean) {
      return;
    }
    final conic = discSolidConic(shape, frame);
    _conic = conic == null || conic.isZero || !conic.norm2.isFinite
        ? null
        : conic;
    _cut = _conic == null ? null : cutDiscSolid(shape, frame);
  }
}

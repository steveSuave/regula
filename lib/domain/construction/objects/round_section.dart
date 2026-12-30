import '../../math/circle_eq.dart';
import '../../math/round_shape.dart';
import '../../math/vec2.dart';
import '../../projective/absolute.dart';
import '../../projective/conic_matrix.dart';
import '../../projective/curve_parameter.dart';
import '../../projective/space/round_section.dart';
import '../geo_object.dart';
import 'cone.dart';
import 'cylinder.dart';
import 'section_corner.dart';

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
class RoundSection extends GeoCircle implements SectionParts {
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
  Vec2? cornerAt(SectionCornerName name) {
    final cut = _cut;
    if (cut == null || name.b < 0 || name.b > 1) {
      return null;
    }
    switch (name.place) {
      case SectionCornerPlace.rim:
        return cut.rimCorner(name.b, far: name.a == 1);
      case SectionCornerPlace.sideEnd:
        final ends = cut.sideEnds(name.a);
        return ends == null ? null : (name.b == 0 ? ends.$1 : ends.$2);
      case SectionCornerPlace.edge:
        return null;
    }
  }

  @override
  List<(SectionCornerName, Vec2)> get corners {
    final cut = _cut;
    return [
      if (cut != null)
        for (var end = 0; end < 2; end++)
          for (var which = 0; which < 2; which++)
            if (cut.rimCorner(which, far: end == 1) case final at?)
              (SectionCornerName.rim(end, which), at),
    ];
  }

  @override
  List<(int, Vec2, Vec2)> get straightSides {
    final cut = _cut;
    return [
      if (cut != null)
        for (final edge in cut.edges)
          if (edge is CutChord)
            if (cut.sideEnds(edge.side) case (final from, final to))
              (edge.side, from, to),
    ];
  }

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _conic = null;
    _cut = null;
    final frame = sheet.frame;
    final shape = solid.shape;
    if (frame == null || shape is! DiscSolidShape || !absolute.isEuclidean) {
      return;
    }
    // The section is found in the sheet's coordinates, where the cut
    // stays; the kernel writes the conic beside its origin.
    final conic = discSolidConic(shape, frame);
    _conic = conic == null || conic.isZero || !conic.norm2.isFinite
        ? null
        : kernelOrigin.conicToKernel(conic);
    _cut = _conic == null ? null : cutDiscSolid(shape, frame);
  }
}

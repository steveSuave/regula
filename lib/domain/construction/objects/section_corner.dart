import '../../math/vec2.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../geo_object.dart';
import '../object_attributes.dart';

/// Where on its solid a corner of a section is (intent 020): a name
/// that means the same place while the plane moves, and never a place
/// in the section's list of corners, which is rebuilt at every move.
///
/// - [SectionCornerName.edge]: on a prism or a pyramid, where the plane
///   cuts the solid's edge between its vertices [a] and [b], `a < b`.
/// - [SectionCornerName.rim]: on a cone or a cylinder, where the plane's
///   line in an end crosses that end's rim. [a] is the end, 0 the base
///   and 1 the far end; [b] is which crossing, 0 or 1 (`RoundCut.rimCorner`).
/// - [SectionCornerName.sideEnd]: end [b], 0 or 1, of the straight side
///   [a]: for a polygon the solid's face the side runs in, for a round
///   section a `CutChord.side`. It is there exactly while that side is.
final class SectionCornerName {
  const SectionCornerName.edge(int from, int to)
    : place = SectionCornerPlace.edge,
      a = from < to ? from : to,
      b = from < to ? to : from;

  const SectionCornerName.rim(int end, int which)
    : place = SectionCornerPlace.rim,
      a = end,
      b = which;

  const SectionCornerName.sideEnd(int side, int which)
    : place = SectionCornerPlace.sideEnd,
      a = side,
      b = which;

  final SectionCornerPlace place;
  final int a;
  final int b;

  @override
  bool operator ==(Object other) =>
      other is SectionCornerName &&
      other.place == place &&
      other.a == a &&
      other.b == b;

  @override
  int get hashCode => Object.hash(place, a, b);

  @override
  String toString() => 'SectionCornerName.${place.name}($a, $b)';
}

/// The three ways a corner of a section is named: see [SectionCornerName].
enum SectionCornerPlace { edge, rim, sideEnd }

/// What a section offers to build on (intent 020): its corners and its
/// straight sides, by name. `SectionPolygon` and `RoundSection` are the
/// two that do.
abstract interface class SectionParts {
  /// The corner called [name], in the section's own sheet; null while
  /// the section has no corner there.
  Vec2? cornerAt(SectionCornerName name);

  /// The corners a tap can take now, each under the name it is made
  /// with. A corner where several names meet, the plane being through a
  /// corner of the solid, is listed once.
  List<(SectionCornerName, Vec2)> get corners;

  /// The straight sides a tap can take now: the side's number and its
  /// two ends, which are its `sideEnd` corners 0 and 1.
  List<(int, Vec2, Vec2)> get straightSides;
}

/// A corner of a section, as a point (intent 020).
///
/// A point on the section's sheet, in the cutting plane's coordinates,
/// with the section as its one parent. It is defined exactly while the
/// section has a corner of its [name], and is then that corner to the
/// bit: on the section's outline, not near it. When the plane leaves the
/// place the name says, the point and what was built on it are
/// undefined. It never answers from another corner.
///
/// A `sideEnd` corner is scaffolding ([isInternal]): the two ends of a
/// side's segment, which is the object the user sees.
class SectionCorner extends GeoPoint {
  SectionCorner({
    required super.id,
    required this.section,
    required this.name,
    ObjectAttributes? attributes,
  }) : super(
         attributes:
             attributes ??
             (name.place == SectionCornerPlace.sideEnd
                 ? const ObjectAttributes(visible: false)
                 : null),
       ) {
    if (section is! SectionParts) {
      throw ArgumentError('SectionCorner requires a section');
    }
    recompute();
  }

  /// A `SectionPolygon` or a `RoundSection` (enforced in the
  /// constructor).
  final GeoObject section;

  final SectionCornerName name;

  ProjPoint? _point;

  @override
  bool get isInternal => name.place == SectionCornerPlace.sideEnd;

  @override
  ProjPoint? get projPoint => _point;

  @override
  Vec2? get position => worldPoint(_point);

  @override
  List<GeoObject> get parents => [section];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final at = (section as SectionParts).cornerAt(name);
    _point = at == null ? null : ProjPoint.lift(at, kernelOrigin);
  }
}

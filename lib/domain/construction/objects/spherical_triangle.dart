import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/sphere_triangle.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';
import 'great_circle_arc.dart';

/// A triangle on a sphere (intent 031, stage B): the region between
/// three arcs of great circles that close, each end shared by two of
/// them.
///
/// It is a region, so it is a [GeoPolygon], and it is in no plane: its
/// flat loops are empty and it has no loop in space, so a reader that
/// knows flat polygons sees nothing of it, as it sees nothing of a
/// section in several pieces. What draws, picks and measures it reads
/// [triangle].
///
/// **A side that goes the longer way leaves no inside**, asked for or
/// held so under a finger: [triangle] is null, and the triangle is
/// undefined until the side is the shorter arc again. Its arcs stay, and
/// so do the angles between them. (DECISIONS §"A triangle on a sphere is
/// three arcs and an excess")
class SphericalTriangle extends GeoPolygon {
  SphericalTriangle({
    required super.id,
    required List<GreatCircleArc> sides,
    super.attributes,
  }) : sides = List.unmodifiable(sides),
       corners = List.unmodifiable(
         cornersOf(sides) ??
             (throw ArgumentError.value(
               sides,
               'sides',
               'three arcs of one sphere that close',
             )),
       ) {
    recompute();
  }

  /// The corners of the triangle the three [sides] close into, or null
  /// when they do not: they are not three different arcs of one sphere,
  /// or some end is not shared by exactly two of them. Corner `i` is
  /// where side `i` meets the side before it, so side `i` runs from
  /// corner `i` to corner `i + 1`, whichever way round it was drawn.
  static List<GeoPoint>? cornersOf(List<GreatCircleArc> sides) {
    if (sides.length != 3) {
      return null;
    }
    final [first, second, third] = sides;
    if (identical(first, second) ||
        identical(second, third) ||
        identical(first, third) ||
        !identical(first.sphere, second.sphere) ||
        !identical(first.sphere, third.sphere)) {
      return null;
    }
    GeoPoint? shared(GreatCircleArc one, GreatCircleArc other) {
      for (final end in [one.start, one.end]) {
        if (identical(end, other.start) || identical(end, other.end)) {
          return end;
        }
      }
      return null;
    }

    final a = shared(third, first);
    final b = shared(first, second);
    final c = shared(second, third);
    if (a == null ||
        b == null ||
        c == null ||
        identical(a, b) ||
        identical(b, c) ||
        identical(a, c)) {
      return null;
    }
    return [a, b, c];
  }

  /// The three arcs, in the order given.
  final List<GreatCircleArc> sides;

  /// The three corners: see [cornersOf].
  final List<GeoPoint> corners;

  GeoSphere get sphere => sides.first.sphere;

  /// The two sides that meet at corner [index].
  (GreatCircleArc, GreatCircleArc) sidesAt(int index) =>
      (sides[(index + 2) % 3], sides[index]);

  SphereTriangle? _triangle;

  /// The triangle as a kernel value, or null while it has no inside.
  SphereTriangle? get triangle => _triangle;

  /// The area of the region, or null while it has no inside.
  double? get area => _triangle?.area;

  @override
  List<Vec2>? get polygonVertices => null;

  @override
  List<Vec3>? get spaceVertices => null;

  @override
  Sheet get sheet => Sheet.none;

  @override
  bool get isDefined => _triangle != null;

  @override
  List<GeoObject> get parents => sides;

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _triangle = null;
    final ball = sphere.sphere3;
    if (ball == null || !absolute.isEuclidean) {
      return;
    }
    for (final side in sides) {
      if (!side.isDefined || side.plane.isLongNow) {
        return;
      }
    }
    final at = [for (final corner in corners) corner.spacePosition];
    final [a, b, c] = at;
    if (a == null || b == null || c == null) {
      return;
    }
    _triangle = SphereTriangle.of(
      centre: ball.centre,
      radius: ball.radius,
      a: a - ball.centre,
      b: b - ball.centre,
      c: c - ball.centre,
    );
  }
}

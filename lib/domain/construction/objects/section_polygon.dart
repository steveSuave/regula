import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/section.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';
import 'section_corner.dart';

/// The polygon in which [plane] cuts [solid] (intent 004, milestone 3).
///
/// A polygon **on the plane's sheet**: its vertices are in the plane's
/// own coordinates, so it is drawn, picked and measured as any polygon
/// in that plane is — the Area tool reads it with no change, because a
/// plane's coordinates are orthonormal and the shoelace sum in them is
/// the area in space.
///
/// Its side count is not fixed: it changes as the plane moves through
/// the solid's corners, and [polygonVertices] is rebuilt at every
/// recompute. The cut is exact (`sectionLoops`), so a plane through a
/// corner has that corner once and a plane that only touches the solid
/// has no section.
///
/// **One object, in as many pieces as the cut has** (intent 020). A
/// solid that is not convex can be cut in several pieces, and the
/// section is all of them: [polygonLoops] holds each, and its area and
/// perimeter are sums. [polygonVertices] is the loop when there is one
/// and null when there are several, so that a reader of one loop sees
/// nothing and never one piece of several. Every solid over a convex
/// base gives at most one.
class SectionPolygon extends GeoPolygon implements SectionParts {
  SectionPolygon({
    required super.id,
    required this.plane,
    required this.solid,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPlane plane;
  final GeoPolyhedron solid;

  List<Vec2>? _vertices;
  List<List<Vec2>> _loops = const [];

  /// The cut the vertices were read from, with its names; empty while
  /// there is no section.
  List<SectionLoop> _cut = const [];

  @override
  List<Vec2>? get polygonVertices => _vertices;

  @override
  List<List<Vec2>> get polygonLoops => _loops;

  /// Defined while the plane cuts the solid at all, in one piece or in
  /// several.
  @override
  bool get isDefined => _loops.isNotEmpty;

  /// How many sides the section has now, over all its pieces; 0 while
  /// there is none.
  int get sideCount {
    var count = 0;
    for (final loop in _loops) {
      count += loop.length;
    }
    return count;
  }

  /// How many pieces the section is in now; 0 while there is none.
  int get pieceCount => _loops.length;

  @override
  Sheet get sheet => Sheet.of(plane);

  @override
  List<GeoObject> get parents => [plane, solid];

  @override
  Vec2? cornerAt(SectionCornerName name) {
    final frame = plane.frame;
    if (frame == null) {
      return null;
    }
    switch (name.place) {
      case SectionCornerPlace.edge:
        final edge = (name.a, name.b);
        for (final loop in _cut) {
          for (final corner in loop.corners) {
            if (corner.edges.any((e) => _edgeName(e) == edge)) {
              return frame.pull(corner.point);
            }
          }
        }
        return null;
      case SectionCornerPlace.sideEnd:
        final ends = _sideIn(name.a);
        if (ends == null) {
          return null;
        }
        return frame.pull(name.b == 0 ? ends.$1 : ends.$2);
      case SectionCornerPlace.rim:
        return null;
    }
  }

  @override
  List<(SectionCornerName, Vec2)> get corners {
    final frame = plane.frame;
    if (frame == null) {
      return const [];
    }
    return [
      for (final loop in _cut)
        for (final corner in loop.corners)
          (
            switch (_edgeName(corner.edges.first)) {
              (final a, final b) => SectionCornerName.edge(a, b),
            },
            frame.pull(corner.point),
          ),
    ];
  }

  /// The name of an edge of the solid: its two ends' names
  /// (`GeoPolyhedron.vertexName`), the lower first. For a prism and a
  /// pyramid those are the two indices as the cut gives them; a part's
  /// vertices come and go, and their names do not (intent 021).
  (int, int) _edgeName((int, int) edge) {
    final a = solid.vertexName(edge.$1);
    final b = solid.vertexName(edge.$2);
    return a <= b ? (a, b) : (b, a);
  }

  @override
  List<(int, Vec2, Vec2)> get straightSides {
    final frame = plane.frame;
    if (frame == null) {
      return const [];
    }
    final faces = <int>{
      for (final loop in _cut)
        for (final l in loop.faces) solid.faceOfLoop(l),
    };
    return [
      for (final face in faces)
        if (_sideIn(face) case (final from, final to))
          (face, frame.pull(from), frame.pull(to)),
    ];
  }

  /// The two ends in space of the side that runs in the solid's face
  /// [face], in order along `plane normal × face normal`; null when the
  /// face holds no side, or holds two, as a face that is not convex
  /// can: the face then does not say which. A face is counted whole,
  /// over every loop a part has left of it.
  (Vec3, Vec3)? _sideIn(int face) {
    final frame = plane.frame;
    if (frame == null || face < 0 || face >= solid.faceCount) {
      return null;
    }
    final pieces = solid.faceLoops(face);
    if (pieces.isEmpty) {
      return null;
    }
    (Vec3, Vec3)? found;
    for (final loop in _cut) {
      final count = loop.corners.length;
      for (var k = 0; k < count; k++) {
        if (solid.faceOfLoop(loop.faces[k]) != face) {
          continue;
        }
        if (found != null) {
          return null;
        }
        found = (loop.corners[k].point, loop.corners[(k + 1) % count].point);
      }
    }
    if (found == null) {
      return null;
    }
    // The face's loop order fixes its normal's sense for the solid's
    // lifetime, so the order of the two ends does not flip under a drag.
    // A part's loops run as the face they were cut from does, so their
    // vector areas add up to that sense too.
    var area = vectorArea(pieces.first);
    for (final piece in pieces.skip(1)) {
      area += vectorArea(piece);
    }
    final along = frame.normal.cross(area);
    final (from, to) = found;
    return (to - from).dot(along) >= 0 ? found : (to, from);
  }

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _vertices = null;
    _loops = const [];
    _cut = const [];
    final frame = plane.frame;
    final vertices = solid.spaceVertices;
    if (frame == null || vertices == null) {
      return;
    }
    final loops = sectionCut(vertices, solid.faces, frame.origin, frame.normal);
    if (loops.isEmpty) {
      return;
    }
    _cut = loops;
    _loops = List.unmodifiable([
      for (final loop in loops)
        List<Vec2>.unmodifiable([
          for (final corner in loop.corners) frame.pull(corner.point),
        ]),
    ]);
    if (_loops.length == 1) {
      _vertices = _loops.single;
    }
  }
}

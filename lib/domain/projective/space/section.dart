import 'dart:math' as math;

import '../../math/vec3.dart';

/// The loops in which a plane cuts a polyhedron (intent 004, milestone
/// 3): [vertices] and [faces] are the solid — each face a loop of
/// indices, each edge shared by two faces — and the plane passes through
/// [origin] with [normal].
///
/// **No band around the plane.** Each vertex is classed above or below the plane by
/// the sign of its height, and an edge is cut exactly when its ends are
/// classed apart. A vertex *on* the plane has height zero and must be
/// classed one way or the other; whichever way, every loop comes out
/// closed, because the classing is of vertices and every face reads the
/// same one. So a plane through a corner or along an edge needs no
/// special case: the cut points of the edges at that corner coincide
/// and are merged. Coincide means to within rounding at the solid's size
/// ([sectionMergeEpsilon]): that is a statement about arithmetic, not
/// about the figure, like the coincidence test a line through two points
/// makes.
///
/// Zero counts as above first. That finds a face the plane contains
/// when the rest of the solid is below it, and nothing when the rest is
/// above — so when it finds nothing, zero is counted as below and the
/// question is asked again. A plane that only touches the solid, at a
/// corner or along an edge, gives fewer than three distinct points
/// either way, which is no polygon.
///
/// Each loop is returned in space, in order around the cut, turning
/// counter-clockwise as seen from the side [normal] points to. A convex
/// solid gives at most one; a solid that is not may give several.
List<List<Vec3>> sectionLoops(
  List<Vec3> vertices,
  List<List<int>> faces,
  Vec3 origin,
  Vec3 normal,
) => [
  for (final loop in sectionCut(vertices, faces, origin, normal))
    [for (final corner in loop.corners) corner.point],
];

/// A corner of a section: its [point], and every edge of the solid whose
/// cut it is, each as its two ends in index order. One edge, but for a
/// plane through a corner of the solid, where the cuts of the edges
/// there are one point.
class SectionLoopCorner {
  SectionLoopCorner(this.point, this.edges);

  final Vec3 point;
  final List<(int, int)> edges;
}

/// One loop of a section, with where each part of it is on the solid
/// (intent 020): [corners] in order, and in [faces] the face the side
/// from each corner to the next runs in, as an index into the solid's
/// faces.
class SectionLoop {
  SectionLoop(this.corners, this.faces);

  final List<SectionLoopCorner> corners;
  final List<int> faces;
}

/// [sectionLoops] with its names kept: the same loops, to the bit, each
/// corner knowing its edges of the solid and each side its face.
List<SectionLoop> sectionCut(
  List<Vec3> vertices,
  List<List<int>> faces,
  Vec3 origin,
  Vec3 normal,
) {
  final heights = [for (final v in vertices) (v - origin).dot(normal)];
  final above = _loops(vertices, faces, heights, normal, zeroIsAbove: true);
  return above.isNotEmpty
      ? above
      : _loops(vertices, faces, heights, normal, zeroIsAbove: false);
}

List<SectionLoop> _loops(
  List<Vec3> vertices,
  List<List<int>> faces,
  List<double> heights,
  Vec3 normal, {
  required bool zeroIsAbove,
}) {
  bool isAbove(int i) => zeroIsAbove ? heights[i] >= 0 : heights[i] > 0;

  // The cut of an edge, named by its two ends in index order so that
  // both faces at the edge compute the same point, to the bit.
  final cuts = <(int, int), Vec3>{};
  Vec3 cut((int, int) edge) => cuts.putIfAbsent(edge, () {
    final (i, j) = edge;
    final hi = heights[i];
    final hj = heights[j];
    if (hi == 0) {
      return vertices[i];
    }
    if (hj == 0) {
      return vertices[j];
    }
    return vertices[i] + (vertices[j] - vertices[i]) * (hi / (hi - hj));
  });

  // Each face contributes the stretches of the plane inside it: its cut
  // edges, in order along the line the two planes share, taken in pairs.
  final next = <(int, int), List<(int, int)>>{};
  final faceOf = <((int, int), (int, int)), int>{};
  void link((int, int) a, (int, int) b, int face) {
    next.putIfAbsent(a, () => []).add(b);
    next.putIfAbsent(b, () => []).add(a);
    faceOf[(a, b)] = face;
    faceOf[(b, a)] = face;
  }

  for (var f = 0; f < faces.length; f++) {
    final face = faces[f];
    final crossed = <(int, int)>[];
    for (var k = 0; k < face.length; k++) {
      final i = face[k];
      final j = face[(k + 1) % face.length];
      if (isAbove(i) != isAbove(j)) {
        crossed.add(i < j ? (i, j) : (j, i));
      }
    }
    if (crossed.length < 2) {
      continue;
    }
    if (crossed.length > 2) {
      // A face that is not convex can be crossed more than once: order
      // the cuts along the line of the two planes.
      final faceNormal = _newell([for (final i in face) vertices[i]]);
      final along = normal.cross(faceNormal);
      crossed.sort((a, b) => cut(a).dot(along).compareTo(cut(b).dot(along)));
    }
    for (var k = 0; k + 1 < crossed.length; k += 2) {
      link(crossed[k], crossed[k + 1], f);
    }
  }

  // Two cuts are one corner when they are closer than rounding can
  // tell apart at the solid's size. A plane *built* through a corner of
  // the solid — through a point glued there — is through it only to the
  // last bit, so the cuts of the edges at that corner land a few ulps
  // apart instead of on each other; without this the section would
  // count a side of length 1e-16.
  var extent = 0.0;
  for (final v in vertices) {
    extent = math.max(
      extent,
      math.max(v.x.abs(), math.max(v.y.abs(), v.z.abs())),
    );
  }
  final merge = sectionMergeEpsilon * (1 + extent);

  final loops = <SectionLoop>[];
  final visited = <(int, int)>{};
  for (final start in next.keys) {
    if (!visited.add(start)) {
      continue;
    }
    final chain = [start];
    var previous = start;
    var current = next[start]!.first;
    var closed = false;
    while (true) {
      if (current == start) {
        closed = true;
        break;
      }
      if (!visited.add(current)) {
        break;
      }
      chain.add(current);
      final neighbours = next[current]!;
      final onward = neighbours.length < 2
          ? null
          : (neighbours[0] == previous ? neighbours[1] : neighbours[0]);
      if (onward == null) {
        break;
      }
      previous = current;
      current = onward;
    }
    // A closed surface gives closed chains. A chain left open is a mesh
    // that was not one; it bounds nothing and is no section.
    if (!closed) {
      continue;
    }
    // Beside each corner, the face of the side that arrives at it.
    final corners = <SectionLoopCorner>[];
    final arriving = <int>[];
    for (var k = 0; k < chain.length; k++) {
      final edge = chain[k];
      final p = cut(edge);
      if (corners.isEmpty || corners.last.point.distanceTo(p) > merge) {
        corners.add(SectionLoopCorner(p, [edge]));
        arriving.add(
          faceOf[(chain[(k + chain.length - 1) % chain.length], edge)]!,
        );
      } else {
        corners.last.edges.add(edge);
      }
    }
    while (corners.length > 1 &&
        corners.first.point.distanceTo(corners.last.point) <= merge) {
      final last = corners.removeLast();
      corners.first.edges.addAll(last.edges);
      arriving[0] = arriving.removeLast();
    }
    if (corners.length < 3) {
      continue;
    }
    final count = corners.length;
    final points = [for (final corner in corners) corner.point];
    if (_newell(points).dot(normal) < 0) {
      loops.add(
        SectionLoop(corners.reversed.toList(), [
          for (var k = 0; k < count; k++) arriving[count - 1 - k],
        ]),
      );
    } else {
      loops.add(
        SectionLoop(corners, [
          for (var k = 0; k < count; k++) arriving[(k + 1) % count],
        ]),
      );
    }
  }
  return loops;
}

/// Newell's normal of a loop: twice its vector area. Zero for a loop
/// with no area.
Vec3 _newell(List<Vec3> loop) {
  var n = Vec3.zero;
  for (var i = 0; i < loop.length; i++) {
    n += loop[i].cross(loop[(i + 1) % loop.length]);
  }
  return n;
}

/// Two cut points closer than this, relative to the solid's size, are
/// one corner of the section.
const double sectionMergeEpsilon = 1e-12;

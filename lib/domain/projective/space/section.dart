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

/// One side of a polyhedron cut by a plane (intent 021): a closed mesh
/// again, so it is a solid to draw, to measure and to cut.
///
/// [loops] index into [vertices]. Each loop was clipped from a loop of
/// the solid, in that loop's own direction, or is part of the cut face;
/// [loopFaces] says which face it belongs to. A face that is not convex
/// can be left in several loops, and so can the cut face of a solid that
/// is not convex.
///
/// [names] has a number for each vertex that does not change while the
/// plane moves: see [cutVertexName].
class PolyhedronCut {
  PolyhedronCut(this.vertices, this.names, this.loops, this.loopFaces);

  final List<Vec3> vertices;
  final List<int> names;
  final List<List<int>> loops;
  final List<int> loopFaces;

  /// Each edge of the mesh once, as a pair of indices in order.
  late final List<(int, int)> edges = () {
    final seen = <(int, int)>{};
    for (final loop in loops) {
      for (var k = 0; k < loop.length; k++) {
        final i = loop[k];
        final j = loop[(k + 1) % loop.length];
        seen.add(i < j ? (i, j) : (j, i));
      }
    }
    return List<(int, int)>.unmodifiable(seen);
  }();
}

/// The name of the vertex where the edge between faces [g] and [h] meets
/// the cut face [k], counted from zero: a number of the three alone.
///
/// A cut face is numbered after every face its solid has, so `g ≤ h < k`
/// once the two are put in order, and the triples are counted in the
/// combinatorial order: all those of a smaller `k` first. Three planes
/// meet in one point, so two vertices of one solid never share a name,
/// and a part of a part, whose cut face has the next number, never
/// repeats one of its solid's.
int cutVertexName(int g, int h, int k) {
  final low = math.min(g, h);
  final high = math.max(g, h);
  return (k - 1) * k * (k + 1) ~/ 6 + high * (high + 1) ~/ 2 + low;
}

/// The part of a polyhedron on one side of a plane, or null when nothing
/// of it is there: [side] is +1 for the side [normal] points to and −1
/// for the other.
///
/// The classing of the vertices and the cut points are [sectionCut]'s,
/// to the bit, so the part's cut face is the section and never beside
/// it: zero counts as above when that finds a section, as below when
/// only that does. A plane that misses the solid, or only touches it,
/// leaves the solid whole on the side it reaches farthest into and
/// nothing on the other. A side is nothing when no vertex is strictly
/// on it, so a plane that holds a face leaves no flat part behind.
///
/// [faceOfLoop] gives the face each loop of [faces] belongs to and
/// [names] the name of each vertex, both the identity when left out;
/// [faceCount] is how many faces the solid has, which is the number the
/// cut face gets, and [nameBase] is above every name of a vertex that
/// was never cut ([cutVertexName] is added to it).
PolyhedronCut? cutPolyhedron(
  List<Vec3> vertices,
  List<List<int>> faces,
  Vec3 origin,
  Vec3 normal, {
  required int side,
  required int faceCount,
  required int nameBase,
  List<int>? faceOfLoop,
  List<int>? names,
}) {
  final heights = [for (final v in vertices) (v - origin).dot(normal)];
  if (!heights.any((h) => side > 0 ? h > 0 : h < 0)) {
    return null;
  }
  int faceOf(int loop) => faceOfLoop == null ? loop : faceOfLoop[loop];
  int nameOf(int vertex) => names == null ? vertex : names[vertex];

  bool zeroIsAbove;
  if (_loops(vertices, faces, heights, normal, zeroIsAbove: true).isNotEmpty) {
    zeroIsAbove = true;
  } else if (_loops(
    vertices,
    faces,
    heights,
    normal,
    zeroIsAbove: false,
  ).isNotEmpty) {
    zeroIsAbove = false;
  } else {
    // No section: the solid is whole, on the side it reaches farthest
    // into. A corner that pokes through by less than rounding can tell
    // is not a part.
    var farthest = 0.0;
    for (final h in heights) {
      if (h.abs() > farthest.abs()) {
        farthest = h;
      }
    }
    if ((farthest > 0) != (side > 0)) {
      return null;
    }
    return PolyhedronCut(
      vertices,
      [for (var i = 0; i < vertices.length; i++) nameOf(i)],
      faces,
      [for (var f = 0; f < faces.length; f++) faceOf(f)],
    );
  }
  bool isAbove(int i) => zeroIsAbove ? heights[i] >= 0 : heights[i] > 0;
  bool isKept(int i) => isAbove(i) == (side > 0);

  // As in [_loops], word for word: the same point to the bit.
  Vec3 cutPoint((int, int) edge) {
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
  }

  final points = <Vec3>[];
  final outNames = <int>[];
  final keptIndex = <int, int>{};
  for (var i = 0; i < vertices.length; i++) {
    if (isKept(i)) {
      keptIndex[i] = points.length;
      points.add(vertices[i]);
      outNames.add(nameOf(i));
    }
  }
  // The faces at each cut edge name its cut vertex.
  final facesAt = <(int, int), List<int>>{};
  for (var f = 0; f < faces.length; f++) {
    final face = faces[f];
    for (var k = 0; k < face.length; k++) {
      final i = face[k];
      final j = face[(k + 1) % face.length];
      if (isAbove(i) != isAbove(j)) {
        facesAt.putIfAbsent(i < j ? (i, j) : (j, i), () => []).add(faceOf(f));
      }
    }
  }
  final cutIndex = <(int, int), int>{};
  int cutVertex((int, int) edge) => cutIndex.putIfAbsent(edge, () {
    final at = facesAt[edge]!;
    points.add(cutPoint(edge));
    outNames.add(nameBase + cutVertexName(at.first, at.last, faceCount));
    return points.length - 1;
  });

  final loops = <List<int>>[];
  final loopFaces = <int>[];
  // The stretches of the plane inside the faces: the edges of the cut
  // face, each from one cut vertex to another.
  final links = <int, List<int>>{};

  for (var f = 0; f < faces.length; f++) {
    final face = faces[f];
    // Round the loop: each kept vertex, and a cut where the loop
    // crosses the plane, leaving the side or coming back to it.
    final nodes = <int>[];
    final leaves = <int>{};
    final crossed = <(int, int)>[];
    for (var k = 0; k < face.length; k++) {
      final i = face[k];
      final j = face[(k + 1) % face.length];
      if (isKept(i)) {
        nodes.add(keptIndex[i]!);
      }
      if (isAbove(i) != isAbove(j)) {
        final edge = i < j ? (i, j) : (j, i);
        final at = cutVertex(edge);
        nodes.add(at);
        crossed.add(edge);
        if (isKept(i)) {
          leaves.add(at);
        }
      }
    }
    if (nodes.isEmpty) {
      continue;
    }
    if (crossed.length < 2) {
      loops.add(nodes);
      loopFaces.add(faceOf(f));
      continue;
    }
    if (crossed.length > 2) {
      final faceNormal = _newell([for (final i in face) vertices[i]]);
      final along = normal.cross(faceNormal);
      crossed.sort(
        (a, b) => cutPoint(a).dot(along).compareTo(cutPoint(b).dot(along)),
      );
    }
    final partner = <int, int>{};
    for (var k = 0; k + 1 < crossed.length; k += 2) {
      final a = cutIndex[crossed[k]]!;
      final b = cutIndex[crossed[k + 1]]!;
      partner[a] = b;
      partner[b] = a;
      links.putIfAbsent(a, () => []).add(b);
      links.putIfAbsent(b, () => []).add(a);
    }
    // Where the loop leaves the side it comes back at the other end of
    // that stretch of the plane.
    final next = <int, int>{};
    for (var k = 0; k < nodes.length; k++) {
      final a = nodes[k];
      next[a] = leaves.contains(a)
          ? (partner[a] ?? nodes[(k + 1) % nodes.length])
          : nodes[(k + 1) % nodes.length];
    }
    final visited = <int>{};
    for (final start in nodes) {
      if (visited.contains(start)) {
        continue;
      }
      final loop = <int>[];
      int? at = start;
      while (at != null && visited.add(at)) {
        loop.add(at);
        at = next[at];
      }
      if (at == start && loop.length >= 3) {
        loops.add(loop);
        loopFaces.add(faceOf(f));
      }
    }
  }

  // The cut face: the links chained into loops.
  final visited = <int>{};
  for (final start in links.keys) {
    if (visited.contains(start)) {
      continue;
    }
    final loop = <int>[];
    int? previous;
    int? at = start;
    while (at != null && visited.add(at)) {
      loop.add(at);
      final around = links[at]!;
      final onward = around.length < 2
          ? null
          : (around[0] == previous ? around[1] : around[0]);
      previous = at;
      at = onward;
    }
    if (at == start && loop.length >= 3) {
      // Counter-clockwise seen from the side the normal points to, as
      // the section's loops are: the cut face's own sense, whatever
      // order the links came in.
      final turn = _newell([for (final i in loop) points[i]]).dot(normal);
      loops.add(turn < 0 ? loop.reversed.toList() : loop);
      loopFaces.add(faceCount);
    }
  }
  return PolyhedronCut(points, outNames, loops, loopFaces);
}

/// The volume a closed mesh holds, with no face asked which way it
/// looks (intent 021).
///
/// The loops are given a common sense by walking from one to the next
/// across each edge two of them share, and the divergence theorem does
/// the rest: `Σ vector area · corner ⁄ 3`, whose sign is the sense the
/// walk happened to start with. Each connected piece is summed apart
/// and counted by its size, so a mesh in several pieces, as a part of a
/// solid that is not convex can be, is the sum of them. An edge that
/// more than two loops meet at, where two pieces touch, carries no
/// sense across.
double meshVolume(List<Vec3> vertices, List<List<int>> loops) {
  if (loops.isEmpty) {
    return 0;
  }
  // For each edge, the loops on it and whether each runs it low to high.
  final at = <(int, int), List<(int, bool)>>{};
  for (var l = 0; l < loops.length; l++) {
    final loop = loops[l];
    for (var k = 0; k < loop.length; k++) {
      final i = loop[k];
      final j = loop[(k + 1) % loop.length];
      at.putIfAbsent(i < j ? (i, j) : (j, i), () => []).add((l, i < j));
    }
  }
  final across = List.generate(loops.length, (_) => <(int, bool)>[]);
  for (final pair in at.values) {
    if (pair.length == 2 && pair[0].$1 != pair[1].$1) {
      // Two loops agree when they run their common edge opposite ways.
      final agree = pair[0].$2 != pair[1].$2;
      across[pair[0].$1].add((pair[1].$1, agree));
      across[pair[1].$1].add((pair[0].$1, agree));
    }
  }
  final reference = vertices[loops.first.first];
  double flux(List<int> loop) {
    var area = Vec3.zero;
    final first = vertices[loop.first] - reference;
    for (var k = 1; k + 1 < loop.length; k++) {
      area += (vertices[loop[k]] - reference - first).cross(
        vertices[loop[k + 1]] - reference - first,
      );
    }
    return area.dot(first) / 6;
  }

  final sense = List<int>.filled(loops.length, 0);
  var total = 0.0;
  for (var start = 0; start < loops.length; start++) {
    if (sense[start] != 0) {
      continue;
    }
    sense[start] = 1;
    final queue = [start];
    var sum = 0.0;
    while (queue.isNotEmpty) {
      final l = queue.removeLast();
      sum += sense[l] * flux(loops[l]);
      for (final (other, agree) in across[l]) {
        if (sense[other] == 0) {
          sense[other] = agree ? sense[l] : -sense[l];
          queue.add(other);
        }
      }
    }
    total += sum.abs();
  }
  return total;
}

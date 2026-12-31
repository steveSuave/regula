// Intent 021: one side of a solid cut by a plane, as a mesh, and the
// volume a mesh holds.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/section.dart';

/// The cube [0, a]³: 0–3 the bottom, 4–7 over them.
List<Vec3> _cube(double a) => [
  Vec3(0, 0, 0),
  Vec3(a, 0, 0),
  Vec3(a, a, 0),
  Vec3(0, a, 0),
  Vec3(0, 0, a),
  Vec3(a, 0, a),
  Vec3(a, a, a),
  Vec3(0, a, a),
];

const _cubeFaces = [
  [0, 1, 2, 3],
  [4, 5, 6, 7],
  [0, 1, 5, 4],
  [1, 2, 6, 5],
  [2, 3, 7, 6],
  [3, 0, 4, 7],
];

/// A prism over a star-shaped base of [n] corners, or a pyramid.
(List<Vec3>, List<List<int>>) _solid(
  math.Random random,
  int n, {
  required bool pyramid,
}) {
  final base = [
    for (var i = 0; i < n; i++)
      () {
        final angle = 2 * math.pi * (i + 0.8 * random.nextDouble()) / n;
        final r = i.isEven
            ? 1.4 + 0.6 * random.nextDouble()
            : 0.3 + 0.5 * random.nextDouble();
        return Vec3(r * math.cos(angle), r * math.sin(angle), 0);
      }(),
  ];
  final rise = Vec3(
    random.nextDouble() - 0.5,
    random.nextDouble() - 0.5,
    1 + random.nextDouble(),
  );
  if (pyramid) {
    return (
      [...base, rise],
      [
        [for (var i = 0; i < n; i++) i],
        for (var i = 0; i < n; i++) [i, (i + 1) % n, n],
      ],
    );
  }
  return (
    [...base, for (final p in base) p + rise],
    [
      [for (var i = 0; i < n; i++) i],
      [for (var i = 0; i < n; i++) n + i],
      for (var i = 0; i < n; i++) [i, (i + 1) % n, n + (i + 1) % n, n + i],
    ],
  );
}

Vec3 _vectorArea(List<Vec3> loop) {
  var n = Vec3.zero;
  for (var i = 1; i + 1 < loop.length; i++) {
    n += (loop[i] - loop[0]).cross(loop[i + 1] - loop[0]);
  }
  return n * 0.5;
}

double _surface(PolyhedronCut? cut, {int? only, int? except}) {
  if (cut == null) {
    return 0;
  }
  var sum = 0.0;
  for (var l = 0; l < cut.loops.length; l++) {
    if ((only == null || cut.loopFaces[l] == only) &&
        cut.loopFaces[l] != except) {
      sum += _vectorArea([for (final i in cut.loops[l]) cut.vertices[i]]).norm;
    }
  }
  return sum;
}

double _volume(PolyhedronCut? cut) =>
    cut == null ? 0 : meshVolume(cut.vertices, cut.loops);

PolyhedronCut? _side(
  List<Vec3> vertices,
  List<List<int>> faces,
  Vec3 origin,
  Vec3 normal,
  int side,
) => cutPolyhedron(
  vertices,
  faces,
  origin,
  normal,
  side: side,
  faceCount: faces.length,
  nameBase: vertices.length,
);

void main() {
  group('meshVolume', () {
    test('a cube, whichever way its faces run', () {
      expect(meshVolume(_cube(2), _cubeFaces), closeTo(8, 1e-12));
      expect(
        meshVolume(_cube(2), [
          for (final face in _cubeFaces.indexed)
            face.$1.isEven ? face.$2 : face.$2.reversed.toList(),
        ]),
        closeTo(8, 1e-12),
      );
    });

    test('far from the origin', () {
      final far = [for (final v in _cube(2)) v + const Vec3(1e6, -3e6, 2e6)];
      expect(meshVolume(far, _cubeFaces), closeTo(8, 1e-9));
    });

    test('two cubes apart are the sum, and so are two that share an edge', () {
      for (final shift in const [Vec3(5, 0, 0), Vec3(1, 1, 0)]) {
        final vertices = [..._cube(1), for (final v in _cube(1)) v + shift];
        final loops = [
          ..._cubeFaces,
          for (final face in _cubeFaces) [for (final i in face) i + 8],
        ];
        expect(meshVolume(vertices, loops), closeTo(2, 1e-12));
      }
    });

    test('no loops hold nothing', () {
      expect(meshVolume(const [], const []), 0);
    });
  });

  group('cutPolyhedron', () {
    final cube = _cube(2);

    test('a cube through the three corners next to one corner is 1 : 5', () {
      const origin = Vec3(2, 0, 0);
      final normal = (const Vec3(0, 2, 0) - origin).cross(
        const Vec3(0, 0, 2) - origin,
      );
      final corner = _side(cube, _cubeFaces, origin, normal, -1);
      final rest = _side(cube, _cubeFaces, origin, normal, 1);
      final small = math.min(_volume(corner), _volume(rest));
      final large = math.max(_volume(corner), _volume(rest));
      expect(small, closeTo(8 / 6, 1e-12));
      expect(large, closeTo(8 * 5 / 6, 1e-12));
    });

    test('a pyramid at half its height is 1 : 7', () {
      final vertices = [
        const Vec3(0, 0, 0),
        const Vec3(3, 0, 0),
        const Vec3(3, 2, 0),
        const Vec3(0, 2, 0),
        const Vec3(1, 1, 4),
      ];
      final faces = [
        [0, 1, 2, 3],
        for (var i = 0; i < 4; i++) [i, (i + 1) % 4, 4],
      ];
      const origin = Vec3(0, 0, 2);
      const normal = Vec3(0, 0, 1);
      final top = _side(vertices, faces, origin, normal, 1)!;
      final frustum = _side(vertices, faces, origin, normal, -1)!;
      expect(_volume(top), closeTo(1, 1e-12));
      expect(_volume(frustum), closeTo(7, 1e-12));
      // The frustum: base, four sides, and the cut face numbered after
      // them.
      expect(frustum.loops, hasLength(6));
      expect(frustum.loopFaces.toSet(), {0, 1, 2, 3, 4, 5});
      expect(frustum.vertices, hasLength(8));
      expect(frustum.edges, hasLength(12));
      expect(_surface(frustum, only: 5), closeTo(1.5, 1e-12));
    });

    test('the two sides add up to the whole, in volume and in surface, and '
        'the cut face is the section to the bit', () {
      final random = math.Random(21);
      var cut = 0;
      var pieces = 0;
      for (var trial = 0; trial < 2000; trial++) {
        final (vertices, faces) = _solid(
          random,
          trial % 4 < 2 ? 3 + random.nextInt(6) : 6 + 2 * random.nextInt(3),
          pyramid: trial.isOdd,
        );
        final origin = Vec3(
          random.nextDouble() - 0.5,
          random.nextDouble() - 0.5,
          1.4 * random.nextDouble(),
        );
        final normal = Vec3(
          random.nextDouble() - 0.5,
          random.nextDouble() - 0.5,
          random.nextDouble() - 0.5,
        );
        final whole = meshVolume(vertices, faces);
        final above = _side(vertices, faces, origin, normal, 1);
        final below = _side(vertices, faces, origin, normal, -1);
        expect(
          _volume(above) + _volume(below),
          closeTo(whole, 1e-12 * (1 + whole)),
        );
        final section = sectionCut(vertices, faces, origin, normal);
        var sectionArea = 0.0;
        final corners = <Vec3>{};
        for (final loop in section) {
          final points = [for (final c in loop.corners) c.point];
          sectionArea += _vectorArea(points).norm;
          corners.addAll(points);
        }
        if (section.isEmpty) {
          expect(above == null || below == null, isTrue);
          continue;
        }
        cut++;
        if (section.length > 1) {
          pieces++;
        }
        final cap = faces.length;
        for (final part in [above!, below!]) {
          expect(_surface(part, only: cap), closeTo(sectionArea, 1e-12));
          final onCut = {
            for (var l = 0; l < part.loops.length; l++)
              if (part.loopFaces[l] == cap)
                for (final i in part.loops[l]) part.vertices[i],
          };
          // Every corner of the section is a vertex of the cut face, the
          // same number to the bit.
          expect(onCut.containsAll(corners), isTrue);
          // And each name is on one vertex only.
          expect(part.names.toSet(), hasLength(part.names.length));
        }
        final surface = _surface(
          PolyhedronCut(vertices, const [], faces, [
            for (var f = 0; f < faces.length; f++) f,
          ]),
        );
        expect(
          _surface(above, except: cap) + _surface(below, except: cap),
          closeTo(surface, 1e-11 * (1 + surface)),
        );
      }
      expect(cut, greaterThan(1200));
      expect(pieces, greaterThan(30));
    });

    test('a plane that misses leaves the whole on one side and nothing on '
        'the other', () {
      const origin = Vec3(0, 0, 5);
      const normal = Vec3(0, 0, 1);
      expect(_side(cube, _cubeFaces, origin, normal, 1), isNull);
      final whole = _side(cube, _cubeFaces, origin, normal, -1)!;
      expect(whole.vertices, cube);
      expect(whole.loops, _cubeFaces);
      expect(whole.names, [0, 1, 2, 3, 4, 5, 6, 7]);
    });

    test('a plane that holds a face leaves no flat part', () {
      const origin = Vec3(0, 0, 2);
      for (final normal in const [Vec3(0, 0, 1), Vec3(0, 0, -1)]) {
        final up = normal.z > 0 ? 1 : -1;
        expect(_side(cube, _cubeFaces, origin, normal, up), isNull);
        expect(
          _volume(_side(cube, _cubeFaces, origin, normal, -up)),
          closeTo(8, 1e-12),
        );
      }
    });

    test('a plane through a corner of the solid: exactly, and a hair to '
        'either side', () {
      // Through corner 6 = (2, 2, 2), square to the cube's diagonal.
      const normal = Vec3(1, 1, 1);
      for (final off in const [0.0, 1e-15, -1e-15, 1e-6, -1e-6]) {
        final origin = Vec3(2 + off, 2, 2);
        final above = _side(cube, _cubeFaces, origin, normal, 1);
        final below = _side(cube, _cubeFaces, origin, normal, -1);
        expect(_volume(above) + _volume(below), closeTo(8, 1e-12));
        // Only a real sliver is a part: a corner of the cube of side
        // 1e-6 has a volume near 1e-18 ⁄ 6 times 27.
        if (off < -1e-7) {
          expect(_volume(above), greaterThan(0));
          expect(_volume(above), lessThan(1e-16));
        } else {
          expect(_volume(above), 0);
        }
      }
    });

    test('a plane through an edge of the cube and the one across', () {
      // The diagonal plane x = y: two triangular prisms.
      const origin = Vec3(0, 0, 0);
      const normal = Vec3(1, -1, 0);
      for (final side in const [1, -1]) {
        expect(
          _volume(_side(cube, _cubeFaces, origin, normal, side)),
          closeTo(4, 1e-12),
        );
      }
    });

    test('a U prism across both arms is one part in two pieces', () {
      // The U: two arms of width 1 on a bar of height 1, 3 wide and 3
      // tall, 1 deep.
      final base = [
        const Vec3(0, 0, 0),
        const Vec3(3, 0, 0),
        const Vec3(3, 3, 0),
        const Vec3(2, 3, 0),
        const Vec3(2, 1, 0),
        const Vec3(1, 1, 0),
        const Vec3(1, 3, 0),
        const Vec3(0, 3, 0),
      ];
      const n = 8;
      final vertices = [...base, for (final p in base) p + const Vec3(0, 0, 1)];
      final faces = [
        [for (var i = 0; i < n; i++) i],
        [for (var i = 0; i < n; i++) n + i],
        for (var i = 0; i < n; i++) [i, (i + 1) % n, n + (i + 1) % n, n + i],
      ];
      const origin = Vec3(0, 2, 0);
      const normal = Vec3(0, 1, 0);
      final arms = _side(vertices, faces, origin, normal, 1)!;
      final rest = _side(vertices, faces, origin, normal, -1)!;
      expect(_volume(arms), closeTo(2, 1e-12));
      expect(_volume(rest), closeTo(5, 1e-12));
      // Each end of the prism is left in two loops on the arms' side and
      // one on the other; the cut face is in two on both.
      int loopsOf(PolyhedronCut cut, int face) =>
          cut.loopFaces.where((f) => f == face).length;
      expect(loopsOf(arms, 0), 2);
      expect(loopsOf(arms, 1), 2);
      expect(loopsOf(arms, faces.length), 2);
      expect(loopsOf(rest, 0), 1);
      expect(loopsOf(rest, faces.length), 2);
    });

    test('a vertex keeps its name while the plane slides through the '
        'solid and back', () {
      final random = math.Random(4);
      final (vertices, faces) = _solid(random, 8, pyramid: false);
      const normal = Vec3(0.3, -0.2, 1);
      // Each name's first two places: it stays on the line through them.
      final seen = <int, List<Vec3>>{};
      final heights = [
        for (var k = -5; k <= 45; k++) k * 0.05,
        for (var k = 45; k >= -5; k--) k * 0.05 + 0.013,
      ];
      for (final height in heights) {
        final origin = Vec3(0, 0, height);
        final part = _side(vertices, faces, origin, normal, -1);
        if (part == null) {
          continue;
        }
        for (var i = 0; i < part.vertices.length; i++) {
          final name = part.names[i];
          final at = part.vertices[i];
          if (name < vertices.length) {
            // A vertex of the solid, under its own number.
            expect(at, vertices[name]);
            continue;
          }
          // A cut vertex: on the plane, and on the one edge of the
          // solid its name has always been on.
          expect((at - origin).dot(normal).abs(), lessThan(1e-12));
          final places = seen.putIfAbsent(name, () => []);
          if (places.length < 2) {
            places.add(at);
          } else {
            final along = places[1] - places[0];
            expect(
              (at - places[0]).cross(along).norm,
              lessThan(1e-12 * (1 + along.norm)),
            );
          }
        }
      }
      expect(seen.length, greaterThan(8));
    });

    test('a part is cut again, and its cut vertices get names of their '
        'own', () {
      const first = Vec3(0, 0, 1);
      final lower = _side(cube, _cubeFaces, first, const Vec3(0, 0, 1), -1)!;
      final again = cutPolyhedron(
        lower.vertices,
        lower.loops,
        const Vec3(1, 0, 0),
        const Vec3(1, 0, 0),
        side: -1,
        faceCount: 7,
        nameBase: 8,
        faceOfLoop: lower.loopFaces,
        names: lower.names,
      )!;
      expect(meshVolume(again.vertices, again.loops), closeTo(2, 1e-12));
      expect(again.loopFaces.toSet(), {0, 2, 4, 5, 6, 7});
      expect(again.names.toSet(), hasLength(again.names.length));
    });
  });

  test('cutVertexName counts the triples without a gap or a repeat', () {
    final seen = <int>{};
    for (var k = 1; k < 9; k++) {
      for (var h = 0; h < k; h++) {
        for (var g = 0; g <= h; g++) {
          expect(seen.add(cutVertexName(g, h, k)), isTrue);
          expect(cutVertexName(h, g, k), cutVertexName(g, h, k));
        }
      }
    }
    expect(seen.reduce(math.max), seen.length - 1);
  });
}

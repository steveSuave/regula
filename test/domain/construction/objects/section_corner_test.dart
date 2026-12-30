// Intent 020: a corner of a section as a point, named by where it is on
// the solid, and the two ends of a straight side.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

import '../../../kitchen_sink.dart';

void main() {
  group('on a cube', () {
    late Construction c;
    late Prism cube;
    late SectionPolygon section;
    late ThreePointPlane plane;
    // The cube's own axes from its vertex 0, each of length 2.
    late Vec3 origin;
    late List<Vec3> axes;

    /// A vertex in the cube's own coordinates, each 0 or 2.
    Vec3 inCube(Vec3 p) => Vec3(
      (p - origin).dot(axes[0]) / 2,
      (p - origin).dot(axes[1]) / 2,
      (p - origin).dot(axes[2]) / 2,
    );
    double sumOf(int vertex) {
      final at = inCube(cube.spaceVertices![vertex]);
      return at.x + at.y + at.z;
    }

    /// Moves the plane to x + y + z = s in the cube's coordinates.
    void slide(double s) {
      for (var k = 0; k < 3; k++) {
        final at = origin + axes[k] * (s / 2);
        c
          ..moveFreePoint('w$k', Vec2(at.x, at.y))
          ..setPointHeight('w$k', at.z);
      }
    }

    setUp(() {
      var ids = 0;
      String newId() => 'n${ids++}';
      c = Construction();
      final tool = CubeTool(newId: newId)
        ..onInput(ToolInput(Vec2.zero, objects: c.objects));
      (tool.onInput(
        ToolInput(const Vec2(2, 0), objects: c.objects),
      ) as ToolCommitted).command.apply(c);
      cube = c.objects.whereType<Prism>().single;
      final vertices = cube.spaceVertices!;
      origin = vertices[0];
      // The three vertices one edge from vertex 0.
      axes = [
        for (final (i, j) in cube.edges)
          if (i == 0)
            vertices[j] - origin
          else if (j == 0)
            vertices[i] - origin,
      ];
      expect(axes, hasLength(3));
      final points = [
        for (var k = 0; k < 3; k++)
          FreePoint(id: 'w$k', position: Vec2(k + 1.0, 7)),
      ];
      plane = ThreePointPlane(
        id: 'w',
        point1: points[0],
        point2: points[1],
        point3: points[2],
      );
      section = SectionPolygon(id: 's', plane: plane, solid: cube);
      points.forEach(c.add);
      c
        ..add(plane)
        ..add(section);
    });

    test('a corner is on its edge exactly while the plane cuts that edge, '
        'through every shape from triangle to hexagon and back, and never '
        'answers from another edge', () {
      final corners = {
        for (final (i, j) in cube.edges)
          (i, j): SectionCorner(
            id: 'c$i-$j',
            section: section,
            name: SectionCornerName.edge(i, j),
          ),
      };
      corners.values.forEach(c.add);
      final counts = <int>{};
      for (var step = 25; step <= 575; step++) {
        final s = step / 100;
        if (step % 200 == 0) {
          continue; // Through corners of the cube: the next test.
        }
        slide(s);
        expect(section.isDefined, isTrue, reason: 's = $s');
        var defined = 0;
        for (final MapEntry(key: (i, j), value: corner) in corners.entries) {
          final low = math.min(sumOf(i), sumOf(j));
          final cut = low < s && s < low + 2;
          expect(corner.isDefined, cut, reason: 'edge ($i, $j) at s = $s');
          if (!cut) {
            expect(corner.position, isNull);
            continue;
          }
          defined++;
          final from = cube.spaceVertices![sumOf(i) < sumOf(j) ? i : j];
          final to = cube.spaceVertices![sumOf(i) < sumOf(j) ? j : i];
          expect(
            corner.spacePosition!.distanceTo(
              from + (to - from) * ((s - low) / 2),
            ),
            lessThan(1e-12),
            reason: 'edge ($i, $j) at s = $s',
          );
          // It is one of the section's own vertices, to the bit.
          expect(section.polygonVertices, contains(corner.position));
        }
        expect(defined, section.sideCount);
        counts.add(defined);
      }
      expect(counts, {3, 6});
    });

    test('with the plane through three corners of the cube, each corner '
        'of the section is one point under one of the names that meet '
        'there', () {
      slide(2);
      expect(section.sideCount, 3);
      final named = section.corners;
      expect(named, hasLength(3));
      for (final (name, at) in named) {
        expect(section.cornerAt(name), at);
        expect(section.polygonVertices, contains(at));
      }
    });

    test('the side in a face is there for as long as the plane crosses '
        'the face, through the change of shape, with its two ends in '
        'one order', () {
      // Face by face: from the least to the greatest x + y + z of its
      // vertices.
      final sides = <int, (SectionCorner, SectionCorner, Segment)>{};
      for (var face = 0; face < cube.faces.length; face++) {
        final ends = [
          for (var k = 0; k < 2; k++)
            SectionCorner(
              id: 'e$face-$k',
              section: section,
              name: SectionCornerName.sideEnd(face, k),
            ),
        ];
        final side = Segment(id: 'side$face', point1: ends[0], point2: ends[1]);
        ends.forEach(c.add);
        c.add(side);
        sides[face] = (ends[0], ends[1], side);
      }
      final last = <int, Vec3>{};
      for (var step = 5; step <= 595; step++) {
        final s = step / 100;
        slide(s);
        for (final MapEntry(key: face, value: (from, to, side))
            in sides.entries) {
          final sums = [for (final i in cube.faces[face]) sumOf(i)];
          final low = sums.reduce(math.min);
          final crossed = low < s && s < low + 4;
          if (!crossed) {
            // On the boundary itself the classing decides; off it, gone.
            if (s < low - 1e-9 || s > low + 4 + 1e-9) {
              expect(side.isDefined, isFalse, reason: 'face $face, s = $s');
              last.remove(face);
            }
            continue;
          }
          expect(side.isDefined, isTrue, reason: 'face $face, s = $s');
          final a = from.spacePosition!;
          final b = to.spacePosition!;
          // In the face and in the cutting plane.
          final frame = cube.faceFrame(face)!;
          expect(frame.heightOf(a).abs(), lessThan(1e-12));
          expect(frame.heightOf(b).abs(), lessThan(1e-12));
          for (final p in [inCube(a), inCube(b)]) {
            expect(p.x + p.y + p.z, closeTo(s, 1e-12));
          }
          // The whole of the plane's stretch in the face.
          final reach = s - low <= 2 ? s - low : low + 4 - s;
          expect(a.distanceTo(b), closeTo(reach * math.sqrt(2), 1e-12));
          // The two ends do not change places.
          if (last[face] case final before?) {
            expect(a.distanceTo(before), lessThan(0.05));
          }
          last[face] = a;
        }
      }
    });

    test('a side end is scaffolding and a corner is not', () {
      final end = SectionCorner(
        id: 'e',
        section: section,
        name: const SectionCornerName.sideEnd(0, 0),
      );
      final corner = SectionCorner(
        id: 'k',
        section: section,
        name: const SectionCornerName.edge(1, 0),
      );
      expect(end.isInternal, isTrue);
      expect(end.attributes.visible, isFalse);
      expect(corner.isInternal, isFalse);
      expect(corner.attributes.visible, isTrue);
      expect(corner.name, const SectionCornerName.edge(0, 1));
      expect(corner.sheet, Sheet.of(plane));
      expect(objectKindLabel(corner), 'Corner of a section');
    });

    test('a corner goes undefined with its section and comes back', () {
      final (i, j) = cube.edges.firstWhere(
        (e) => math.min(sumOf(e.$1), sumOf(e.$2)) == 2,
      );
      final corner = SectionCorner(
        id: 'k',
        section: section,
        name: SectionCornerName.edge(i, j),
      );
      final other = FreePoint(id: 'o', position: const Vec2(9, 9));
      final distance = DistanceMeasurement(
        id: 'd',
        point1: corner,
        point2: other,
      );
      c
        ..add(corner)
        ..add(other)
        ..add(distance);
      slide(3);
      final there = corner.spacePosition!;
      expect(distance.value, isNotNull);
      slide(7);
      expect(section.isDefined, isFalse);
      expect(corner.isDefined, isFalse);
      expect(distance.value, isNull);
      slide(3);
      expect(corner.spacePosition, there);
      expect(distance.value, isNotNull);
    });

    test('a corner lies in the cutting plane and in the two faces at its '
        'edge; a side end in its face', () {
      slide(3);
      final (i, j) = cube.edges.first;
      final corner = SectionCorner(
        id: 'k',
        section: section,
        name: SectionCornerName.edge(i, j),
      );
      final end = SectionCorner(
        id: 'e',
        section: section,
        name: const SectionCornerName.sideEnd(2, 0),
      );
      expect(liesIn(corner, plane), corner.isDefined);
      var holding = 0;
      for (var face = 0; face < cube.faces.length; face++) {
        final facePlane = FacePlane(id: 'f$face', solid: cube, face: face);
        final atEdge =
            cube.faces[face].contains(i) && cube.faces[face].contains(j);
        expect(liesIn(corner, facePlane), atEdge);
        expect(liesIn(end, facePlane), face == 2);
        if (atEdge) {
          holding++;
        }
      }
      expect(holding, 2);
    });

    test('corners and a side survive a save, and an end nothing hangs '
        'from is not written', () {
      slide(3);
      final (i, j) = cube.edges.firstWhere(
        (e) => math.min(sumOf(e.$1), sumOf(e.$2)) == 2,
      );
      final ends = [
        for (var k = 0; k < 2; k++)
          SectionCorner(
            id: 'e$k',
            section: section,
            name: SectionCornerName.sideEnd(3, k),
          ),
      ];
      c
        ..add(
          SectionCorner(
            id: 'k',
            section: section,
            name: SectionCornerName.edge(i, j),
          ),
        )
        ..add(ends[0])
        ..add(ends[1])
        ..add(Segment(id: 'side', point1: ends[0], point2: ends[1]))
        ..add(
          SectionCorner(
            id: 'loose',
            section: section,
            name: const SectionCornerName.sideEnd(4, 0),
          ),
        );
      const viewport = ViewportState();
      final document = encodeDocument(c, viewport: viewport);
      final encoded = jsonEncode(document);
      expect(document['version'], 4);
      final written = [
        for (final o in document['objects'] as List)
          if ((o as Map)['type'] == 'SectionCorner') o['id'],
      ];
      expect(written, ['k', 'e0', 'e1']);
      final decoded = decodeDocument(
        jsonDecode(encoded) as Map<String, dynamic>,
      ).construction;
      for (final id in ['k', 'e0', 'e1']) {
        final again = decoded.byId(id)! as SectionCorner;
        final was = c.byId(id)! as SectionCorner;
        expect(again.name, was.name);
        expect(again.position, was.position);
        expect(again.isInternal, was.isInternal);
        expect(again.attributes.visible, was.attributes.visible);
      }
      expect((decoded.byId('side')! as Segment).isDefined, isTrue);
      expect(jsonEncode(encodeDocument(decoded, viewport: viewport)), encoded);
    });

    test('a file with a corner of no section, or of no known place, is '
        'refused', () {
      slide(3);
      c.add(
        SectionCorner(
          id: 'k',
          section: section,
          name: const SectionCornerName.edge(0, 1),
        ),
      );
      Map<String, dynamic> document() => jsonDecode(
        jsonEncode(encodeDocument(c, viewport: const ViewportState())),
      ) as Map<String, dynamic>;
      Map<String, dynamic> corner(Map<String, dynamic> d) =>
          (d['objects'] as List).firstWhere((o) => (o as Map)['id'] == 'k')
              as Map<String, dynamic>;

      final wrongParent = document();
      corner(wrongParent)['parents'] = ['w'];
      expect(() => decodeDocument(wrongParent), throwsFormatException);

      final wrongPlace = document();
      (corner(wrongPlace)['params'] as Map)['place'] = 'middle';
      expect(() => decodeDocument(wrongPlace), throwsFormatException);

      final noPair = document();
      (corner(noPair)['params'] as Map)['at'] = [1];
      expect(() => decodeDocument(noPair), throwsFormatException);
    });
  });

  group('on a prism over an L', () {
    test('a face the section crosses twice gives no side, and its other '
        'faces give theirs', () {
      const outline = [
        (0.0, 0.0),
        (3.0, 0.0),
        (3.0, 1.0),
        (1.0, 1.0),
        (1.0, 3.0),
        (0.0, 3.0),
      ];
      final base = [
        for (var i = 0; i < outline.length; i++)
          FreePoint(id: 'b$i', position: Vec2(outline[i].$1, outline[i].$2)),
      ];
      final top = RaisedPoint(id: 't', foot: base[0], height: 1);
      final prism = Prism(id: 'l', base: base, top: top);
      // x + y + 2z = 3.5: across both arms at the bottom, one stretch
      // through the body at the top, and one loop in all.
      final on = [
        FreePoint(id: 'w0', position: const Vec2(3.5, 0)),
        FreePoint(id: 'w1', position: const Vec2(0, 3.5)),
        FreePoint(id: 'w2', position: const Vec2(1.5, 0), height: 1),
      ];
      final plane = ThreePointPlane(
        id: 'w',
        point1: on[0],
        point2: on[1],
        point3: on[2],
      );
      final section = SectionPolygon(id: 's', plane: plane, solid: prism);
      expect(section.isDefined, isTrue);
      expect(section.sideCount, 9);
      Vec2? end(int face, int k) =>
          section.cornerAt(SectionCornerName.sideEnd(face, k));
      // Face 0 is the base, crossed twice; face 1 the far end, once.
      expect(end(0, 0), isNull);
      expect(end(0, 1), isNull);
      expect(end(1, 0), isNotNull);
      expect(
        end(1, 0)!.distanceTo(end(1, 1)!),
        closeTo(1.5 * math.sqrt(2), 1e-12),
      );
      expect(section.straightSides.map((s) => s.$1), isNot(contains(0)));
      expect(section.straightSides, hasLength(7));
      // Every corner still has its name.
      expect(section.corners, hasLength(9));
    });
  });

  group('on a cone and a cylinder', () {
    late Construction c;
    setUp(() => c = buildRoundSections());

    SectionCorner corner(String id, String section, SectionCornerName name) {
      final made = SectionCorner(id: id, section: c.byId(section)!, name: name);
      c.add(made);
      return made;
    }

    test('a parabola cut by the base has two rim corners and its chord, '
        'and no line of the side', () {
      final section = c.byId('parabola')! as RoundSection;
      final a = corner('a', 'parabola', const SectionCornerName.rim(0, 0));
      final b = corner('b', 'parabola', const SectionCornerName.rim(0, 1));
      final chord = section.cut!.edges.whereType<CutChord>().single;
      expect({a.position, b.position}, {chord.start, chord.end});
      for (var k = 0; k < 2; k++) {
        expect(
          corner(
            'e$k',
            'parabola',
            SectionCornerName.sideEnd(CutChord.baseChord, k),
          ).position,
          [a, b][k].position,
        );
        expect(
          corner(
            'l$k',
            'parabola',
            SectionCornerName.sideEnd(CutChord.sideLine0, k),
          ).isDefined,
          isFalse,
        );
      }
      expect(
        corner('far', 'parabola', const SectionCornerName.rim(1, 0)).isDefined,
        isFalse,
      );
      expect(section.corners, hasLength(2));
      expect(section.straightSides.single.$1, CutChord.baseChord);
    });

    test('a cone cut through its apex: three sides, the two lines of the '
        'side each the slant height', () {
      final section = c.byId('triangle')! as RoundSection;
      expect(section.straightSides, hasLength(3));
      final apex = (c.byId('ka')! as GeoPoint).spacePosition!;
      // A right cone of radius 80 and height 160.
      final slant = math.sqrt(80 * 80 + 160 * 160);
      for (var k = 0; k < 2; k++) {
        final from = corner(
          'f$k',
          'triangle',
          SectionCornerName.sideEnd(CutChord.sideLine0 + k, 0),
        );
        final to = corner(
          't$k',
          'triangle',
          SectionCornerName.sideEnd(CutChord.sideLine0 + k, 1),
        );
        final side = Segment(id: 'side$k', point1: from, point2: to);
        final length = DistanceMeasurement(id: 'd$k', point1: from, point2: to);
        c
          ..add(side)
          ..add(length);
        expect(to.spacePosition!.distanceTo(apex), lessThan(1e-9));
        expect(length.value, closeTo(slant, 1e-9));
        expect(from.position, section.cornerAt(SectionCornerName.rim(0, k)));
      }
    });

    test('a line of the side is gone when the plane leaves the apex, the '
        'rim corners stay, and it is back with the plane', () {
      final w = [
        FreePoint(id: 'w0', position: const Vec2(-120, 0), height: 160),
        FreePoint(id: 'w1', position: const Vec2(-160, -60)),
        FreePoint(id: 'w2', position: const Vec2(-60, 50)),
      ];
      final plane = ThreePointPlane(
        id: 'w',
        point1: w[0],
        point2: w[1],
        point3: w[2],
      );
      final section = RoundSection(
        id: 'mine',
        plane: plane,
        solid: c.byId('cone')! as GeoRoundSolid,
      );
      w.forEach(c.add);
      c
        ..add(plane)
        ..add(section);
      expect(section.cut!.kind, RoundCutKind.triangle);
      final line = corner(
        'line',
        'mine',
        const SectionCornerName.sideEnd(CutChord.sideLine0, 1),
      );
      final rim = corner('rim', 'mine', const SectionCornerName.rim(0, 0));
      final onRim = rim.spacePosition!;
      expect(line.isDefined, isTrue);
      c.setPointHeight('w0', 100);
      expect(section.cut!.kind, isNot(RoundCutKind.triangle));
      expect(line.isDefined, isFalse);
      expect(rim.spacePosition!.distanceTo(onRim), lessThan(1e-9));
      c.setPointHeight('w0', 160);
      expect(line.isDefined, isTrue);
    });

    test('a rim corner lies in the plane of the base', () {
      final rim = corner('rim', 'parabola', const SectionCornerName.rim(0, 0));
      final along = c.byId('along')! as GeoPlane;
      final upright = c.byId('upright')! as GeoPlane;
      expect(liesIn(rim, along), isTrue);
      expect(liesIn(rim, upright), isFalse);
    });

    test('it is not a corner of anything but a section', () {
      expect(
        () => SectionCorner(
          id: 'x',
          section: c.byId('cone')!,
          name: const SectionCornerName.rim(0, 0),
        ),
        throwsArgumentError,
      );
    });
  });
}

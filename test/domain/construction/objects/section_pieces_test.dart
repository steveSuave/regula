// Intent 020, stage C: a section in several pieces is one object.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/text_evaluator.dart';
import 'package:regula/domain/math/polygon_math.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/section_parts.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

import '../../../kitchen_sink.dart';

/// Whether [p] is strictly inside the loop [vertices], by ray casting.
bool _inside(List<Vec2> vertices, Vec2 p) {
  var inside = false;
  for (var i = 0, j = vertices.length - 1; i < vertices.length; j = i++) {
    final a = vertices[i];
    final b = vertices[j];
    if ((a.y > p.y) != (b.y > p.y) &&
        p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

void main() {
  const stretch = 1.118033988749895; // √1.25: the plane's slant.

  /// The plane y + z⁄2 = [c] of the U prism's fixture.
  void lower(Construction c, double to) {
    c
      ..moveFreePoint('w0', Vec2(-30, to))
      ..moveFreePoint('w1', Vec2(210, to))
      ..moveFreePoint('w2', Vec2(-30, to - 45));
  }

  /// The section's area by the solid's own account: the U's width at
  /// each height of the prism, along the slant.
  double areaAt(double c) {
    double width(double y) => y < 0 || y > 150 ? 0 : (y < 60 ? 180 : 120);
    const steps = 90000;
    var sum = 0.0;
    for (var i = 0; i < steps; i++) {
      sum += width(c - (i + 0.5) * 90 / steps / 2) * 90 / steps;
    }
    return sum * stretch;
  }

  test('across both arms of a U prism: two rectangles, one object, one '
      'area and one perimeter', () {
    final c = buildUPrismSection();
    final section = c.byId('pieces')! as SectionPolygon;
    expect(section.isDefined, isTrue);
    expect(section.pieceCount, 2);
    expect(section.sideCount, 8);
    expect(section.polygonLoops, hasLength(2));
    // A reader of one loop sees no polygon, in its sheet or in space.
    expect(section.polygonVertices, isNull);
    expect(section.spaceVertices, isNull);
    expect(objectKindLabel(section), 'Section (2 pieces)');
    for (final loop in section.polygonLoops) {
      expect(loop, hasLength(4));
      expect(polygonSignedArea(loop).abs(), closeTo(60 * 90 * stretch, 1e-9));
    }
    final area = c.byId('area')! as AreaMeasurement;
    final around = c.byId('around')! as LengthMeasurement;
    expect(area.value, closeTo(2 * 60 * 90 * stretch, 1e-9));
    expect(area.value, closeTo(areaAt(135), 1e-6));
    expect(around.value, closeTo(2 * (120 + 180 * stretch), 1e-9));
    // The area hangs between the pieces, in neither; the perimeter from
    // a corner of one.
    expect(
      section.polygonLoops.any((loop) => _inside(loop, area.anchor!)),
      isFalse,
    );
    expect(
      section.polygonLoops.expand((loop) => loop),
      contains(around.anchor),
    );
    final env = GeoObjectEnv({'s': section});
    expect(env.objectFunction('area', ['s']), area.value);
    expect(env.objectFunction('perimeter', ['s']), around.value);
  });

  test('lowered until the pieces join, and back: two, then one, with the '
      'area continuous through the join', () {
    final c = buildUPrismSection();
    final section = c.byId('pieces')! as SectionPolygon;
    final area = c.byId('area')! as AreaMeasurement;
    // The top edge of the cut passes the notch's floor at c = 105.
    for (final (at, pieces, sides) in [
      (135.0, 2, 8),
      (105.001, 2, 8),
      (104.999, 1, 8),
      (90.0, 1, 8),
      (104.999, 1, 8),
      (105.001, 2, 8),
      (135.0, 2, 8),
    ]) {
      lower(c, at);
      expect(section.pieceCount, pieces, reason: '$at');
      expect(section.sideCount, sides, reason: '$at');
      expect(section.polygonVertices == null, pieces == 2, reason: '$at');
      expect(area.value, closeTo(areaAt(at), 1e-5 * areaAt(at)), reason: '$at');
    }
    lower(c, 105.001);
    final above = area.value!;
    lower(c, 104.999);
    // Two thousandths lower: the join adds a sliver, not a step.
    expect((area.value! - above).abs(), lessThan(1));
    expect(objectKindLabel(section), 'Section (8 sides)');
    // Off the solid altogether, and back.
    lower(c, 400);
    expect(
      (section.isDefined, section.pieceCount, area.value),
      (false, 0, null),
    );
    expect(objectKindLabel(section), 'Section (none)');
    lower(c, 135);
    expect(section.pieceCount, 2);
  });

  test('a face crossed twice, once by each piece, names no side; every '
      'corner has its own edge, and the other faces give their sides', () {
    final c = buildUPrismSection();
    final section = c.byId('pieces')! as SectionPolygon;
    final corners = section.corners;
    expect(corners, hasLength(8));
    expect({for (final (name, _) in corners) name}, hasLength(8));
    for (final (name, at) in corners) {
      final corner = SectionCorner(
        id: 'k${name.a}-${name.b}',
        section: section,
        name: name,
      );
      c.add(corner);
      expect(corner.position, at);
    }
    // The base and the far end each hold a stretch of both pieces.
    Vec2? end(int face, int k) =>
        section.cornerAt(SectionCornerName.sideEnd(face, k));
    expect((end(0, 0), end(0, 1)), (null, null));
    expect((end(1, 0), end(1, 1)), (null, null));
    // The four upright faces the plane crosses, two to each arm.
    final sides = section.straightSides;
    expect(sides, hasLength(4));
    for (final (face, from, to) in sides) {
      expect(face, greaterThan(1));
      expect(from.distanceTo(to), closeTo(90 * stretch, 1e-9));
    }
    // And they are offered to a tap as the corners are.
    final offered = offeredSectionParts(c.objects);
    expect(offered.whereType<SectionCorner>(), isEmpty);
    expect(offered.whereType<GeoLine>(), hasLength(4));

    // Joined at the top: the far end is crossed once, below the notch,
    // and gives its side; the base still holds one stretch to each arm.
    lower(c, 90);
    expect(section.pieceCount, 1);
    expect((end(0, 0), end(0, 1)), (null, null));
    expect(end(1, 0)!.distanceTo(end(1, 1)!), closeTo(180, 1e-9));
    // Eight sides: the far end's, the two outer faces', the notch's
    // two walls and its floor; the base's two are the ones not named.
    expect(section.straightSides, hasLength(6));
  });

  test('pieces lie apart: on random prisms and pyramids over star bases '
      'no corner of one is inside another, and the area is their sum', () {
    final random = math.Random(20);
    var inPieces = 0;
    for (var trial = 0; trial < 1500; trial++) {
      final count = 6 + 2 * random.nextInt(3);
      final base = [
        for (var i = 0; i < count; i++)
          () {
            final reach =
                (i.isEven ? 1.0 : 0.25) * (0.8 + 0.4 * random.nextDouble());
            final turn = 2 * math.pi * (i + 0.3 * random.nextDouble()) / count;
            return FreePoint(
              id: 'b$i',
              position: Vec2(math.cos(turn), math.sin(turn)) * reach,
            );
          }(),
      ];
      final over = FreePoint(
        id: 't',
        position:
            Vec2(random.nextDouble() - 0.5, random.nextDouble() - 0.5) * 0.4,
        height: 0.6 + random.nextDouble(),
      );
      final solid = trial.isEven
          ? Prism(
              id: 'p',
              base: base,
              top: RaisedPoint(id: 'r', foot: base[0], height: 1),
            )
          : Pyramid(id: 'p', base: base, apex: over);
      final on = [
        for (var k = 0; k < 3; k++)
          FreePoint(
            id: 'w$k',
            position:
                Vec2(random.nextDouble() - 0.5, random.nextDouble() - 0.5) * 2,
            height: random.nextDouble(),
          ),
      ];
      final plane = ThreePointPlane(
        id: 'w',
        point1: on[0],
        point2: on[1],
        point3: on[2],
      );
      final section = SectionPolygon(id: 's', plane: plane, solid: solid);
      final loops = section.polygonLoops;
      expect(section.isDefined, loops.isNotEmpty);
      expect(section.polygonVertices, loops.length == 1 ? loops.single : null);
      if (loops.length < 2) {
        continue;
      }
      inPieces++;
      for (var i = 0; i < loops.length; i++) {
        expect(loops[i].length, greaterThanOrEqualTo(3));
        for (var j = 0; j < loops.length; j++) {
          if (i != j) {
            expect(
              loops[i].any((corner) => _inside(loops[j], corner)),
              isFalse,
              reason: 'trial $trial',
            );
          }
        }
      }
      expect(
        AreaMeasurement(id: 'a', subject: section).value,
        closeTo(
          loops.fold<double>(0, (sum, l) => sum + polygonSignedArea(l).abs()),
          1e-12,
        ),
      );
    }
    // Or the sweep tested nothing.
    expect(inPieces, greaterThan(40));
  });

  test('every other polygon has its one loop, or none', () {
    final corners = [
      FreePoint(id: 'a', position: Vec2.zero),
      FreePoint(id: 'b', position: const Vec2(4, 0)),
      FreePoint(id: 'c', position: const Vec2(0, 3)),
    ];
    final triangle = Polygon(id: 'p', vertices: corners);
    expect(triangle.polygonLoops.single, same(triangle.polygonVertices));
    final lifted = Polygon(
      id: 'q',
      vertices: [
        corners[0],
        corners[1],
        FreePoint(id: 'd', position: const Vec2(0, 3), height: 2),
      ],
    );
    expect(lifted.polygonVertices, isNull);
    expect(lifted.polygonLoops, isEmpty);
    expect(lifted.isDefined, isTrue);
    final c = buildCubeHexagon();
    final hexagon = c.byId('hex')! as SectionPolygon;
    expect(hexagon.polygonLoops.single, same(hexagon.polygonVertices));
    expect(hexagon.pieceCount, 1);
  });

  test('it is saved by its parents and read back in two pieces', () {
    final c = buildUPrismSection();
    final json = encodeDocument(c, viewport: const ViewportState());
    expect(json['version'], 4);
    final back = decodeDocument(
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
    ).construction;
    final section = back.byId('pieces')! as SectionPolygon;
    expect(section.pieceCount, 2);
    expect(
      (back.byId('area')! as GeoMeasurement).value,
      (c.byId('area')! as GeoMeasurement).value,
    );
    expect(
      (back.byId('around')! as GeoMeasurement).value,
      (c.byId('around')! as GeoMeasurement).value,
    );
  });
}

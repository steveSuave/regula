// Intent 020, stage B: the perimeter of a cross-section, as a
// measurement and in a text.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/text_evaluator.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

import '../../../kitchen_sink.dart';

void main() {
  test('the hexagon of a cube of side a reads 3a√2, in a measurement and '
      'in a text, from a corner of its own', () {
    final c = buildCubeHexagon();
    final section = c.byId('hex')! as SectionPolygon;
    final around = c.byId('around')! as LengthMeasurement;
    expect(around.subject, same(section));
    expect(around.value, closeTo(3 * 120 * math.sqrt2, 1e-9));
    expect(section.polygonVertices, contains(around.anchor));
    expect(around.sheet, section.sheet);
    expect(objectKindLabel(around), 'Perimeter');
    expect(
      GeoObjectEnv({'s': section}).objectFunction('perimeter', ['s']),
      around.value,
    );
    around.recompute(Absolute.hyperbolic);
    expect((around.value, around.anchor), (null, null));
  });

  test('it follows the plane through triangle and hexagon, is undefined '
      'with the section, and comes back', () {
    var ids = 0;
    final c = Construction();
    final tool = CubeTool(newId: () => 'n${ids++}')
      ..onInput(ToolInput(Vec2.zero, objects: c.objects));
    (tool.onInput(
      ToolInput(const Vec2(2, 0), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    final cube = c.objects.whereType<Prism>().single;
    final vertices = cube.spaceVertices!;
    final origin = vertices[0];
    final axes = <Vec3>[
      for (final (i, j) in cube.edges)
        if (i == 0) vertices[j] - origin else if (j == 0) vertices[i] - origin,
    ];
    final points = [
      for (var k = 0; k < 3; k++)
        FreePoint(id: 'w$k', position: Vec2(k + 1.0, 7)),
    ];
    final plane = ThreePointPlane(
      id: 'w',
      point1: points[0],
      point2: points[1],
      point3: points[2],
    );
    final section = SectionPolygon(id: 's', plane: plane, solid: cube);
    final around = LengthMeasurement(id: 'around', subject: section);
    points.forEach(c.add);
    c
      ..add(plane)
      ..add(section)
      ..add(around);

    /// Moves the plane to x + y + z = s in the cube's own coordinates,
    /// where its side is 2.
    void slide(double s) {
      for (var k = 0; k < 3; k++) {
        final at = origin + axes[k] * (s / 2);
        c
          ..moveFreePoint('w$k', Vec2(at.x, at.y))
          ..setPointHeight('w$k', at.z);
      }
    }

    slide(3);
    expect(section.sideCount, 6);
    expect(around.value, closeTo(6 * math.sqrt2, 1e-9));
    slide(1);
    expect(section.sideCount, 3);
    expect(around.value, closeTo(3 * math.sqrt2, 1e-9));
    slide(7);
    expect(section.isDefined, isFalse);
    expect(
      (around.value, around.anchor, around.isDefined),
      (null, null, false),
    );
    slide(3);
    expect(around.value, closeTo(6 * math.sqrt2, 1e-9));
  });

  test('a section of a cone or a cylinder reads its boundary: a parabola '
      'with its chord, a triangle\'s three sides, a whole ellipse', () {
    final c = buildRoundSections();
    for (final id in ['parabola', 'triangle', 'ellipse']) {
      final section = c.byId(id)! as RoundSection;
      final around = LengthMeasurement(id: 'around-$id', subject: section);
      c.add(around);
      final cut = section.cut!;
      expect(around.value, cut.perimeter, reason: id);
      // No shorter than the polyline through points of the boundary,
      // and no longer than by what a polyline that fine is short.
      final outline = cut.outline(1e-7);
      var along = 0.0;
      for (var i = 0; i < outline.length; i++) {
        along += outline[i].distanceTo(outline[(i + 1) % outline.length]);
      }
      expect(around.value! - along, inInclusiveRange(-1e-9, 1e-3), reason: id);
      // It hangs from the top of the boundary, a point of it.
      expect(around.anchor, cut.farthest(const Vec2(0, 1)), reason: id);
      expect(
        GeoObjectEnv({'s': section}).objectFunction('perimeter', ['s']),
        around.value,
      );
    }
    // The apex lowered into the base: no solid, no section, no number.
    c.setPointHeight('ka', 0);
    for (final id in ['parabola', 'triangle']) {
      final around = c.byId('around-$id')! as LengthMeasurement;
      expect((around.value, around.isDefined), (null, false), reason: id);
    }
    c.setPointHeight('ka', 120);
    expect((c.byId('around-triangle')! as GeoMeasurement).value, isNotNull);
  });

  test('a cone\'s triangle through its axis: the diameter and twice the '
      'slant height', () {
    final c = buildConeAxialSection();
    final around = c.byId('around')! as LengthMeasurement;
    expect(around.value, closeTo(160 + 2 * 80 * math.sqrt(5), 1e-9));
  });

  test('it is saved and read back, on both kinds of section', () {
    final c = buildCubeHexagon();
    final round = buildRoundSections();
    round.add(LengthMeasurement(id: 'around', subject: round.byId('ellipse')!));
    for (final original in [c, round]) {
      final json = encodeDocument(original, viewport: const ViewportState());
      expect(json['version'], 4);
      final decoded = decodeDocument(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      ).construction;
      final back = decoded.byId('around')! as LengthMeasurement;
      expect(back.subject, same(decoded.byId(back.subject.id)));
      expect(back.value, (original.byId('around')! as LengthMeasurement).value);
    }
  });

  test('a polygon that is not a section is still refused', () {
    final corners = [
      FreePoint(id: 'a', position: Vec2.zero),
      FreePoint(id: 'b', position: const Vec2(4, 0)),
      FreePoint(id: 'c', position: const Vec2(0, 3)),
    ];
    expect(
      () => LengthMeasurement(
        id: 'm',
        subject: Polygon(id: 'p', vertices: corners),
      ),
      throwsArgumentError,
    );
  });
}

// Intent 015: the section of a cone or a cylinder as an object.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/construction/text_evaluator.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/prover/hypotheses.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  /// A circle of radius 30 about the origin of the base plane.
  CircleCenterPoint base() => added(
    CircleCenterPoint(
      id: 'base',
      center: point('o', 0, 0),
      onCircle: point('r', 30, 0),
    ),
  );

  Cone cone() => added(Cone(id: 'k', base: base(), apex: point('a', 0, 0, 40)));

  Cylinder cylinder() =>
      added(Cylinder(id: 'y', base: base(), top: point('t', 0, 0, 40)));

  /// The plane through (x, 0) and (x, 10) at heights that [tilt] gives,
  /// so that moving its third point turns it.
  ThreePointPlane plane(double x, double height, double x3, double h3) => added(
    ThreePointPlane(
      id: 'pl',
      point1: point('p1', x, 0, height),
      point2: point('p2', x, 10, height),
      point3: point('p3', x3, 0, h3),
    ),
  );

  void moveTo(String id, double x, double y, double height) {
    c.moveFreePoint(id, Vec2(x, y));
    c.setPointHeight(id, height);
  }

  setUp(() => c = Construction());

  test('lies on the plane\'s sheet, and hangs from the plane and the '
      'solid', () {
    final solid = cone();
    final cutting = plane(0, 10, 100, 30);
    final section = added(RoundSection(id: 's', plane: cutting, solid: solid));
    expect(section.sheet, Sheet.of(cutting));
    expect(section.parents, [cutting, solid]);
    expect(section.isDefined, isTrue);
    expect(section.conic, isNotNull);
    expect(section.circle, isNull);
    // By the base plane: one parent, and the base sheet.
    final ground = added(RoundSection(id: 'g', solid: solid));
    expect(ground.sheet, Sheet.base);
    expect(ground.parents, [solid]);
    expect(ground.cut!.area, closeTo(900 * math.pi, 1e-9));
    expect(ground.circle, isNull);
  });

  test('is not for a sphere', () {
    final ball = added(
      Sphere(id: 'b', centre: point('o', 0, 0), through: point('q', 9, 0)),
    );
    expect(() => RoundSection(id: 's', solid: ball), throwsArgumentError);
  });

  test('a cone\'s section goes through every shape as the plane turns, and '
      'comes back to the bit', () {
    final solid = cone();
    // Through the line x = −5 at height 10.
    final cutting = plane(-5, 10, 95, 10);
    final section = added(RoundSection(id: 's', plane: cutting, solid: solid));
    final first = section.cut!;
    expect(first.kind, RoundCutKind.circle);

    final names = <String>[];
    for (final (x, height) in const [
      (95.0, 40.0),
      (95.0, 100.0),
      (25.0, 50.0), // slope 4⁄3: parallel to a line of the side
      (5.0, 100.0), // steeper, and over the apex by 15
      (0.0, 40.0), // the apex
    ]) {
      moveTo('p3', x, 0, height);
      names.add(objectKindLabel(section));
    }
    expect(names, [
      'Section: ellipse',
      'Section: ellipse, cut by the base',
      'Section: parabola, cut by the base',
      'Section: hyperbola, cut by the base',
      'Section: triangle',
    ]);
    moveTo('p3', 95, 0, 10);
    expect(section.cut!.kind, RoundCutKind.circle);
    expect(section.cut!.area, first.area);
  });

  test('a cylinder\'s section goes from whole to cut by an end, by both, '
      'and along the axis', () {
    final solid = cylinder();
    final cutting = plane(0, 20, 100, 30);
    final section = added(RoundSection(id: 's', plane: cutting, solid: solid));
    final names = [objectKindLabel(section)];
    for (final (id, x, height) in const [
      ('p3', 100.0, 120.0),
      ('p3', 0.0, 90.0),
      ('p3', 100.0, 20.0),
    ]) {
      moveTo(id, x, 0, height);
      names.add(objectKindLabel(section));
    }
    expect(names, [
      'Section: ellipse',
      'Section: ellipse, cut by both ends',
      'Section: parallelogram',
      'Section: circle',
    ]);
    // Lowered, and tilted: one end only.
    moveTo('p1', 0, 0, 2);
    moveTo('p2', 0, 10, 2);
    expect(objectKindLabel(section), 'Section: ellipse, cut by the base');
    moveTo('p1', 0, 0, 35);
    moveTo('p2', 0, 10, 35);
    moveTo('p3', 100, 0, 80);
    expect(objectKindLabel(section), 'Section: ellipse, cut by the far end');
  });

  test('is gone while the plane misses or touches, its conic is not, and '
      'it comes back', () {
    final solid = cone();
    final cutting = plane(0, 10, 100, 10);
    final section = added(RoundSection(id: 's', plane: cutting, solid: solid));
    final area = added(AreaMeasurement(id: 'm', subject: section));
    final before = area.value;
    expect(before, isNotNull);
    for (final height in const [60.0, 40.0, -10.0]) {
      moveTo('p1', 0, 0, height);
      moveTo('p2', 0, 10, height);
      moveTo('p3', 100, 0, height);
      expect(section.isDefined, isFalse, reason: 'at $height');
      expect(section.conic, isNotNull);
      expect(area.value, isNull);
      expect(objectKindLabel(section), 'Section (none)');
    }
    moveTo('p1', 0, 0, 10);
    moveTo('p2', 0, 10, 10);
    moveTo('p3', 100, 0, 10);
    expect(area.value, before);
  });

  test('has nothing while the solid is flat or undefined, and none but '
      'in Euclid\'s geometry', () {
    final solid = cone();
    final cutting = plane(0, 10, 100, 30);
    final section = added(RoundSection(id: 's', plane: cutting, solid: solid));
    moveTo('a', 5, 0, 0);
    expect((section.isDefined, section.conic), (false, null));
    moveTo('a', 0, 0, 40);
    expect(section.isDefined, isTrue);
    moveTo('r', 0, 0, 0);
    expect((section.isDefined, section.conic), (false, null));
    moveTo('r', 30, 0, 0);
    expect(section.isDefined, isTrue);
    section.recompute(Absolute.hyperbolic);
    expect((section.isDefined, section.conic), (false, null));
  });

  test('area and perimeter are the region\'s, never the whole conic\'s; '
      'it has no length and no radius', () {
    // A leaning cylinder has circles that are not level. One of them, cut
    // by the base, is the case a reader of circles gets wrong.
    final leaning = added(
      Cylinder(id: 'y', base: base(), top: point('t', 40, 0, 80)),
    );
    // The mirror of the level planes in the axis: slope −4⁄3 along x.
    final cutting = plane(0, 0, -30, 40);
    final section = added(
      RoundSection(id: 's', plane: cutting, solid: leaning),
    );
    expect(objectKindLabel(section), 'Section: circle, cut by the base');
    expect(section.conic!.toCircleEq()!.radius, closeTo(30, 1e-9));
    final area = added(AreaMeasurement(id: 'm', subject: section));
    expect(area.value, closeTo(450 * math.pi, 1e-9));
    final centre = section.cut!.centre;
    expect(area.anchor, centre);
    // A half disc's centre of mass is 4r⁄3π from its chord's middle.
    expect(
      centre.distanceTo(
        section.sheetFrame!.pull(point('m0', 0, 0).spacePosition!),
      ),
      closeTo(40 / math.pi, 0.05),
    );
    // Half a circle of radius 30 and its diameter (intent 020; until
    // then a section read no length at all).
    final around = added(LengthMeasurement(id: 'l', subject: section));
    expect(around.value, closeTo(30 * math.pi + 60, 1e-9));
    expect(objectKindLabel(around), 'Perimeter');
    final scope = GeoObjectEnv({'s': section});
    expect(scope.objectFunction('area', ['s']), area.value);
    expect(scope.objectFunction('perimeter', ['s']), around.value);
    expect(scope.objectFunction('len', ['s']), isNull);
    expect(scope.objectFunction('radius', ['s']), isNull);
  });

  test('takes a fill, is no circle to the prover, and is no base for '
      'another solid', () {
    final section = added(RoundSection(id: 's', solid: cone()));
    expect(hasFill(section), isTrue);
    expect(isCircleByConstruction(section), isFalse);
    expect(baseDiscOf(section), isNull);
  });

  test('is saved by its parents, with and without a plane, and refuses a '
      'sphere', () {
    final solid = cone();
    added(RoundSection(id: 'g', solid: solid));
    added(RoundSection(id: 's', plane: plane(0, 10, 100, 30), solid: solid));
    final json = jsonDecode(
      jsonEncode(encodeDocument(c, viewport: const ViewportState())),
    ) as Map<String, dynamic>;
    expect(json['version'], 4);
    final objects = (json['objects'] as List).cast<Map<String, dynamic>>();
    Map<String, dynamic> named(String id) =>
        objects.firstWhere((o) => o['id'] == id);
    expect(named('g')['type'], 'RoundSection');
    expect(named('g')['parents'], ['k']);
    expect(named('s')['parents'], ['pl', 'k']);
    final again = decodeDocument(json).construction;
    for (final id in ['g', 's']) {
      expect(geometryOf(again.byId(id)!), geometryOf(c.byId(id)!));
    }
    named('k')
      ..['type'] = 'Sphere'
      ..['parents'] = ['o', 'r'];
    expect(() => decodeDocument(json), throwsFormatException);
  });

  test('the parabola and the triangle built from points are named so', () {
    final built = buildRoundSections();
    RoundSection section(String id) => built.byId(id)! as RoundSection;
    expect(
      objectKindLabel(section('parabola')),
      'Section: parabola, cut by the base',
    );
    // Base chord 2r = 160; the parabola's segment is ⅔ of base × height,
    // its height half a line of the side.
    expect(
      section('parabola').cut!.area,
      closeTo(2 / 3 * 160 * math.sqrt(80 * 80 + 160 * 160) / 2, 1e-9),
    );
    expect(objectKindLabel(section('triangle')), 'Section: triangle');
    expect(
      objectKindLabel(section('ellipse')),
      'Section: ellipse, cut by the far end',
    );
    // The triangle stays one while the cone is dragged. The parabola does
    // while the rim point stays opposite the line it is parallel to, and
    // off that it is one no longer, by however little.
    for (final (x, height) in const [
      (-20.0, 91.3),
      (-77.7, 160.0),
      (3.3, 7.1),
    ]) {
      built.moveFreePoint('kr', Vec2(x, 0));
      built.setPointHeight('ka', height);
      expect(section('parabola').cut!.kind, RoundCutKind.parabola);
      expect(section('triangle').cut!.kind, RoundCutKind.triangle);
    }
    built.moveFreePoint('kr', const Vec2(3.3, 0.01));
    expect(section('parabola').cut!.kind, isNot(RoundCutKind.parabola));
    expect(section('triangle').cut!.kind, RoundCutKind.triangle);
  });

  test('a raised apex pulled through the plane', () {
    final foot = point('o', 0, 0);
    final ring = added(
      CircleCenterPoint(id: 'base', center: foot, onCircle: point('r', 30, 0)),
    );
    final apex = added(RaisedPoint(id: 'a', foot: foot, height: 40));
    final solid = added(Cone(id: 'k', base: ring, apex: apex));
    final section = added(
      RoundSection(id: 's', plane: plane(0, 20, 100, 20), solid: solid),
    );
    expect(section.cut!.area, closeTo(225 * math.pi, 1e-9));
    c.setPointHeight('a', 20);
    expect(section.isDefined, isFalse);
    c.setPointHeight('a', -40);
    expect(section.isDefined, isFalse);
  });
}

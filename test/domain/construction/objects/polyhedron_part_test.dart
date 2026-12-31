// Intent 021: the part of a solid on one side of a plane.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

void main() {
  late Construction c;
  late Pyramid pyramid;
  late ThreePointPlane plane;
  late PolyhedronPart top;
  late PolyhedronPart frustum;

  /// Puts the cutting plane level at [height].
  void level(double height) {
    for (final id in const ['w0', 'w1', 'w2']) {
      c.setFreePointHeight(id, height);
    }
  }

  /// A pyramid of height 8 over a square of side 6, and a level plane
  /// at half its height whose normal points up.
  setUp(() {
    c = Construction();
    final base = [
      for (final (i, (x, y)) in const [
        (0.0, 0.0),
        (6.0, 0.0),
        (6.0, 6.0),
        (0.0, 6.0),
      ].indexed)
        FreePoint(id: 'b$i', position: Vec2(x, y)),
    ];
    final foot = FreePoint(id: 'foot', position: const Vec2(3, 3));
    final apex = RaisedPoint(id: 'apex', foot: foot, height: 8);
    pyramid = Pyramid(id: 'pyramid', base: base, apex: apex);
    final on = [
      for (final (i, (x, y)) in const [
        (-1.0, -1.0),
        (9.0, -1.0),
        (-1.0, 9.0),
      ].indexed)
        FreePoint(id: 'w$i', position: Vec2(x, y)),
    ];
    for (final object in [...base, foot, apex, pyramid, ...on]) {
      c.add(object);
    }
    level(4);
    plane = ThreePointPlane(
      id: 'plane',
      point1: on[0],
      point2: on[1],
      point3: on[2],
    );
    c.add(plane);
    top = PolyhedronPart(id: 'top', solid: pyramid, plane: plane, side: 1);
    frustum = PolyhedronPart(
      id: 'frustum',
      solid: pyramid,
      plane: plane,
      side: -1,
    );
    c
      ..add(top)
      ..add(frustum);
  });

  test('a pyramid cut level at half its height: 1 : 7', () {
    expect(pyramid.volume, closeTo(96, 1e-12));
    expect(top.volume, closeTo(12, 1e-12));
    expect(frustum.volume, closeTo(84, 1e-12));
    expect(objectKindLabel(top), 'Part of a pyramid');
  });

  test('a frustum: its sides are its lateral area, and its surface has '
      'both ends as well', () {
    // Four trapezia between squares of side 6 and 3, of slant height
    // √(4² + 1.5²).
    final slant = math.sqrt(16 + 2.25);
    final sides = 4 * (6 + 3) / 2 * slant;
    expect(frustum.lateralArea, closeTo(sides, 1e-12));
    expect(frustum.surfaceArea, closeTo(sides + 36 + 9, 1e-12));
    expect(frustum.endFaces, [0, 5]);
    // The top is a pyramid on the cut face.
    expect(top.lateralArea, closeTo(4 * 3 / 2 * slant, 1e-12));
    expect(top.surfaceArea, closeTo(4 * 3 / 2 * slant + 9, 1e-12));
  });

  test('the two parts add up to the pyramid while the plane is dragged '
      'from under it to over it, and outside one is the whole and the '
      'other nothing', () {
    final whole = pyramid.volume!;
    final surface = pyramid.surfaceArea!;
    for (var k = -8; k <= 72; k++) {
      final height = k * 0.125 + 0.01;
      level(height);
      if (height < 0) {
        expect(frustum.isDefined, isFalse);
        expect(frustum.volume, isNull);
        expect(frustum.surfaceArea, isNull);
        expect(top.volume, closeTo(whole, 1e-12));
        expect(top.surfaceArea, closeTo(surface, 1e-12));
      } else if (height > 8) {
        expect(top.isDefined, isFalse);
        expect(frustum.volume, closeTo(whole, 1e-12));
      } else {
        expect(top.volume! + frustum.volume!, closeTo(whole, 1e-11));
        // By the pyramid's own account: the top is the pyramid shrunk.
        final ratio = (8 - height) / 8;
        expect(top.volume, closeTo(whole * ratio * ratio * ratio, 1e-10));
        final cut = 36 * ratio * ratio;
        expect(
          top.surfaceArea! + frustum.surfaceArea!,
          closeTo(surface + 2 * cut, 1e-10),
        );
      }
    }
    // Back where it was: the same numbers.
    level(4);
    expect(top.volume, closeTo(12, 1e-12));
    expect(frustum.volume, closeTo(84, 1e-12));
  });

  test('a plane on the base, exactly: nothing under it', () {
    level(0);
    expect(frustum.isDefined, isFalse);
    expect(top.volume, closeTo(96, 1e-12));
  });

  test('faces keep their numbers, and the cut face is the plane\'s '
      'sheet', () {
    expect(frustum.faceCount, 6);
    expect(frustum.cutFace, 5);
    expect(top.faceCount, 6);
    // The base is the pyramid's base, in the pyramid's coordinates.
    expect(frustum.faceFrame(0)!.origin, pyramid.faceFrame(0)!.origin);
    expect(frustum.faceFrame(0)!.u, pyramid.faceFrame(0)!.u);
    expect(frustum.faceSheet(0), isNull);
    // The top has no base: that face is cut away.
    expect(top.faceFrame(0), isNull);
    expect(top.faceAnchor(0), isNull);
    expect(top.faceLoops(0), isEmpty);
    // A side is on both parts.
    for (var face = 1; face <= 4; face++) {
      expect(top.faceFrame(face), isNotNull);
      expect(frustum.faceFrame(face), isNotNull);
      expect(frustum.faceLoops(face).single, hasLength(4));
      expect(top.faceLoops(face).single, hasLength(3));
    }
    expect(frustum.faceSheet(5), Sheet.of(plane));
    expect(frustum.faceFrame(5)!.normal, plane.frame!.normal);
    expect(
      frustum.faceAnchor(5)!.distanceTo(const Vec3(3, 3, 4)),
      lessThan(1e-12),
    );
    // Every loop says its face, and every face of the frustum has one.
    expect(
      {for (var l = 0; l < frustum.faces.length; l++) frustum.faceOfLoop(l)},
      {0, 1, 2, 3, 4, 5},
    );
    expect(frustum.edges, hasLength(12));
    expect(frustum.strokesOwnEdges, isTrue);
    expect(frustum.rootVertexCount, 5);
    // With the plane off the solid the whole has no cut face.
    level(20);
    expect(frustum.faceFrame(5), isNull);
    expect(frustum.faceFrame(0), isNotNull);
  });

  test('a vertex of the pyramid keeps its number, and a cut vertex has '
      'one above them that the plane does not change', () {
    Map<int, Vec3> named() => {
      for (var i = 0; i < frustum.spaceVertices!.length; i++)
        frustum.vertexName(i): frustum.spaceVertices![i],
    };
    final before = named();
    expect(before.keys.where((name) => name < 5).toSet(), {0, 1, 2, 3});
    expect(before.keys.where((name) => name >= 5), hasLength(4));
    level(2);
    final after = named();
    expect(after.keys.toSet(), before.keys.toSet());
    for (final name in before.keys.where((name) => name >= 5)) {
      // Lower on the same edge: straight under where it was, nearer the
      // base corner.
      expect(after[name]!.z, closeTo(2, 1e-12));
      expect(before[name]!.z, closeTo(4, 1e-12));
      final corner = Vec3(
        before[name]!.x < 3 ? 0 : 6,
        before[name]!.y < 3 ? 0 : 6,
        0,
      );
      expect(
        (after[name]! - corner).cross(before[name]! - corner).norm,
        lessThan(1e-12),
      );
    }
  });

  test('the area of a face of a part is of what is left of it', () {
    final base = FaceAreaMeasurement(id: 'fa', solid: frustum, face: 0);
    final cut = FaceAreaMeasurement(id: 'fc', solid: frustum, face: 5);
    final gone = FaceAreaMeasurement(id: 'fg', solid: top, face: 0);
    c
      ..add(base)
      ..add(cut)
      ..add(gone);
    expect(base.value, closeTo(36, 1e-12));
    expect(cut.value, closeTo(9, 1e-12));
    expect(gone.value, isNull);
    expect(
      () => FaceAreaMeasurement(id: 'x', solid: frustum, face: 6),
      throwsArgumentError,
    );
  });

  test('a part is a solid to cut: its section is a polygon', () {
    final on = [
      for (final (i, (x, y)) in const [(3.0, -1.0), (3.0, 9.0)].indexed)
        FreePoint(id: 'v$i', position: Vec2(x, y)),
    ];
    final up = RaisedPoint(id: 'v2', foot: on[0], height: 5);
    final upright = ThreePointPlane(
      id: 'upright',
      point1: on[0],
      point2: on[1],
      point3: up,
    );
    final half = PolyhedronPart(
      id: 'half',
      solid: frustum,
      plane: upright,
      side: 1,
    );
    final section = SectionPolygon(id: 's', plane: upright, solid: frustum);
    for (final object in [...on, up, upright, half, section]) {
      c.add(object);
    }
    // The frustum is symmetric about x = 3.
    expect(half.volume, closeTo(42, 1e-11));
    expect(half.faceCount, 7);
    expect(half.endFaces, [0, 5, 6]);
    expect(objectKindLabel(half), 'Part of a pyramid');
    // A trapezium: 6 wide at the base, 3 at the cut, 4 high.
    expect(section.sideCount, 4);
    final names = {
      for (var i = 0; i < half.spaceVertices!.length; i++) half.vertexName(i),
    };
    expect(names, hasLength(half.spaceVertices!.length));
  });

  test('it is saved by its parents and its side, and an unknown side is '
      'refused', () {
    final json = encodeDocument(c, viewport: const ViewportState());
    expect(json['version'], 4);
    final text = jsonEncode(json);
    final back = decodeDocument(jsonDecode(text) as Map<String, dynamic>)
        .construction;
    final again = back.byId('frustum')! as PolyhedronPart;
    expect(again.side, -1);
    expect(again.volume, frustum.volume);
    expect((back.byId('top')! as PolyhedronPart).volume, top.volume);
    expect(
      jsonEncode(encodeDocument(back, viewport: const ViewportState())),
      text,
    );
    expect(
      () => decodeDocument(
        jsonDecode(text.replaceFirst('"side":-1', '"side":0'))
            as Map<String, dynamic>,
      ),
      throwsFormatException,
    );
    expect(
      () => PolyhedronPart(id: 'x', solid: pyramid, plane: plane, side: 0),
      throwsArgumentError,
    );
  });

  test('a text reads both parts: their sum is the pyramid\'s volume and '
      'their ratio 7, and nothing while one of them is nothing', () {
    c
      ..setAttributes('top', const ObjectAttributes(name: 'T'))
      ..setAttributes('frustum', const ObjectAttributes(name: 'F'));
    final text = ExpressionText(
      id: 't',
      content: '{volume(T) + volume(F)} {volume(F) / volume(T)} {lateral(F)}',
      anchor: Vec2.zero,
      references: [top, frustum],
    );
    c.add(text);
    expect(text.renderedText, '96.00 7.00 76.90');
    level(6);
    expect(text.renderedText, startsWith('96.00 63.00 '));
    level(9);
    expect(top.isDefined, isFalse);
    expect(text.renderedText, isNot(contains('96')));
  });

  test('a prism and a pyramid are what they were: a loop is its face and '
      'a vertex its own name', () {
    final prism = Prism(
      id: 'prism',
      base: pyramid.base.sublist(0, 3),
      top: pyramid.apex,
    );
    for (final solid in <GeoPolyhedron>[pyramid, prism]) {
      expect(solid.faceCount, solid.faces.length);
      expect(solid.strokesOwnEdges, isFalse);
      expect(solid.rootVertexCount, solid.spaceVertices!.length);
      for (var f = 0; f < solid.faces.length; f++) {
        expect(solid.faceOfLoop(f), f);
        expect(solid.faceLoops(f).single, solid.faceVertices(f));
      }
      for (var i = 0; i < solid.spaceVertices!.length; i++) {
        expect(solid.vertexName(i), i);
      }
    }
  });
}

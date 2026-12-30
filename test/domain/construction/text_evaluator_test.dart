import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circle_segment.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/text_evaluator.dart';
import 'package:regula/domain/construction/text_template.dart';
import 'package:regula/domain/math/expression.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/proj_point.dart';

import '../../projective_stubs.dart';

FreePoint point(String id, double x, double y, {String? name}) => FreePoint(
  id: id,
  position: Vec2(x, y),
  attributes: name == null ? null : ObjectAttributes(name: name),
);

double? eval(String source, Map<String, GeoObject> bindings) =>
    evaluateExpression(parseExpression(source), GeoObjectEnv(bindings));

void main() {
  final a = point('a', 0, 0, name: 'A');
  final b = point('b', 3, 0, name: 'B');
  final c = point('c', 3, 4, name: 'C');
  final segment = Segment(id: 'seg', point1: a, point2: c);
  final circle = CircleCenterPoint(id: 'circ', center: a, onCircle: b);
  final square = Polygon(
    id: 'poly',
    vertices: [
      point('p1', 0, 0),
      point('p2', 2, 0),
      point('p3', 2, 2),
      point('p4', 0, 2),
    ],
  );
  // CCW from the arm1 ray (B, at 0°) to the arm2 ray (C, at 53.13°).
  final angle = VertexAngle(id: 'ang', arm1: b, vertex: a, arm2: c);
  final measurement = DistanceMeasurement(id: 'meas', point1: a, point2: b);

  group('geometry accessors', () {
    test('dist between two points', () {
      expect(eval('dist(P, Q)', {'P': a, 'Q': c}), 5);
    });

    test('len of a segment and a circle', () {
      expect(eval('len(s)', {'s': segment}), 5);
      expect(eval('len(k)', {'k': circle}), closeTo(6 * math.pi, 1e-12));
    });

    test('len and area of a circle segment: arc plus chord, the region', () {
      final half = CircleSegment(
        id: 'half',
        start: point('h1', 3, 0),
        via: point('h2', 0, 3),
        end: point('h3', -3, 0),
      );
      expect(eval('len(k)', {'k': half}), closeTo(3 * math.pi + 6, 1e-9));
      expect(eval('area(k)', {'k': half}), closeTo(4.5 * math.pi, 1e-9));
    });

    test('angle(A, B, C) is the angle at the middle point, degrees, 0-180', () {
      expect(
        eval('angle(P, V, Q)', {'P': b, 'V': a, 'Q': c}),
        closeTo(53.13010235, 1e-6),
      );
      expect(
        eval('angle(Q, V, P)', {'P': b, 'V': a, 'Q': c}),
        closeTo(53.13010235, 1e-6),
      ); // symmetric, never reflex
    });

    test('area of a polygon and a circle', () {
      expect(eval('area(p)', {'p': square}), 4);
      expect(eval('area(k)', {'k': circle}), closeTo(9 * math.pi, 1e-12));
    });

    test('radius and perimeter', () {
      expect(eval('radius(k)', {'k': circle}), 3);
      expect(eval('perimeter(p)', {'p': square}), 8);
    });

    test('x and y read point coordinates', () {
      expect(eval('x(P)', {'P': c}), 3);
      expect(eval('y(P)', {'P': c}), 4);
    });

    test('kind mismatch yields null, not an exception', () {
      // A point and a segment were this until intent 017 gave them a
      // distance; a circle has none.
      expect(eval('dist(P, k)', {'P': a, 'k': circle}), isNull);
      expect(eval('radius(P)', {'P': a}), isNull);
      expect(eval('area(P)', {'P': a}), isNull);
      expect(eval('len(P)', {'P': a}), isNull);
      expect(eval('x(s)', {'s': segment}), isNull);
    });

    test('unbound argument name yields null', () {
      expect(eval('dist(P, nowhere)', {'P': a}), isNull);
    });

    test('undefined parent yields null', () {
      // A line 5 above a radius-3 circle: the intersection is undefined,
      // so the segment hanging off it is too.
      final high1 = point('h1', 0, 5);
      final high2 = point('h2', 1, 5);
      final ghost = IntersectionPoint(
        id: 'g',
        curve1: LineThroughTwoPoints(id: 'hl', point1: high1, point2: high2),
        curve2: circle,
        branchIndex: 0,
      );
      final deadSegment = Segment(id: 'ds', point1: a, point2: ghost);
      expect(ghost.isDefined, isFalse);
      expect(eval('len(s)', {'s': deadSegment}), isNull);
      expect(eval('dist(P, Q)', {'P': a, 'Q': ghost}), isNull);
      expect(eval('x(P)', {'P': ghost}), isNull);
    });
  });

  group('bare-name sugar', () {
    test('segment reads as its length', () {
      expect(eval('s + 1', {'s': segment}), 6);
    });

    test('measurement reads as its value', () {
      expect(eval('m * 2', {'m': measurement}), 6);
    });

    test('angle reads as its degree measure', () {
      expect(eval('w', {'w': angle}), closeTo(53.13010235, 1e-6));
    });

    test('points and circles have no bare-name value', () {
      expect(eval('P', {'P': a}), isNull);
      expect(eval('k', {'k': circle}), isNull);
    });

    test('bare e is the constant even when an object is bound to it', () {
      final bindings = {'e': segment};
      expect(eval('e', bindings), math.e);
      expect(eval('len(e)', bindings), 5); // accessor args are object names
    });
  });

  group('bindReferences', () {
    final named = [
      a,
      b,
      c,
      segment..attributes = segment.attributes.copyWith(name: 's'),
    ];

    test('resolves names in order', () {
      expect(bindReferences(['C', 'A'], named), [c, a]);
    });

    test('unknown name throws FormatException naming it', () {
      expect(
        () => bindReferences(['A', 'ghost'], named),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains("'ghost'"),
          ),
        ),
      );
    });

    test('texts are not referenceable', () {
      final text = ExpressionText(
        id: 'txt',
        content: 'note',
        anchor: const Vec2(0, 0),
        references: const [],
        attributes: const ObjectAttributes(name: 't'),
      );
      expect(
        () => bindReferences(['t'], [...named, text]),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('reference'),
          ),
        ),
      );
    });

    test('unnamed objects never match', () {
      final anonymous = point('anon', 9, 9);
      expect(
        () => bindReferences([''], [anonymous]),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('projective semantics (Phase 112)', () {
    test('accessors of an at-infinity reference yield null — rendered ?', () {
      final inf = StubProjectivePoint(ProjPoint.real(1, 2, 0));
      final a = FreePoint(id: 'a', position: const Vec2(1, 1));
      final env = GeoObjectEnv({'P': inf, 'A': a});
      expect(env.objectFunction('x', ['P']), isNull);
      expect(env.objectFunction('y', ['P']), isNull);
      expect(env.objectFunction('dist', ['A', 'P']), isNull);
      expect(env.objectFunction('angle', ['A', 'P', 'A']), isNull);
    });

    test('circle accessors of a degenerate line-pair carrier yield null', () {
      final a = FreePoint(id: 'a', position: Vec2.zero);
      final b = FreePoint(id: 'b', position: const Vec2(1, 0));
      final c = FreePoint(id: 'c', position: const Vec2(2, 0));
      final circle = ThreePointCircle(id: 'k', point1: a, point2: b, point3: c);
      expect(circle.conic, isNotNull);

      final env = GeoObjectEnv({'k': circle});
      expect(env.objectFunction('radius', ['k']), isNull);
      expect(env.objectFunction('len', ['k']), isNull);
      expect(env.objectFunction('area', ['k']), isNull);
    });
  });

  // Intent 017, stage C.
  group('texts read space', () {
    FreePoint lifted(String id, double x, double y, double height) =>
        FreePoint(id: id, position: Vec2(x, y), height: height);

    final top = lifted('top', 3, 0, 4);
    final floor = ThreePointPlane(
      id: 'floor',
      point1: a,
      point2: b,
      point3: point('f3', 0, 1),
    );
    final wall = ThreePointPlane(id: 'wall', point1: a, point2: b, point3: top);
    final inWall = FreePoint(id: 'w', position: const Vec2(0, 2), plane: wall);
    final edge = Segment(id: 'edge', point1: a, point2: top);
    final pyramid = Pyramid(
      id: 'py',
      base: [
        point('q1', 0, 0),
        point('q2', 2, 0),
        point('q3', 2, 2),
        point('q4', 0, 2),
      ],
      apex: lifted('qo', 1, 1, math.sqrt2),
    );

    test('dist with a lifted point is the distance in space, and equals '
        'the measurement', () {
      expect(eval('dist(P, Q)', {'P': a, 'Q': top}), 5);
      expect(
        eval('dist(P, Q)', {'P': a, 'Q': top}),
        DistanceMeasurement(id: 'm', point1: a, point2: top).value,
      );
    });

    test('dist between points of two sheets reads space, not two sets of '
        'coordinates', () {
      final onFloor = point('g', 0, 4);
      expect(inWall.sheet, isNot(onFloor.sheet));
      expect(
        eval('dist(P, Q)', {'P': inWall, 'Q': onFloor}),
        closeTo(inWall.spacePosition!.distanceTo(const Vec3(0, 4, 0)), 1e-12),
      );
    });

    test('angle with a lifted point is the angle between the rays', () {
      expect(
        eval('angle(P, V, Q)', {'P': b, 'V': a, 'Q': top}),
        closeTo(math.atan2(4, 3) * 180 / math.pi, 1e-9),
      );
      // On the sheet it is what it was.
      expect(
        eval('angle(P, V, Q)', {'P': b, 'V': a, 'Q': c}),
        closeTo(math.atan2(4, 3) * 180 / math.pi, 1e-9),
      );
    });

    test('len of an edge to a lifted point, and its bare name', () {
      expect(eval('len(s)', {'s': edge}), 5);
      expect(eval('s * 2', {'s': edge}), 10);
      expect(eval('s', {'s': segment}), 5, reason: 'in the sheet, as before');
    });

    test('area and perimeter of a loop over points of space', () {
      final loop = Polygon(id: 'loop', vertices: [a, b, top]);
      expect(loop.polygonVertices, isNull);
      expect(eval('area(p)', {'p': loop}), closeTo(6, 1e-12));
      expect(eval('perimeter(p)', {'p': loop}), closeTo(12, 1e-12));
    });

    test('dist from a point to a line, and between two lines', () {
      final ab = Segment(id: 'ab', point1: a, point2: b);
      expect(eval('dist(P, s)', {'P': c, 's': ab}), 4);
      expect(eval('dist(s, P)', {'P': c, 's': ab}), 4);
      expect(eval('dist(P, s)', {'P': top, 's': ab}), closeTo(4, 1e-12));
      final skew = Segment(
        id: 'skew',
        point1: lifted('s1', 1, -2, 3),
        point2: lifted('s2', 1, 5, 3),
      );
      expect(eval('dist(l, m)', {'l': ab, 'm': skew}), closeTo(3, 1e-12));
      expect(
        eval('dist(l, m)', {'l': ab, 'm': skew}),
        LineDistanceMeasurement(id: 'm', line1: ab, line2: skew).value,
      );
    });

    test('dist to a plane: from a point, between two planes, from a '
        'line', () {
      expect(eval('dist(P, f)', {'P': top, 'f': floor}), 4);
      expect(eval('dist(f, P)', {'P': top, 'f': floor}), 4);
      expect(eval('dist(f, g)', {'f': floor, 'g': wall}), 0);
      final above = ThreePointPlane(
        id: 'above',
        point1: lifted('u1', 0, 0, 7),
        point2: lifted('u2', 1, 0, 7),
        point3: lifted('u3', 0, 1, 7),
      );
      expect(eval('dist(f, g)', {'f': floor, 'g': above}), 7);
      final level = Segment(
        id: 'level',
        point1: lifted('v1', 0, 0, 2),
        point2: lifted('v2', 5, 1, 2),
      );
      expect(eval('dist(s, f)', {'s': level, 'f': floor}), closeTo(2, 1e-12));
      expect(eval('dist(f, s)', {'s': level, 'f': floor}), closeTo(2, 1e-12));
      expect(eval('dist(s, f)', {'s': edge, 'f': floor}), 0);
    });

    test('volume, surface and lateral read a solid, and only a solid', () {
      expect(
        eval('volume(S)', {'S': pyramid}),
        closeTo(4 * math.sqrt2 / 3, 1e-12),
      );
      expect(
        eval('surface(S)', {'S': pyramid}),
        closeTo(4 + 4 * math.sqrt(3), 1e-12),
      );
      expect(
        eval('lateral(S)', {'S': pyramid}),
        closeTo(4 * math.sqrt(3), 1e-12),
      );
      expect(
        eval('surface(S) - lateral(S)', {'S': pyramid}),
        closeTo(4, 1e-12),
      );
      for (final name in ['volume', 'surface', 'lateral']) {
        expect(eval('$name(P)', {'P': a}), isNull, reason: name);
        expect(eval('$name(p)', {'p': square}), isNull, reason: name);
      }
    });

    test('an undefined solid, and anything of space under another '
        'geometry, yields null', () {
      final flat = Pyramid(
        id: 'bad',
        base: [
          point('r1', 0, 0),
          point('r2', 2, 0),
          point('r3', 2, 2),
          lifted('r4', 0, 2, 1),
        ],
        apex: lifted('ro', 1, 1, 2),
      );
      expect(flat.isDefined, isFalse);
      expect(eval('volume(S)', {'S': flat}), isNull);
      expect(eval('surface(S)', {'S': flat}), isNull);
      double? elsewhere(String source, Map<String, GeoObject> bindings) =>
          evaluateExpression(
            parseExpression(source),
            GeoObjectEnv(bindings, euclidean: false),
          );
      expect(elsewhere('dist(P, Q)', {'P': a, 'Q': top}), isNull);
      expect(elsewhere('volume(S)', {'S': pyramid}), isNull);
      expect(elsewhere('dist(P, s)', {'P': c, 's': segment}), isNull);
      // What was read in the sheet still is.
      expect(elsewhere('dist(P, Q)', {'P': a, 'Q': c}), 5);
    });

    test('a text with them renders, and follows the solid', () {
      final construction = Construction();
      final base = [
        FreePoint(id: 'a', position: Vec2.zero),
        FreePoint(id: 'b', position: const Vec2(2, 0)),
        FreePoint(id: 'c', position: const Vec2(2, 2)),
        FreePoint(id: 'd', position: const Vec2(0, 2)),
      ];
      final apex = lifted('o', 1, 1, 3);
      final solid = Pyramid(
        id: 'S',
        base: base,
        apex: apex,
        attributes: const ObjectAttributes(name: 'S'),
      );
      final text = ExpressionText(
        id: 't',
        content: 'V = {volume(S)}, side {lateral(S)}',
        anchor: Vec2.zero,
        references: [solid],
      );
      for (final object in [...base, apex, solid, text]) {
        construction.add(object);
      }
      expect(text.renderedText, 'V = 4.00, side 12.65');
      construction.setFreePointHeight('o', 6);
      expect(text.renderedText, 'V = 8.00, side 24.33');
    });
  });

  group('saved', () {
    test('a text that names a solid, a raised point and a plane is '
        'written and read back; before intent 017 the file it saved was '
        'refused', () {
      final construction = Construction();
      final base = [
        FreePoint(
          id: 'a',
          position: Vec2.zero,
          attributes: const ObjectAttributes(name: 'A'),
        ),
        FreePoint(id: 'b', position: const Vec2(2, 0)),
        FreePoint(id: 'c', position: const Vec2(2, 2)),
        FreePoint(id: 'd', position: const Vec2(0, 2)),
      ];
      final apex = RaisedPoint(
        id: 'o',
        foot: FreePoint(id: 'foot', position: const Vec2(1, 1)),
        height: 3,
        attributes: const ObjectAttributes(name: 'O'),
      );
      final solid = Pyramid(
        id: 'S',
        base: base,
        apex: apex,
        attributes: const ObjectAttributes(name: 'S'),
      );
      final text = ExpressionText(
        id: 't',
        content: '{volume(S)} {surface(S)} {dist(O, A)}',
        anchor: const Vec2(5, 5),
        references: [solid, apex, base[0]],
      );
      for (final object in [...base, apex.foot, apex, solid, text]) {
        construction.add(object);
      }
      expect(text.sheet.exists, isFalse);
      expect(apex.sheet.exists, isFalse);
      final json = encodeDocument(
        construction,
        viewport: const ViewportState(),
      );
      expect(json['version'], 4);
      final back = decodeDocument(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      ).construction;
      expect((back.byId('t')! as GeoText).renderedText, text.renderedText);
      expect(
        text.renderedText,
        '4.00 16.65 ${math.sqrt(11).toStringAsFixed(2)}',
      );
    });
  });

  group('the template knows the three functions', () {
    test('and their one argument', () {
      expect(
        TextTemplate.parse('{volume(S)} {surface(S)} {lateral(S)}')
            .referenceNames,
        ['S'],
      );
      expect(() => TextTemplate.parse('{volume(S, T)}'), throwsFormatException);
      expect(() => TextTemplate.parse('{surface(2)}'), throwsFormatException);
    });
  });
}

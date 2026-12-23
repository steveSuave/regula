import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/math/vec2.dart';

void main() {
  final a = FreePoint(id: 'a', position: Vec2.zero);
  final b = FreePoint(id: 'b', position: const Vec2(4, 0));
  final c = FreePoint(id: 'c', position: const Vec2(1, 3));
  final segment = Segment(id: 's', point1: a, point2: b);
  final angle = VertexAngle(id: 'g', arm1: b, vertex: a, arm2: c);
  final polygon = Polygon(id: 'p', vertices: [a, b, c]);
  final circle = CircleCenterPoint(id: 'k', center: a, onCircle: b);
  final arc = Arc(id: 'r', start: a, via: c, end: b);
  final measure = DistanceMeasurement(id: 'd', point1: a, point2: b);
  final plane = ThreePointPlane(id: 'e', point1: a, point2: b, point3: c);
  final sphere = Sphere(id: 'o', centre: a, through: b);

  List<String> having(bool Function(GeoObject) trait) => [
    for (final object in <GeoObject>[
      a,
      segment,
      angle,
      polygon,
      circle,
      arc,
      measure,
      plane,
      sphere,
    ])
      if (trait(object)) object.id,
  ];

  test('which kinds have a stroke, a dash and a fill', () {
    expect(having(hasStroke), ['s', 'g', 'p', 'k', 'r', 'e', 'o']);
    expect(having(hasDash), ['s', 'p', 'k', 'r', 'e', 'o']);
    expect(having(hasFill), ['g', 'p', 'k', 'e', 'o']);
  });

  test('the fill shown is the stored one, or the kind\'s own', () {
    expect(shownFill(polygon), isNull);
    expect(shownFill(plane), patchFillAlpha);
    expect(shownFill(sphere), roundSolidAlpha);
  });

  test('no fill is null for a polygon and 0 for a plane or a solid, and '
      'reads back as none for all', () {
    const filled = ObjectAttributes(fillAlpha: 0.4);
    expect(withFill(polygon, filled, null).fillAlpha, isNull);
    for (final object in [plane, sphere]) {
      final none = withFill(object, filled, null);
      expect(none.fillAlpha, 0);
      object.attributes = none;
      expect(shownFill(object), isNull);
    }
    expect(withFill(polygon, filled, 0.7).fillAlpha, 0.7);
  });
}

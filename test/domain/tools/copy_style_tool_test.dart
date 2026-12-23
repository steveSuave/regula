import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/copy_style_tool.dart';
import 'package:regula/domain/tools/tool.dart';

/// Every attribute away from its default.
const _loud = ObjectAttributes(
  name: 'loud',
  colorArgb: 0xFF123456,
  visible: false,
  labelVisible: false,
  showValue: true,
  valueDecimals: 4,
  labelDx: 11,
  labelDy: 12,
  labelFontSize: 30,
  strokeWidth: 7,
  dashPeriod: 9,
  tickMarks: 3,
  pointSize: 13,
  angleMarkerRadius: 77,
  fillAlpha: 0.6,
  lineClip: 2,
);

/// What every copy brings, whatever the kinds.
const _common = ObjectAttributes(colorArgb: 0xFF123456, labelFontSize: 30);

void main() {
  late FreePoint a;
  late FreePoint b;
  late Segment segment;
  late VertexAngle angle;
  late Polygon polygon;
  late CircleCenterPoint circle;
  late DistanceMeasurement measure;
  late ThreePointPlane plane;

  setUp(() {
    a = FreePoint(id: 'a', position: Vec2.zero);
    b = FreePoint(id: 'b', position: const Vec2(4, 0));
    final c = FreePoint(id: 'c', position: const Vec2(1, 3));
    segment = Segment(id: 's', point1: a, point2: b);
    angle = VertexAngle(id: 'g', arm1: b, vertex: a, arm2: c);
    polygon = Polygon(id: 'p', vertices: [a, b, c]);
    circle = CircleCenterPoint(id: 'k', center: a, onCircle: b);
    measure = DistanceMeasurement(id: 'd', point1: a, point2: b);
    plane = ThreePointPlane(id: 'e', point1: a, point2: b, point3: c);
  });

  ToolResult tap(CopyStyleTool tool, GeoObject target) =>
      tool.onInput(ToolInput(Vec2.zero, hit: target));

  ObjectAttributes copied(GeoObject source, GeoObject target) {
    source.attributes = _loud;
    final result = tap(CopyStyleTool(source), target) as ToolCommitted;
    final command = result.command as ChangeAttributesCommand;
    expect(command.newAttributes.keys, [target.id]);
    return command.newAttributes[target.id]!;
  }

  test('each kind gets what both kinds have, and nothing else', () {
    expect(copied(a, b), _common.copyWith(pointSize: 13));
    expect(
      copied(segment, circle),
      _common.copyWith(strokeWidth: 7, dashPeriod: 9),
    );
    expect(
      copied(circle, polygon),
      _common.copyWith(strokeWidth: 7, dashPeriod: 9, fillAlpha: 0.6),
    );
    expect(
      copied(angle, polygon),
      _common.copyWith(strokeWidth: 7, fillAlpha: 0.6),
      reason: 'an angle has no dash to give',
    );
    expect(copied(polygon, measure), _common);
    expect(copied(measure, b), _common);
  });

  test('an angle gives another its marker size', () {
    final other = VertexAngle(
      id: 'g2',
      arm1: a,
      vertex: b,
      arm2: segment.point1,
    );
    expect(
      copied(angle, other),
      _common.copyWith(strokeWidth: 7, angleMarkerRadius: 77, fillAlpha: 0.6),
    );
  });

  test('Auto and no fill are copied too', () {
    polygon.attributes = _loud;
    final result = tap(CopyStyleTool(circle), polygon) as ToolCommitted;
    final styled =
        (result.command as ChangeAttributesCommand).newAttributes['p']!;
    expect(styled.colorArgb, isNull);
    expect(styled.fillAlpha, isNull);
    expect(styled.name, 'loud');
    expect(styled.tickMarks, 3);
  });

  test('fill goes over as it is seen', () {
    ObjectAttributes over(GeoObject source, GeoObject target) =>
        ObjectStyle.of(source).appliedTo(target);
    expect(over(plane, polygon).fillAlpha, patchFillAlpha);
    expect(over(polygon, plane).fillAlpha, 0);
    final other = ThreePointPlane(
      id: 'e2',
      point1: b,
      point2: a,
      point3: polygon.vertices.last,
    );
    expect(
      over(plane, other).fillAlpha,
      isNull,
      reason: 'two planes at their own tint already look the same',
    );
  });

  test('a tap on nothing, on the source, or on a twin is ignored', () {
    segment.attributes = _loud;
    final tool = CopyStyleTool(segment);
    expect(tool.onInput(const ToolInput(Vec2.zero)), isA<ToolIgnored>());
    expect(tap(tool, segment), isA<ToolIgnored>());
    final twin = Segment(
      id: 't',
      point1: b,
      point2: a,
      attributes: _loud.copyWith(name: 'twin', visible: true),
    );
    expect(tap(tool, twin), isA<ToolIgnored>());
  });

  test('the style is the one picked up, whatever becomes of the source', () {
    segment.attributes = _loud;
    final tool = CopyStyleTool(segment);
    segment.attributes = const ObjectAttributes();
    tool.reset();
    final result = tap(tool, circle) as ToolCommitted;
    expect(
      (result.command as ChangeAttributesCommand)
          .newAttributes['k']!
          .strokeWidth,
      7,
    );
    expect(tool.hasPartialInput, isFalse);
  });
}

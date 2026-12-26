// Intent 018, outcome 3: what a selection box takes, asked of what the
// screen shows.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/bifocal_conic.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/ray.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/presentation/canvas/canvas_hit_tester.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

const _size = Size(800, 600);

CanvasViewport _camera({double tilt = 0, double rotation = 0}) =>
    CanvasViewport(
      ViewportState(pan: const Vec2(-400, 300), tilt: tilt, rotation: rotation),
    );

/// The cameras every kind is asked under: the plan, the plan turned, the
/// oblique view, from the front and from below.
final _cameras = {
  'plan': _camera(),
  'turned plan': _camera(rotation: 0.6),
  'oblique': _camera(tilt: math.pi / 3, rotation: 0.3),
  'front': _camera(tilt: math.pi / 2),
  'below': _camera(tilt: 2.4, rotation: -0.8),
};

void main() {
  late Construction c;
  setUp(() => c = Construction());

  T add<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      add(FreePoint(id: id, position: Vec2(x, y), height: height));

  Set<String> within(CanvasViewport camera, Rect box) => {
    for (final o in const SpaceHitTester().objectsWithin(
      c.objects,
      camera,
      _size,
      box,
    ))
      o.id,
  };

  /// The box around the ink of [object], and whether [object] is taken
  /// by it, a pixel larger, and with each side in turn pulled in.
  void expectTight(GeoObject object, {double pull = 2}) {
    for (final MapEntry(key: name, value: camera) in _cameras.entries) {
      final ink = screenInkOf(c.objects, camera, _size, object);
      final points = [
        ?ink.dot,
        for (final (a, b) in ink.segments) ...[a, b],
        ...?ink.fill,
        for (final face in ink.faces) ...face.loop,
      ];
      final xs = points.map((p) => p.dx);
      final ys = points.map((p) => p.dy);
      final box = Rect.fromLTRB(
        xs.reduce(math.min) - 1.5,
        ys.reduce(math.min) - 1.5,
        xs.reduce(math.max) + 1.5,
        ys.reduce(math.max) + 1.5,
      );
      final reason = '${object.runtimeType}, $name';
      expect(within(camera, box), contains(object.id), reason: reason);
      final d = 1.5 + pull;
      for (final smaller in [
        Rect.fromLTRB(box.left + d, box.top, box.right, box.bottom),
        Rect.fromLTRB(box.left, box.top + d, box.right, box.bottom),
        Rect.fromLTRB(box.left, box.top, box.right - d, box.bottom),
        Rect.fromLTRB(box.left, box.top, box.right, box.bottom - d),
      ]) {
        expect(
          within(camera, smaller),
          isNot(contains(object.id)),
          reason: '$reason, $smaller',
        );
      }
    }
  }

  const everything = Rect.fromLTRB(-1e7, -1e7, 1e7, 1e7);

  test('each kind is taken by the box round it and by none smaller', () {
    final a = point('a', -60, -50);
    final b = point('b', 80, -40);
    final d = point('d', 10, 70);
    final apex = point('apex', 5, 0, 90);
    final o = point('o', 0, 0);
    final slope = add(
      ThreePointPlane(id: 'slope', point1: a, point2: b, point3: apex),
    );
    final inSlope = add(
      FreePoint(id: 'in', position: const Vec2(40, 30), plane: slope),
    );
    final base = add(FixedRadiusCircle(id: 'k', center: o, radius: 50));
    final top = add(RaisedPoint(id: 'top', foot: o, height: 70));
    final cylinder = add(Cylinder(id: 'cyl', base: base, top: top));
    final end = add(
      FacePlane(id: 'end', solid: cylinder, face: Cylinder.farEnd),
    );
    for (final object in [
      apex,
      add(Segment(id: 'edge', point1: a, point2: apex)),
      add(Segment(id: 'flat edge', point1: a, point2: b)),
      add(Polygon(id: 'lifted', vertices: [a, b, apex])),
      add(Pyramid(id: 'py', base: [a, b, d], apex: apex)),
      base,
      add(FixedRadiusCircle(id: 'turned', center: inSlope, radius: 25)),
      add(Cone(id: 'cone', base: base, apex: top)),
      cylinder,
      add(SolidEndCircle(id: 'far', plane: end)),
      add(Sphere(id: 'ball', centre: o, through: a)),
      slope,
    ]) {
      expectTight(object);
    }
  });

  test('a section is what is drawn of it, and not its whole conic', () {
    final o = point('o', 0, 0);
    final base = add(FixedRadiusCircle(id: 'k', center: o, radius: 60));
    final apex = add(RaisedPoint(id: 'top', foot: o, height: 90));
    final cone = add(Cone(id: 'cone', base: base, apex: apex));
    final plane = add(
      ThreePointPlane(
        id: 'pl',
        point1: point('p1', 20, -10),
        point2: point('p2', 20, 40),
        point3: point('p3', 5, 0, 60),
      ),
    );
    final section = add(RoundSection(id: 's', plane: plane, solid: cone));
    expect(section.isDefined, isTrue);
    expectTight(section);
  });

  test('an ellipse is asked whole, also where it leaves the canvas', () {
    // Its right part is past the canvas's edge, at x = 800.
    final conic = add(
      BifocalConic(
        id: 'e',
        focus1: point('f1', 330, 0),
        focus2: point('f2', 430, 0),
        point: point('t', 380, 60),
        difference: false,
      ),
    );
    final camera = _camera(tilt: 1);
    expect(conic.circle, isNull);
    expect(within(camera, Offset.zero & _size), isNot(contains('e')));
    expect(within(camera, const Rect.fromLTRB(0, 0, 900, 600)), contains('e'));
  });

  test('what runs off to infinity is never inside', () {
    final a = point('a', 0, 0);
    final up = point('up', 50, 0, 40);
    final b = point('b', 50, 20);
    add(LineThroughTwoPoints(id: 'flat', point1: a, point2: b));
    add(LineThroughTwoPoints(id: 'line', point1: a, point2: up));
    add(Ray(id: 'ray', origin: a, through: up));
    for (final camera in _cameras.values) {
      expect(within(camera, everything), {'a', 'up', 'b'});
    }
  });

  test('hidden, undefined and scaffolding objects are passed over', () {
    final a = point('a', 0, 0);
    final b = point('b', 50, 0);
    final up = point('up', 20, 30, 60);
    final solid = add(
      Pyramid(id: 'py', base: [a, b, point('d', 0, 50)], apex: up),
    );
    final face = add(FacePlane(id: 'face', solid: solid, face: 1));
    add(ChartPoint(id: 'adapter', source: up, plane: face));
    add(
      Segment(
        id: 'hidden',
        point1: a,
        point2: up,
        attributes: const ObjectAttributes(visible: false),
      ),
    );
    add(
      ThreePointPlane(
        id: 'collapsed',
        point1: a,
        point2: b,
        point3: point('ab', 25, 0),
      ),
    );
    for (final camera in _cameras.values) {
      expect(within(camera, everything), {'a', 'b', 'd', 'up', 'py', 'ab'});
    }
  });

  test('an angle and a value of space count by where they hang', () {
    final a = point('a', 0, 0);
    final b = point('b', 80, 0);
    final up = point('up', 20, 30, 60);
    final angle = add(VertexAngle(id: 'angle', arm1: b, vertex: a, arm2: up));
    final solid = add(
      Pyramid(id: 'py', base: [a, b, point('d', 0, 70)], apex: up),
    );
    final volume = add(VolumeMeasurement(id: 'v', solid: solid));
    for (final camera in _cameras.values) {
      final vertex = camera.spaceToScreen(angle.spaceAngle!.vertex);
      final hangs = camera.spaceToScreen(volume.spaceAnchor!);
      Rect at(Offset p) => Rect.fromCenter(center: p, width: 1, height: 1);
      expect(within(camera, at(vertex)), containsAll(['angle', 'a']));
      expect(within(camera, at(hangs)), contains('v'));
      expect(within(camera, at(hangs)), isNot(contains('angle')));
    }
  });

  test('in plan, objects of the base plane get the planar answer', () {
    final a = point('a', -60, -50);
    final b = point('b', 80, -40);
    final d = point('d', 10, 70);
    add(Segment(id: 's', point1: a, point2: b));
    add(CircleCenterPoint(id: 'k', center: a, onCircle: d));
    add(Arc(id: 'arc', start: a, via: d, end: b));
    add(Polygon(id: 'p', vertices: [a, b, d]));
    final random = math.Random(18);
    for (final rotation in const [0.0, 0.7, -2.0]) {
      final camera = _camera(rotation: rotation);
      for (var i = 0; i < 400; i++) {
        final box = Rect.fromPoints(
          Offset(random.nextDouble() * 800, random.nextDouble() * 600),
          Offset(random.nextDouble() * 800, random.nextDouble() * 600),
        );
        final planar = const CanvasHitTester().objectsContainedIn(c.objects, (
          p,
        ) {
          final at = camera.worldToScreen(p);
          return at.dx >= box.left &&
              at.dx <= box.right &&
              at.dy >= box.top &&
              at.dy <= box.bottom;
        }, cardinalAngle: -rotation);
        expect(within(camera, box), {for (final o in planar) o.id});
      }
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/centroid.dart';
import 'package:regula/domain/construction/objects/circle_center.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circle_segment.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/fixed_angle_line.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/harmonic_conjugate_point.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_angle.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/projection_point.dart';
import 'package:regula/domain/construction/objects/ratio_apollonius_circle.dart';
import 'package:regula/domain/construction/objects/ray.dart';
import 'package:regula/domain/construction/objects/scaled_compass_circle.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/stated_radius_circle.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/math/rational.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

import '../../kitchen_sink.dart';

void main() {
  test('the kinds of intent 019', () {
    final c = buildMoreSpheres();
    expect(
      {
        for (final id in [
          'across',
          'stated',
          'o',
          'touching',
          'shared',
          'circle',
        ])
          id: objectKindLabel(c.byId(id)!),
      },
      {
        'across': 'Sphere (radius 41.23)',
        'stated': 'Sphere (radius 60)',
        'o': 'Centre of a sphere',
        'touching': 'Tangent plane',
        'shared': 'Plane two spheres share',
        'circle': 'Spheres meet',
      },
    );
    expect(objectKindLabel(c.byId('around')!), startsWith('Sphere (radius '));
    final cube = buildCubeSpheres();
    expect(objectKindLabel(cube.byId('around')!), 'Sphere (radius 103.92)');
    expect(objectKindLabel(cube.byId('inside')!), 'Sphere (radius 60)');
  });

  test('a point glued to a sphere says so (intent 022)', () {
    final c = buildPointOnSphere();
    expect(objectKindLabel(c.byId('p')!), 'Point on a sphere');
    expect(objectKindLabel(c.byId('top')!), 'Point on a sphere');
  });

  test('an arc of a great circle and its plane say so (intent 031)', () {
    final c = buildGreatCircleArc();
    expect(objectKindLabel(c.byId('ab')!), 'Great-circle arc');
    expect(objectKindLabel(c.byId('bc')!), 'Great-circle arc');
    expect(objectKindLabel(c.byId('abp')!), 'Plane of a great-circle arc');
  });

  test('a triangle on a sphere and an angle between two arcs say so '
      '(intent 031)', () {
    final c = buildSphericalTriangle();
    expect(objectKindLabel(c.byId('t')!), 'Spherical triangle');
    expect(objectKindLabel(c.byId('ang')!), 'Angle between arcs');
  });

  test('a point glued to the side of a cone or a cylinder says which '
      '(intent 030)', () {
    final c = buildPointOnSide();
    expect(objectKindLabel(c.byId('p')!), 'Point on a cone');
    expect(objectKindLabel(c.byId('apex')!), 'Point on a cone');
    expect(objectKindLabel(c.byId('q')!), 'Point on a cylinder');
    expect(objectKindLabel(c.byId('pf')!), 'Foot of a generator');
    expect(objectKindLabel(c.byId('qt')!), 'Far end of a generator');
  });

  final a = FreePoint(id: 'a', position: Vec2.zero);
  final b = FreePoint(id: 'b', position: const Vec2(4, 0));
  final c = FreePoint(id: 'c', position: const Vec2(2, 3));
  final line1 = LineThroughTwoPoints(id: 'l1', point1: a, point2: b);
  final line2 = LineThroughTwoPoints(id: 'l2', point1: a, point2: c);

  test('a round solid says its size, and only its kind while it has '
      'none', () {
    final lifted = FreePoint(id: 'up', position: const Vec2(3, 4), height: 12);
    expect(
      objectKindLabel(Sphere(id: 's', centre: a, through: lifted)),
      'Sphere (radius 13)',
    );
    expect(objectKindLabel(Sphere(id: 's0', centre: a, through: a)), 'Sphere');
    final ring = CircleCenterPoint(id: 'ring', center: a, onCircle: b);
    // Leaning: the height is over the base, not along the axis.
    final far = FreePoint(id: 'far', position: const Vec2(30, 0), height: -2.5);
    expect(
      objectKindLabel(Cone(id: 'k', base: ring, apex: far)),
      'Cone (radius 4, height 2.5)',
    );
    expect(
      objectKindLabel(Cylinder(id: 'y', base: ring, top: lifted)),
      'Cylinder (radius 4, height 12)',
    );
    final none = CircleCenterPoint(id: 'none', center: a, onCircle: a);
    expect(objectKindLabel(Cone(id: 'k0', base: none, apex: far)), 'Cone');
    final end = FacePlane(
      id: 'end',
      solid: Cylinder(id: 'y2', base: ring, top: lifted),
      face: Cylinder.farEnd,
    );
    expect(
      objectKindLabel(SolidEndCircle(id: 'e', plane: end)),
      'End of a cylinder',
    );
  });

  test('concrete types shadow their kind fallback', () {
    expect(objectKindLabel(a), 'Point');
    expect(
      objectKindLabel(Midpoint(id: 'm', point1: a, point2: b)),
      'Midpoint',
    );
    expect(
      objectKindLabel(
        IntersectionPoint(
          id: 'x',
          curve1: line1,
          curve2: line2,
          branchIndex: 0,
        ),
      ),
      'Intersection point',
    );
    expect(
      objectKindLabel(Centroid(id: 'g', vertex1: a, vertex2: b, vertex3: c)),
      'Centroid',
    );
    expect(
      objectKindLabel(
        CircleCenter(
          id: 'cc',
          circle: CircleCenterPoint(id: 'k2', center: a, onCircle: b),
        ),
      ),
      'Circle center',
    );
    expect(
      objectKindLabel(ProjectionPoint(id: 'pr', point: c, line: line1)),
      'Projection point',
    );
    expect(
      objectKindLabel(HomotheticPoint(id: 'ho', point: c, center: a, ratio: 2)),
      'Homothetic point',
    );
    expect(
      objectKindLabel(
        HarmonicConjugatePoint(id: 'hc', point1: a, point2: b, point3: c),
      ),
      'Harmonic conjugate',
    );
  });

  test('line kinds', () {
    expect(objectKindLabel(line1), 'Line');
    expect(objectKindLabel(Segment(id: 's', point1: a, point2: b)), 'Segment');
    expect(objectKindLabel(Ray(id: 'r', origin: a, through: b)), 'Ray');
    expect(
      objectKindLabel(PerpendicularLine(id: 'p', through: c, reference: line1)),
      'Perpendicular line',
    );
  });

  test('circle and angle kinds', () {
    expect(
      objectKindLabel(CircleCenterPoint(id: 'k', center: a, onCircle: b)),
      'Circle',
    );
    expect(objectKindLabel(Arc(id: 'arc', start: a, via: c, end: b)), 'Arc');
    expect(
      objectKindLabel(CircleSegment(id: 'cs', start: a, via: b, end: c)),
      'Circle segment',
    );
    expect(
      objectKindLabel(Sector(id: 'sec', center: a, start: b, end: c)),
      'Sector',
    );
    expect(
      objectKindLabel(VertexAngle(id: 'v', arm1: a, vertex: b, arm2: c)),
      'Angle',
    );
    expect(
      objectKindLabel(LineAngle(id: 'la', line1: line1, line2: line2)),
      'Angle between lines',
    );
  });

  test('the constant-stating kinds spell their exact value in the label', () {
    expect(
      objectKindLabel(
        FixedAngleLine(
          id: 'fa',
          through: c,
          reference: line1,
          turn: Rational.fromInts(1, 3),
        ),
      ),
      'Line at 60°',
    );
    expect(
      objectKindLabel(
        FixedAngleLine(
          id: 'fb',
          through: c,
          reference: line1,
          turn: Rational.fromInts(1, 8),
        ),
      ),
      'Line at 45/2°',
      reason: 'exact, never a rounded decimal',
    );
    expect(
      objectKindLabel(
        StatedRadiusCircle(
          id: 'sr',
          center: a,
          radius: Rational.fromInts(5, 2),
        ),
      ),
      'Circle of radius 5/2',
    );
    expect(
      objectKindLabel(
        ScaledCompassCircle(
          id: 'sc',
          center: c,
          radiusPoint1: a,
          radiusPoint2: b,
          factor: Rational.fromInts(3, 2),
        ),
      ),
      'Compass circle × 3/2',
    );
    expect(
      objectKindLabel(
        RatioApolloniusCircle(
          id: 'ra',
          point1: a,
          point2: b,
          ratio: Rational.whole(2),
        ),
      ),
      'Apollonius circle, ratio 2',
    );
  });
}

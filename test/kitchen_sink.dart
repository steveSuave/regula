import 'dart:math' as math;

import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/angle_bisector_line.dart';
import 'package:regula/domain/construction/objects/apollonius_circle.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/arc_angle.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/bifocal_conic.dart';
import 'package:regula/domain/construction/objects/central_reflection_point.dart';
import 'package:regula/domain/construction/objects/centroid.dart';
import 'package:regula/domain/construction/objects/circle_center.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circumcenter.dart';
import 'package:regula/domain/construction/objects/circumscribed_sphere.dart';
import 'package:regula/domain/construction/objects/compass_circle.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/diameter_circle.dart';
import 'package:regula/domain/construction/objects/diameter_sphere.dart';
import 'package:regula/domain/construction/objects/dihedral_angle.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/five_point_conic.dart';
import 'package:regula/domain/construction/objects/fixed_angle_line.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/focal_conic.dart';
import 'package:regula/domain/construction/objects/four_point_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/harmonic_conjugate_point.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/incenter.dart';
import 'package:regula/domain/construction/objects/inscribed_circle.dart';
import 'package:regula/domain/construction/objects/inscribed_sphere.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/line_angle.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_plane_angle.dart';
import 'package:regula/domain/construction/objects/line_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_plane_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_point_plane.dart';
import 'package:regula/domain/construction/objects/line_solid_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/locus.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/nine_point_circle.dart';
import 'package:regula/domain/construction/objects/orthocenter.dart';
import 'package:regula/domain/construction/objects/parallel_line.dart';
import 'package:regula/domain/construction/objects/parallel_plane.dart';
import 'package:regula/domain/construction/objects/perpendicular_bisector_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_plane.dart';
import 'package:regula/domain/construction/objects/perpendicular_to_plane_line.dart';
import 'package:regula/domain/construction/objects/plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/plane_intersection_line.dart';
import 'package:regula/domain/construction/objects/plane_trace_line.dart';
import 'package:regula/domain/construction/objects/point_line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/point_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/polar_line.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/projection_point.dart';
import 'package:regula/domain/construction/objects/proportional_raised_point.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/radical_axis_line.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/ratio_apollonius_circle.dart';
import 'package:regula/domain/construction/objects/ray.dart';
import 'package:regula/domain/construction/objects/reflected_point.dart';
import 'package:regula/domain/construction/objects/rotated_point.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/scaled_compass_circle.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/segment_ratio_point.dart';
import 'package:regula/domain/construction/objects/side_line_end.dart';
import 'package:regula/domain/construction/objects/slope_measurement.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/space_line_angle.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_center.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_meet_plane.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/spherical_triangle.dart';
import 'package:regula/domain/construction/objects/stated_radius_circle.dart';
import 'package:regula/domain/construction/objects/surface_area_measurement.dart';
import 'package:regula/domain/construction/objects/tangent_line.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/objects/two_line_bisector_line.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/rational.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/domain/projective/space/sphere_parameter.dart';
import 'package:regula/domain/tools/cut_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/section_parts.dart';
import 'package:regula/domain/tools/solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';

/// A construction using every concrete [GeoObject] kind at least once,
/// with non-default attributes sprinkled in. Shared safety net: a kind
/// missing from the codec fails its round-trip test, and a kind whose
/// projective bridge disagrees with its affine view fails the bridge test.
Construction buildKitchenSink() {
  final construction = Construction();
  final a = FreePoint(
    id: 'a',
    position: const Vec2(0, 0),
    attributes: const ObjectAttributes(
      name: 'A',
      colorArgb: 0xFFAA3366,
      labelVisible: false,
      labelDx: 14,
      labelDy: 9,
      pointSize: 6,
    ),
  );
  final b = FreePoint(id: 'b', position: const Vec2(4, 0));
  final c = FreePoint(id: 'c', position: const Vec2(1, 3));
  construction
    ..add(a)
    ..add(b)
    ..add(c);

  // Non-default lineClip (Phase 44) so the round-trip must carry it.
  final lineAb = LineThroughTwoPoints(
    id: 'lab',
    point1: a,
    point2: b,
    attributes: const ObjectAttributes(lineClip: 1),
  );
  final ratio = SegmentRatioPoint(
    id: 'ratio',
    point1: a,
    point2: b,
    ratio: 2.25,
  );
  construction
    ..add(Midpoint(id: 'mid', point1: a, point2: b))
    ..add(ratio)
    ..add(lineAb)
    ..add(
      Segment(
        id: 'seg',
        point1: a,
        point2: c,
        attributes: const ObjectAttributes(
          strokeWidth: 4,
          visible: false,
          dashPeriod: 8,
          labelFontSize: 16,
          showValue: true,
          tickMarks: 2,
        ),
      ),
    )
    ..add(Ray(id: 'ray', origin: b, through: c))
    ..add(Centroid(id: 'cent', vertex1: a, vertex2: b, vertex3: c))
    ..add(Orthocenter(id: 'orth', vertex1: a, vertex2: b, vertex3: c))
    ..add(Incenter(id: 'inc', vertex1: a, vertex2: b, vertex3: c))
    ..add(Circumcenter(id: 'circ', vertex1: a, vertex2: b, vertex3: c));

  final perp = PerpendicularLine(id: 'perp', through: c, reference: lineAb);
  final circle = CircleCenterPoint(id: 'cc', center: a, onCircle: b);
  final tpc = ThreePointCircle(id: 'tpc', point1: a, point2: b, point3: c);
  final arc = Arc(id: 'arc', start: a, via: c, end: b);
  final sector = Sector(
    id: 'sec',
    center: a,
    start: b,
    end: c,
    attributes: const ObjectAttributes(fillAlpha: 0.25),
  );
  construction
    ..add(perp)
    ..add(ParallelLine(id: 'par', through: c, reference: lineAb))
    ..add(AngleBisectorLine(id: 'bis', arm1: a, vertex: b, arm2: c))
    ..add(PerpendicularBisectorLine(id: 'pbis', point1: a, point2: c))
    ..add(circle)
    ..add(CircleCenter(id: 'ccen', circle: circle))
    ..add(
      TwoLineBisectorLine(id: 'llbis', line1: lineAb, line2: perp, branch: 1),
    )
    // The ratio point sits at (9, 0), outside the radius-4 circle, so the
    // tangent is defined and its geometry participates in the round-trip.
    ..add(TangentLine(id: 'tan', point: ratio, circle: circle, branch: 1))
    ..add(PolarLine(id: 'pol', point: ratio, circle: circle))
    ..add(tpc)
    ..add(NinePointCircle(id: 'npc', vertex1: a, vertex2: b, vertex3: c))
    ..add(InscribedCircle(id: 'insc', vertex1: a, vertex2: b, vertex3: c))
    ..add(ApolloniusCircle(id: 'apo', point1: a, point2: b, point3: c))
    ..add(RadicalAxisLine(id: 'rax', circle1: circle, circle2: tpc))
    ..add(FixedRadiusCircle(id: 'frc', center: c, radius: 2.5))
    ..add(
      CompassCircle(id: 'comp', radiusPoint1: a, radiusPoint2: b, center: c),
    )
    ..add(DiameterCircle(id: 'dia', point1: a, point2: c))
    ..add(arc)
    ..add(sector)
    ..add(
      VertexAngle(
        id: 'vang',
        arm1: a,
        vertex: b,
        arm2: c,
        attributes: const ObjectAttributes(
          angleMarkerRadius: 28,
          fillAlpha: 0.25,
        ),
      ),
    )
    // One legacy (null signs — must encode with no params and decode back
    // to the acute fold) and one tap-picked wedge.
    ..add(LineAngle(id: 'lang', line1: lineAb, line2: perp))
    ..add(
      LineAngle(id: 'lang2', line1: lineAb, line2: perp, sign1: -1, sign2: 1),
    )
    ..add(
      IntersectionPoint(
        id: 'int',
        curve1: lineAb,
        curve2: circle,
        branchIndex: 1,
      ),
    )
    ..add(PointOnObject(id: 'poo', curve: circle, parameter: 1.25));
  // Non-default locus params, so the round-trip must carry all three;
  // the traced midpoint exercises the constructor's driver-dependency
  // walk on the decode side.
  final locusDriver = PointOnObject(id: 'ldrv', curve: circle, parameter: 0.5);
  final locusTrace = Midpoint(id: 'ltrace', point1: locusDriver, point2: a);
  construction
    ..add(locusDriver)
    ..add(locusTrace)
    ..add(
      Locus(
        id: 'locus',
        driver: locusDriver,
        traced: locusTrace,
        sampleCount: 16,
        center: 0.5,
        halfSpan: 40,
      ),
    );
  // Four vertices, so the round-trip exercises variable arity beyond
  // the minimum three (the ratio point sits at (9, 0)).
  final poly = Polygon(
    id: 'poly',
    vertices: [a, b, ratio, c],
    attributes: const ObjectAttributes(fillAlpha: 0.25),
  );
  construction
    ..add(poly)
    ..add(DistanceMeasurement(id: 'dist', point1: a, point2: c))
    // Both allowed subject kinds, so the any(0) + constructor validation
    // path round-trips each.
    ..add(AreaMeasurement(id: 'parea', subject: poly))
    ..add(AreaMeasurement(id: 'carea', subject: circle))
    // All three circular subject shapes: circumference, arc length,
    // sector perimeter.
    ..add(LengthMeasurement(id: 'clen', subject: circle))
    ..add(LengthMeasurement(id: 'alen', subject: arc))
    ..add(LengthMeasurement(id: 'slen', subject: sector))
    ..add(SlopeMeasurement(id: 'slope', subject: lineAb))
    ..add(ReflectedPoint(id: 'refl', point: c, mirror: lineAb))
    ..add(ProjectionPoint(id: 'proj', point: c, line: lineAb))
    // Non-default negative ratio, so the round-trip must carry it.
    ..add(HomotheticPoint(id: 'homo', point: c, center: a, ratio: -1.5))
    ..add(
      HarmonicConjugatePoint(id: 'harm', point1: a, point2: b, point3: ratio),
    )
    ..add(CentralReflectionPoint(id: 'crefl', point: c, center: a))
    ..add(RotatedPoint(id: 'rot', point: b, center: a, angle: 0.75))
    ..add(TranslatedPoint(id: 'trans', point: c, vectorFrom: a, vectorTo: b))
    // One referencing text (parents re-bound positionally against the
    // content's referenceNames on decode) and one static text (empty
    // parents, pure literal).
    ..add(
      ExpressionText(
        id: 'text',
        content: 'AC = {dist(A, C)} u',
        anchor: const Vec2(2, 5),
        references: [a, c],
      ),
    )
    ..add(
      ExpressionText(
        id: 'text2',
        content: 'plain note',
        anchor: const Vec2(-1, -2),
        references: const [],
      ),
    );
  return construction;
}

/// The kinds added *after* format version 1 — a second construction
/// rather than more of [buildKitchenSink].
///
/// [buildKitchenSink] is frozen bit-for-bit by
/// `test/fixtures/v1/kitchen-sink-v1.json`, which the v1 corpus decodes
/// and compares against the live builder (Phase 118). That file is what a
/// v1 app wrote, so a kind v1 never knew cannot honestly appear in it —
/// and the pin is the point, not an obstacle. Post-v1 kinds live here
/// instead, and the sweeps that mean "every concrete kind" run over both.
///
/// Every kind here still encodes to a v1 *document*: adding an object type
/// is novelty, not misreading (DECISIONS §"The version field is a requirement,
/// not a build number") — a v1 reader refuses the unknown type outright
/// rather than drawing the wrong thing.
Construction buildPostV1Kinds() {
  final construction = Construction();
  // Five points of the ellipse x²/4 + y² = 1, so the conic is a genuine
  // one: `circle` is null and only the projective view carries it.
  final points = [
    for (final (i, t) in const [0.0, 1.0, 2.0, 3.0, 4.0].indexed)
      FreePoint(id: 'q$i', position: Vec2(2 * math.cos(t), math.sin(t))),
  ];
  for (final point in points) {
    construction.add(point);
  }
  construction.add(
    FivePointConic(
      id: 'conic',
      points: points,
      attributes: const ObjectAttributes(name: 'K', colorArgb: 0xFF2277BB),
    ),
  );

  // The metric conics (Phase 120b). A parabola, so the stored
  // eccentricity is the one a round-trip must carry exactly; and both
  // bifocal branches over the same three points, so the `difference`
  // flag is the only thing telling them apart.
  final focus = FreePoint(id: 'focus', position: const Vec2(2, -1));
  final directrix = LineThroughTwoPoints(
    id: 'directrix',
    point1: FreePoint(id: 'd1', position: const Vec2(-4, -3)),
    point2: FreePoint(id: 'd2', position: const Vec2(-4, 5)),
  );
  final f1 = FreePoint(id: 'f1', position: const Vec2(-3, 0));
  final f2 = FreePoint(id: 'f2', position: const Vec2(3, 0));
  final on = FreePoint(id: 'on', position: const Vec2(1, 4));
  construction
    ..add(focus)
    ..add(directrix.point1)
    ..add(directrix.point2)
    ..add(directrix)
    ..add(
      FocalConic(
        id: 'parabola',
        focus: focus,
        directrix: directrix,
        eccentricity: 1,
        attributes: const ObjectAttributes(name: 'P', strokeWidth: 2),
      ),
    )
    ..add(
      FocalConic(
        id: 'focal',
        focus: focus,
        directrix: directrix,
        eccentricity: 0.5,
      ),
    )
    ..add(f1)
    ..add(f2)
    ..add(on)
    ..add(
      BifocalConic(
        id: 'ellipse',
        focus1: f1,
        focus2: f2,
        point: on,
        difference: false,
      ),
    )
    ..add(
      BifocalConic(
        id: 'hyperbola',
        focus1: f1,
        focus2: f2,
        point: on,
        difference: true,
        attributes: const ObjectAttributes(dashPeriod: 6),
      ),
    );

  // The constant-stating carriers (Phase 182). Values chosen so the
  // exactness pin bites: 1/3 is not a binary double, so a codec that
  // rounded through one would fail the params test.
  final anchorA = FreePoint(id: 'csa', position: const Vec2(6, 0));
  final anchorB = FreePoint(id: 'csb', position: const Vec2(8, 0));
  final anchorC = FreePoint(id: 'csc', position: const Vec2(6, 3));
  final baseline = LineThroughTwoPoints(
    id: 'cline',
    point1: anchorA,
    point2: anchorB,
  );
  construction
    ..add(anchorA)
    ..add(anchorB)
    ..add(anchorC)
    ..add(baseline)
    ..add(
      FixedAngleLine(
        id: 'fal',
        through: anchorC,
        reference: baseline,
        turn: Rational.fromInts(1, 3),
      ),
    )
    ..add(
      StatedRadiusCircle(
        id: 'src',
        center: anchorA,
        radius: Rational.fromInts(5, 3),
      ),
    )
    ..add(
      ScaledCompassCircle(
        id: 'scc',
        center: anchorC,
        radiusPoint1: anchorA,
        radiusPoint2: anchorB,
        factor: Rational.fromInts(2, 3),
      ),
    )
    ..add(
      RatioApolloniusCircle(
        id: 'rac',
        point1: anchorA,
        point2: anchorB,
        ratio: Rational.fromInts(1, 3),
      ),
    );
  return construction;
}

/// The kinds that exist in space (intent 004, milestone 2): a third
/// construction, for the same reason [buildPostV1Kinds] is a second. A
/// document holding any of these is version 4, so it cannot share a
/// builder with the kinds whose documents must stay version 1.
///
/// A unit square ABCD on the base plane, an apex O lifted over it, and
/// every space kind once: the planes OAB (three points), through the
/// edge CD and O (line and point), through O perpendicular to OA, and
/// through O parallel to the base's own plane ABC; the height from O to
/// ABC and its foot; and the line where two faces meet.
Construction buildSpaceKinds() {
  final a = FreePoint(id: 'sa', position: const Vec2(0, 0));
  final b = FreePoint(id: 'sb', position: const Vec2(4, 0));
  final c = FreePoint(id: 'sc', position: const Vec2(4, 4));
  final d = FreePoint(id: 'sd', position: const Vec2(0, 4));
  final o = FreePoint(id: 'so', position: const Vec2(2, 2), height: 3);
  final oa = Segment(id: 'soa', point1: o, point2: a);
  final cd = LineThroughTwoPoints(id: 'scd', point1: c, point2: d);
  final base = ThreePointPlane(id: 'sbase', point1: a, point2: b, point3: c);
  final oab = ThreePointPlane(
    id: 'soab',
    point1: o,
    point2: a,
    point3: b,
    attributes: const ObjectAttributes(name: 'α', fillAlpha: 0.3),
  );
  final ocd = LinePointPlane(id: 'socd', line: cd, point: o);
  final across = PerpendicularPlane(id: 'sacross', through: o, line: oa);
  final lid = ParallelPlane(id: 'slid', through: o, reference: base);
  final height = PerpendicularToPlaneLine(id: 'sh', through: o, plane: base);
  final foot = LinePlaneIntersectionPoint(
    id: 'sfoot',
    line: height,
    plane: base,
  );
  final ridge = PlaneIntersectionLine(id: 'sridge', plane1: oab, plane2: ocd);
  return Construction()
    ..add(a)
    ..add(b)
    ..add(c)
    ..add(d)
    ..add(o)
    ..add(oa)
    ..add(cd)
    ..add(base)
    ..add(oab)
    ..add(ocd)
    ..add(across)
    ..add(lid)
    ..add(height)
    ..add(foot)
    ..add(ridge);
}

/// The solids and what they rest on (intent 004, milestone 3): a fourth
/// construction, so that [buildSpaceKinds] keeps the picture its golden
/// was taken of.
///
/// A right prism over a quadrilateral, pulled up from its first corner
/// by a raised point, with the other three corners of its far end as
/// translations and all twelve edges; beside it a pyramid on a triangle
/// with a lifted apex, one face of it as a polygon over points of space,
/// and a point glued to one of its edges; and a point raised over the
/// pyramid's first corner by the length of a base side.
Construction buildSolidKinds() {
  final a = FreePoint(id: 'pa', position: const Vec2(0, 0));
  final b = FreePoint(id: 'pb', position: const Vec2(4, 0));
  final c = FreePoint(id: 'pc', position: const Vec2(5, 3));
  final d = FreePoint(id: 'pd', position: const Vec2(1, 4));
  final base = [a, b, c, d];
  final top = RaisedPoint(id: 'pa1', foot: a, height: 5);
  final tops = <GeoPoint>[
    top,
    for (final (i, corner) in base.indexed.skip(1))
      TranslatedPoint(
        id: 'p${'abcd'[i]}1',
        point: corner,
        vectorFrom: a,
        vectorTo: top,
      ),
  ];
  final prism = Prism(
    id: 'prism',
    base: base,
    top: top,
    attributes: const ObjectAttributes(name: 'p'),
  );

  final e = FreePoint(id: 'te', position: const Vec2(8, 0));
  final f = FreePoint(id: 'tf', position: const Vec2(12, 1));
  final g = FreePoint(id: 'tg', position: const Vec2(9, 4));
  final apex = FreePoint(id: 'to', position: const Vec2(10, 2), height: 6);
  final slant = Segment(id: 'teo', point1: e, point2: apex);
  final pyramid = Pyramid(id: 'pyramid', base: [e, f, g], apex: apex);

  final construction = Construction();
  for (final point in [...base, ...tops]) {
    construction.add(point);
  }
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    construction
      ..add(Segment(id: 'eb$i', point1: base[i], point2: base[j]))
      ..add(Segment(id: 'et$i', point1: tops[i], point2: tops[j]))
      ..add(Segment(id: 'ev$i', point1: base[i], point2: tops[i]));
  }
  construction
    ..add(prism)
    ..add(e)
    ..add(f)
    ..add(g)
    ..add(apex)
    ..add(Segment(id: 'tef', point1: e, point2: f))
    ..add(Segment(id: 'tfg', point1: f, point2: g))
    ..add(Segment(id: 'tge', point1: g, point2: e))
    ..add(slant)
    ..add(Segment(id: 'tfo', point1: f, point2: apex))
    ..add(Segment(id: 'tgo', point1: g, point2: apex))
    ..add(pyramid)
    ..add(
      Polygon(
        id: 'tface',
        vertices: [e, f, apex],
        attributes: const ObjectAttributes(fillAlpha: 0.25),
      ),
    )
    ..add(PointOnObject(id: 'tglue', curve: slant, parameter: 3))
    ..add(
      ProportionalRaisedPoint(id: 'tmast', foot: e, from: e, to: f, factor: 1),
    );
  return construction;
}

/// The measurements of space (intent 004, milestone 4), on the intent's
/// first acceptance figure: the pyramid OABCD on a square base whose
/// lateral faces are equilateral.
///
/// The base is a square by construction (two quarter turns of the free
/// corners A and B) and the apex stands over its centre at 1/√2 of a
/// side, so the figure is that pyramid under every drag of A or B. On
/// it: ∠OAC, the dihedral angles of the base with a face and of two
/// faces, the angle of an edge with the base, and the angle between two
/// skew edges.
Construction buildSpaceMeasures() {
  final a = FreePoint(
    id: 'a',
    position: const Vec2(0, 0),
    attributes: const ObjectAttributes(name: 'A'),
  );
  final b = FreePoint(
    id: 'b',
    position: const Vec2(200, 0),
    attributes: const ObjectAttributes(name: 'B'),
  );
  final c = RotatedPoint(
    id: 'c',
    point: a,
    center: b,
    angle: -math.pi / 2,
    attributes: const ObjectAttributes(name: 'C'),
  );
  final d = RotatedPoint(
    id: 'd',
    point: b,
    center: a,
    angle: math.pi / 2,
    attributes: const ObjectAttributes(name: 'D'),
  );
  final centre = Midpoint(
    id: 'm',
    point1: a,
    point2: c,
    attributes: const ObjectAttributes(visible: false),
  );
  final o = ProportionalRaisedPoint(
    id: 'o',
    foot: centre,
    from: a,
    to: b,
    factor: math.sqrt1_2,
    attributes: const ObjectAttributes(name: 'O'),
  );
  final base = <GeoPoint>[a, b, c, d];
  final pyramid = Pyramid(id: 'pyramid', base: base, apex: o);
  final sides = [
    for (var i = 0; i < 4; i++)
      Segment(
        id: 's${'abcd'[i]}${'abcd'[(i + 1) % 4]}',
        point1: base[i],
        point2: base[(i + 1) % 4],
      ),
  ];
  final slants = [
    for (var i = 0; i < 4; i++)
      Segment(id: 'so${'abcd'[i]}', point1: o, point2: base[i]),
  ];
  final diagonal = Segment(id: 'sac', point1: a, point2: c);
  final floor = FacePlane(id: 'fbase', solid: pyramid, face: 0);
  final oab = FacePlane(id: 'foab', solid: pyramid, face: 1);
  final obc = FacePlane(id: 'fobc', solid: pyramid, face: 2);
  const shown = ObjectAttributes(showValue: true);
  final construction = Construction();
  for (final object in <GeoObject>[
    a,
    b,
    c,
    d,
    centre,
    o,
    ...sides,
    ...slants,
    diagonal,
    pyramid,
    floor,
    oab,
    obc,
    VertexAngle(id: 'oac', arm1: o, vertex: a, arm2: c, attributes: shown),
    DihedralAngle.near(
      id: 'baseFace',
      plane1: floor,
      plane2: oab,
      attributes: shown,
    ),
    DihedralAngle.near(
      id: 'faceFace',
      plane1: oab,
      plane2: obc,
      attributes: shown,
    ),
    LinePlaneAngle(id: 'edgeBase', line: slants[2], plane: floor),
    SpaceLineAngle(id: 'skew', line1: slants[0], line2: sides[2]),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// [buildSpaceMeasures] and, on the same pyramid, the other quantities
/// of space (intent 004, milestone 4): the length of a slant edge, the
/// height as the distance from the apex to the base, the distance from
/// a base corner to the face across from it, and the distance between
/// two skew edges; then its volume, the area of a face and of its base,
/// and the area of the triangle OAC on a diagonal, which is a polygon
/// over points of space. A superset, so that the first builder keeps
/// the picture its golden and its fixture were taken of.
Construction buildSpaceQuantities() {
  final construction = buildSpaceMeasures();
  T get<T extends GeoObject>(String id) => construction.byId(id)! as T;
  const shown = ObjectAttributes(labelDx: 8, labelDy: -8);
  final diagonal = Polygon(
    id: 'oacTriangle',
    vertices: [get<GeoPoint>('o'), get<GeoPoint>('a'), get<GeoPoint>('c')],
    attributes: const ObjectAttributes(fillAlpha: 0.25),
  );
  for (final object in <GeoObject>[
    DistanceMeasurement(
      id: 'slant',
      point1: get<GeoPoint>('o'),
      point2: get<GeoPoint>('b'),
      attributes: shown,
    ),
    PointPlaneDistanceMeasurement(
      id: 'height',
      point: get<GeoPoint>('o'),
      plane: get<GeoPlane>('fbase'),
      attributes: shown,
    ),
    PointPlaneDistanceMeasurement(
      id: 'toFace',
      point: get<GeoPoint>('a'),
      plane: get<GeoPlane>('fobc'),
      attributes: shown,
    ),
    LineDistanceMeasurement(
      id: 'skewGap',
      line1: get<GeoLine>('soa'),
      line2: get<GeoLine>('sbc'),
      attributes: shown,
    ),
    VolumeMeasurement(
      id: 'volume',
      solid: get<GeoSolid>('pyramid'),
      attributes: shown,
    ),
    FaceAreaMeasurement(
      id: 'faceArea',
      solid: get<GeoPolyhedron>('pyramid'),
      face: 3,
      attributes: shown,
    ),
    FaceAreaMeasurement(
      id: 'baseArea',
      solid: get<GeoPolyhedron>('pyramid'),
      face: 0,
      attributes: shown,
    ),
    diagonal,
    AreaMeasurement(id: 'diagonalArea', subject: diagonal, attributes: shown),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// The sphere and what meets it (intent 004, milestone 5).
///
/// A sphere of radius 100 about a point of the base plane, so the base
/// plane cuts it in its equator; a line through it with both of its
/// meets; a plane above the centre, a little off level, with the circle
/// it cuts and a point glued to that circle; and the sphere's volume.
Construction buildSphereKinds() {
  final o = FreePoint(
    id: 'so',
    position: const Vec2(0, 0),
    attributes: const ObjectAttributes(name: 'O'),
  );
  final r = FreePoint(id: 'sr', position: const Vec2(100, 0));
  final sphere = Sphere(
    id: 'sphere',
    centre: o,
    through: r,
    attributes: const ObjectAttributes(name: 's'),
  );
  final a = FreePoint(id: 'sa', position: const Vec2(-160, -40), height: 20);
  final b = FreePoint(id: 'sb', position: const Vec2(160, 60), height: 60);
  final line = LineThroughTwoPoints(id: 'sline', point1: a, point2: b);
  final p1 = FreePoint(id: 'sp1', position: const Vec2(-120, -120), height: 60);
  final p2 = FreePoint(id: 'sp2', position: const Vec2(120, -120), height: 60);
  final p3 = FreePoint(id: 'sp3', position: const Vec2(0, 120), height: 80);
  final plane = ThreePointPlane(
    id: 'splane',
    point1: p1,
    point2: p2,
    point3: p3,
  );
  final cut = SphereSectionCircle(id: 'scut', sphere: sphere, plane: plane);
  final construction = Construction();
  for (final object in <GeoObject>[
    o,
    r,
    sphere,
    SphereSectionCircle(id: 'sequator', sphere: sphere),
    a,
    b,
    line,
    LineSphereIntersectionPoint(
      id: 'smeet0',
      line: line,
      sphere: sphere,
      branch: 0,
    ),
    LineSphereIntersectionPoint(
      id: 'smeet1',
      line: line,
      sphere: sphere,
      branch: 1,
    ),
    p1,
    p2,
    p3,
    plane,
    cut,
    PointOnObject(id: 'sglue', curve: cut, parameter: 0.8),
    VolumeMeasurement(
      id: 'svolume',
      solid: sphere,
      attributes: const ObjectAttributes(labelDy: 6),
    ),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// Intent 019, stage A: the other ways to a sphere, and what they give.
///
/// A sphere through three points of the base plane and one over them,
/// with its centre; the plane that touches it at one of the three; a
/// sphere of radius 60 that meets it, with the circle, its hidden plane
/// and a point glued to it; and a sphere on a diameter, clear of both.
Construction buildMoreSpheres() {
  FreePoint point(String id, double x, double y, [double height = 0]) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        height: height,
        attributes: ObjectAttributes(name: id.toUpperCase()),
      );
  final a = point('a', -70, -40);
  final b = point('b', 60, -50);
  final c = point('c', 0, 75);
  final d = point('d', 10, 5, 110);
  final around = FourPointSphere(
    id: 'around',
    point1: a,
    point2: b,
    point3: c,
    point4: d,
    attributes: const ObjectAttributes(name: 's'),
  );
  final m = point('m', 95, 10, 60);
  final stated = FixedRadiusSphere(
    id: 'stated',
    centre: m,
    radius: 60,
    attributes: const ObjectAttributes(name: 't'),
  );
  final shared = SphereMeetPlane(
    id: 'shared',
    sphere1: around,
    sphere2: stated,
    attributes: const ObjectAttributes(visible: false),
  );
  final circle = SphereMeetCircle(id: 'circle', plane: shared);
  final p = point('p', -190, 40, 20);
  final q = point('q', -130, 80, 60);
  final construction = Construction();
  for (final object in <GeoObject>[
    a,
    b,
    c,
    d,
    around,
    SphereCenter(
      id: 'o',
      sphere: around,
      attributes: const ObjectAttributes(name: 'O'),
    ),
    SphereTangentPlane(id: 'touching', sphere: around, point: a),
    m,
    stated,
    shared,
    circle,
    PointOnObject(
      id: 'g',
      curve: circle,
      parameter: 1.1,
      attributes: const ObjectAttributes(name: 'G'),
    ),
    p,
    q,
    DiameterSphere(id: 'across', point1: p, point2: q),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// Intent 022: a sphere of radius 100 about (0, 0, 90) with two points
/// glued to it, one on its upper half and one on its lower; the plane
/// that touches it at the first; the plane through the centre and both,
/// with the great circle it cuts; and a point at the top of a sphere of
/// radius 40 beside it, stored outside the unit disc as a file may.
Construction buildPointOnSphere() {
  FreePoint point(String id, double x, double y, [double height = 0]) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        height: height,
        attributes: ObjectAttributes(name: id.toUpperCase()),
      );
  final o = point('o', 0, 0, 90);
  final r = point('r', 60, 80, 90);
  final ball = Sphere(
    id: 'ball',
    centre: o,
    through: r,
    attributes: const ObjectAttributes(name: 's'),
  );
  final p = PointOnSphere(
    id: 'p',
    sphere: ball,
    parameter: SphereParameter(const Complex(-0.25, 0.25), 1),
    attributes: const ObjectAttributes(name: 'P'),
  );
  final q = PointOnSphere(
    id: 'q',
    sphere: ball,
    parameter: SphereParameter(const Complex(-0.25, -0.125), 0),
    attributes: const ObjectAttributes(name: 'Q'),
  );
  final great = ThreePointPlane(
    id: 'great',
    point1: o,
    point2: p,
    point3: q,
    attributes: const ObjectAttributes(visible: false),
  );
  final m = point('m', 190, -40, 40);
  final small = FixedRadiusSphere(
    id: 'small',
    centre: m,
    radius: 40,
    attributes: const ObjectAttributes(name: 't'),
  );
  final construction = Construction();
  for (final object in <GeoObject>[
    o,
    r,
    ball,
    p,
    q,
    SphereTangentPlane(id: 'touching', sphere: ball, point: p),
    great,
    SphereSectionCircle(id: 'circle', sphere: ball, plane: great),
    Segment(id: 'chord', point1: p, point2: q),
    m,
    small,
    PointOnSphere(
      id: 'top',
      sphere: small,
      parameter: SphereParameter(const Complex(0, 1e200), 0),
      attributes: const ObjectAttributes(name: 'T'),
    ),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// Intent 031: a sphere of radius 100 about (0, 0, 90) with three points
/// glued to it, `a` and `b` on the part that faces the goldens' oblique
/// camera and `c` low on its far side. The arc from `a` to `b`, the shorter one; the arc from `b`
/// to `c`, asked the longer way; a point `g` glued to the first arc, and
/// the first arc's length.
Construction buildGreatCircleArc() {
  FreePoint point(String id, double x, double y, [double height = 0]) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        height: height,
        attributes: ObjectAttributes(name: id.toUpperCase()),
      );
  final o = point('o', 0, 0, 90);
  final r = point('r', 60, 80, 90);
  final ball = Sphere(
    id: 'ball',
    centre: o,
    through: r,
    attributes: const ObjectAttributes(name: 's'),
  );
  PointOnSphere on(String id, Vec3 towards) => PointOnSphere.near(
    id: id,
    sphere: ball,
    position: const Vec3(0, 0, 90) + towards,
  )..attributes = ObjectAttributes(name: id.toUpperCase());
  final a = on('a', const Vec3(-0.14, -0.96, 0.67));
  final b = on('b', const Vec3(0.74, -0.28, 0.93));
  final c = on('c', const Vec3(0, 0.6, -1.1));
  final abPlane = GreatCirclePlane(id: 'abp', sphere: ball, start: a, end: b);
  final ab = GreatCircleArc(id: 'ab', plane: abPlane);
  final bcPlane = GreatCirclePlane(
    id: 'bcp',
    sphere: ball,
    start: b,
    end: c,
    long: true,
  );
  final construction = Construction();
  for (final object in <GeoObject>[
    o,
    r,
    ball,
    a,
    b,
    c,
    abPlane,
    ab,
    bcPlane,
    GreatCircleArc(id: 'bc', plane: bcPlane),
    PointOnObject(
      id: 'g',
      curve: ab,
      parameter: 0.4,
      attributes: const ObjectAttributes(name: 'G'),
    ),
    LengthMeasurement(id: 'len', subject: ab),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// Intent 031, stage B: a triangle on the sphere of [buildGreatCircleArc],
/// with `a` and `b` facing the goldens' camera and `c` round the back, so
/// the region reaches round the outline. Its three arcs `ab`, `bc`, `ca`;
/// the triangle `t`; the angle `ang` at `a`; its area `ar`; and a text
/// `tx` with its area and its excess.
Construction buildSphericalTriangle() {
  FreePoint point(String id, double x, double y, [double height = 0]) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        height: height,
        attributes: ObjectAttributes(name: id.toUpperCase()),
      );
  final o = point('o', 0, 0, 90);
  final r = point('r', 60, 80, 90);
  final ball = Sphere(
    id: 'ball',
    centre: o,
    through: r,
    attributes: const ObjectAttributes(name: 's'),
  );
  PointOnSphere on(String id, Vec3 towards) => PointOnSphere.near(
    id: id,
    sphere: ball,
    position: const Vec3(0, 0, 90) + towards,
  )..attributes = ObjectAttributes(name: id.toUpperCase());
  final a = on('a', const Vec3(-0.14, -0.96, 0.67));
  final b = on('b', const Vec3(0.74, -0.28, 0.93));
  final c = on('c', const Vec3(-0.9, 0.5, 0.6));
  final construction = Construction();
  for (final object in <GeoObject>[o, r, ball, a, b, c]) {
    construction.add(object);
  }
  GreatCircleArc arc(String id, GeoPoint from, GeoPoint to) {
    final plane = GreatCirclePlane(
      id: '${id}p',
      sphere: ball,
      start: from,
      end: to,
    );
    final arc = GreatCircleArc(id: id, plane: plane);
    construction
      ..add(plane)
      ..add(arc);
    return arc;
  }

  final ab = arc('ab', a, b);
  final bc = arc('bc', b, c);
  final ca = arc('ca', c, a);
  final t = SphericalTriangle(
    id: 't',
    sides: [ab, bc, ca],
    // Named for the text, and the name not shown: it would be written
    // where the area is.
    attributes: const ObjectAttributes(
      name: 'T',
      fillAlpha: 0.25,
      labelVisible: false,
    ),
  );
  construction
    ..add(t)
    ..add(ArcAngle.at(id: 'ang', arc1: ca, arc2: ab, vertex: a)!)
    ..add(AreaMeasurement(id: 'ar', subject: t))
    ..add(
      ExpressionText(
        id: 'tx',
        content: 'area {area(T)}, excess {excess(T)}',
        anchor: const Vec2(-110, 30),
        references: [t],
      ),
    );
  return construction;
}

/// Intent 030: a right cone of radius 60 and height 150 and an oblique
/// cylinder of radius 60, each with points glued to its side. On the
/// cone: `p` a quarter of the way up, `apex` at the apex with an angle
/// of its own, and `foot` on the base circle at `p`'s angle. On the
/// cylinder: `q` three quarters of the way up, and `w`, stored past the
/// far rim and more than a turn round, as a file may. The segment from
/// `p` to `q`. And the lines of the sides through `p` and through `q`
/// (stage B): `pg` from `pf` on the base rim to the apex, `qg` from `qf`
/// to `qt` on the far rim.
Construction buildPointOnSide() {
  final ko = FreePoint(
    id: 'ko',
    position: const Vec2(-160, 0),
    attributes: const ObjectAttributes(name: 'O'),
  );
  final kr = FreePoint(id: 'kr', position: const Vec2(-100, 0));
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = RaisedPoint(
    id: 'ka',
    foot: ko,
    height: 150,
    attributes: const ObjectAttributes(name: 'A'),
  );
  final cone = Cone(
    id: 'cone',
    base: kc,
    apex: ka,
    attributes: const ObjectAttributes(name: 'k'),
  );
  final yo = FreePoint(id: 'yo', position: const Vec2(80, 0));
  final yr = FreePoint(id: 'yr', position: const Vec2(140, 0));
  final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
  final yt = FreePoint(
    id: 'yt',
    position: const Vec2(120, 40),
    height: 140,
    attributes: const ObjectAttributes(name: 'T'),
  );
  final cylinder = Cylinder(
    id: 'cyl',
    base: yc,
    top: yt,
    attributes: const ObjectAttributes(name: 'y'),
  );
  final yend = FacePlane(id: 'yend', solid: cylinder, face: Cylinder.farEnd);
  final p = PointOnSide(
    id: 'p',
    solid: cone,
    parameter: SideParameter(-0.5, 0.25),
    attributes: const ObjectAttributes(name: 'P'),
  );
  final q = PointOnSide(
    id: 'q',
    solid: cylinder,
    parameter: SideParameter(2.5, 0.75),
    attributes: const ObjectAttributes(name: 'Q'),
  );
  final pf = SideLineEnd(id: 'pf', point: p, far: false);
  final qf = SideLineEnd(id: 'qf', point: q, far: false);
  final qt = SideLineEnd(id: 'qt', point: q, far: true);
  final construction = Construction();
  for (final object in <GeoObject>[
    ko,
    kr,
    kc,
    ka,
    cone,
    yo,
    yr,
    yc,
    yt,
    cylinder,
    yend,
    SolidEndCircle(id: 'yfar', plane: yend),
    p,
    PointOnSide(
      id: 'apex',
      solid: cone,
      parameter: SideParameter(2, 1),
      attributes: const ObjectAttributes(name: 'B'),
    ),
    PointOnObject(
      id: 'foot',
      curve: kc,
      parameter: -0.5,
      attributes: const ObjectAttributes(name: 'F'),
    ),
    q,
    PointOnSide(
      id: 'w',
      solid: cylinder,
      parameter: SideParameter(7, 1.5),
      attributes: const ObjectAttributes(name: 'W'),
    ),
    Segment(id: 'pq', point1: p, point2: q),
    pf,
    Segment(id: 'pg', point1: pf, point2: ka),
    qf,
    qt,
    Segment(id: 'qg', point1: qf, point2: qt),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// Intent 019, stage C: a cube of side 120 with the sphere around it and
/// the sphere inside it.
///
/// Ids: the cube tool's own, `c0` on; `around` and `inside`.
Construction buildCubeSpheres() {
  final c = Construction();
  var ids = 0;
  final tool = CubeTool(newId: () => 'c${ids++}');
  tool.onInput(ToolInput(const Vec2(-60, -60), objects: c.objects));
  (tool.onInput(
    ToolInput(const Vec2(60, -60), objects: c.objects),
  ) as ToolCommitted).command.apply(c);
  final cube = c.objects.whereType<Prism>().single;
  return c
    ..add(
      CircumscribedSphere(
        id: 'around',
        solid: cube,
        attributes: const ObjectAttributes(name: 's'),
      ),
    )
    ..add(
      InscribedSphere(
        id: 'inside',
        solid: cube,
        attributes: const ObjectAttributes(name: 't', colorArgb: 0xFFC0392B),
      ),
    );
}

/// Intent 019, stage C: a regular tetrahedron of edge 120 on free points,
/// with both its spheres and the centre of each.
///
/// Ids: `a`, `b`, `c` the base and `d` the apex, `solid`, `e0` on its
/// edges; `around` and `inside`, `o` and `i` their centres.
Construction buildTetrahedronSpheres() {
  FreePoint point(String id, double x, double y, [double height = 0]) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        height: height,
        attributes: ObjectAttributes(name: id.toUpperCase()),
      );
  final base = [
    point('a', -60, -20 * math.sqrt(3)),
    point('b', 60, -20 * math.sqrt(3)),
    point('c', 0, 40 * math.sqrt(3)),
  ];
  final apex = point('d', 0, 0, 40 * math.sqrt(6));
  final built = PyramidTool(newId: () => 'solid').build(base, apex, null);
  final solid = built.solid;
  final around = CircumscribedSphere(id: 'around', solid: solid);
  final inside = InscribedSphere(
    id: 'inside',
    solid: solid,
    attributes: const ObjectAttributes(colorArgb: 0xFFC0392B),
  );
  final c = Construction();
  for (final object in <GeoObject>[
    ...base,
    apex,
    ...built.created,
    for (final (k, (i, j)) in solid.edges.indexed)
      Segment(id: 'e$k', point1: built.corners[i], point2: built.corners[j]),
    around,
    inside,
    SphereCenter(id: 'o', sphere: around),
    SphereCenter(id: 'i', sphere: inside),
  ]) {
    c.add(object);
  }
  return c;
}

/// Intent 019, stage B: what a circle meets.
///
/// A circle of the base plane, a sphere standing over its rim and a
/// steep plane across it: the circle's two meets with each, found in its
/// own plane on the sphere's hidden cut and on the plane's trace. A
/// circle of the steep plane meets the sphere too.
Construction buildCircleMeets() {
  const hidden = ObjectAttributes(visible: false);
  FreePoint point(String id, double x, double y, [double height = 0]) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        height: height,
        attributes: ObjectAttributes(name: id.toUpperCase()),
      );
  final o = point('o', 0, 0);
  final a = point('a', 100, 0);
  final ring = CircleCenterPoint(id: 'ring', center: o, onCircle: a);
  final m = point('m', 50, 55, 30);
  final ball = FixedRadiusSphere(
    id: 'ball',
    centre: m,
    radius: 60,
    attributes: const ObjectAttributes(name: 's'),
  );
  final p = point('p', -20, -140);
  final q = point('q', 20, 140);
  final r = point('r', -10, 0, 120);
  final wall = ThreePointPlane(id: 'wall', point1: p, point2: q, point3: r);
  final cut = SphereSectionCircle(id: 'cut', sphere: ball, attributes: hidden);
  final trace = PlaneTraceLine(id: 'trace', plane: wall);
  final h = FreePoint(
    id: 'h',
    position: const Vec2(150, -20),
    plane: wall,
    attributes: const ObjectAttributes(name: 'H'),
  );
  final hoop = FixedRadiusCircle(id: 'hoop', center: h, radius: 60);
  final hoopCut = SphereSectionCircle(
    id: 'hoopcut',
    sphere: ball,
    plane: wall,
    attributes: hidden,
  );
  IntersectionPoint meet(
    String id,
    GeoObject curve1,
    GeoObject curve2,
    int branch,
  ) => IntersectionPoint(
    id: id,
    curve1: curve1,
    curve2: curve2,
    branchIndex: branch,
    attributes: ObjectAttributes(name: id.toUpperCase()),
  );
  final construction = Construction();
  for (final object in <GeoObject>[
    o, a, ring, m, ball, p, q, r, wall, cut, //
    meet('s1', ring, cut, 0),
    meet('s2', ring, cut, 1),
    trace,
    meet('w1', ring, trace, 0),
    meet('w2', ring, trace, 1),
    h, hoop, hoopCut, //
    meet('h1', hoop, hoopCut, 0),
    meet('h2', hoop, hoopCut, 1),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// Intent 004, milestone 5, stage C: the cones and the cylinder.
///
/// A right cone on a base-plane circle, its apex raised over the
/// centre; a cylinder leaning to a free point, with its far end as a
/// plane, the circle there and a point glued to it; a cone on a circle
/// drawn in a tilted plane; a segment through the cylinder; and the
/// volumes of the first two.
Construction buildRoundSolids() {
  final ko = FreePoint(
    id: 'ko',
    position: const Vec2(-160, 0),
    attributes: const ObjectAttributes(name: 'O'),
  );
  final kr = FreePoint(id: 'kr', position: const Vec2(-100, 0));
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = RaisedPoint(
    id: 'ka',
    foot: ko,
    height: 150,
    attributes: const ObjectAttributes(name: 'A'),
  );
  final cone = Cone(
    id: 'cone',
    base: kc,
    apex: ka,
    attributes: const ObjectAttributes(name: 'k'),
  );
  final yo = FreePoint(id: 'yo', position: const Vec2(80, 0));
  final yr = FreePoint(id: 'yr', position: const Vec2(140, 0));
  final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
  final yt = FreePoint(
    id: 'yt',
    position: const Vec2(120, 40),
    height: 140,
    attributes: const ObjectAttributes(name: 'T'),
  );
  final cylinder = Cylinder(
    id: 'cyl',
    base: yc,
    top: yt,
    attributes: const ObjectAttributes(name: 'y'),
  );
  final yend = FacePlane(id: 'yend', solid: cylinder, face: Cylinder.farEnd);
  final yfar = SolidEndCircle(id: 'yfar', plane: yend);
  final s1 = FreePoint(id: 'ys1', position: const Vec2(-20, -60), height: 40);
  final s2 = FreePoint(id: 'ys2', position: const Vec2(230, 70), height: 90);
  final p1 = FreePoint(id: 'tp1', position: const Vec2(-140, 180), height: 20);
  final p2 = FreePoint(id: 'tp2', position: const Vec2(140, 180), height: 20);
  final p3 = FreePoint(id: 'tp3', position: const Vec2(0, 360), height: 110);
  final plane = ThreePointPlane(
    id: 'tplane',
    point1: p1,
    point2: p2,
    point3: p3,
  );
  final to = FreePoint(id: 'to', position: const Vec2(140, 80), plane: plane);
  final tr = FreePoint(id: 'tr', position: const Vec2(185, 80), plane: plane);
  final tc = CircleCenterPoint(id: 'tc', center: to, onCircle: tr);
  final ta = RaisedPoint(id: 'ta', foot: to, height: 90, plane: plane);
  final construction = Construction();
  for (final object in <GeoObject>[
    ko,
    kr,
    kc,
    ka,
    cone,
    yo,
    yr,
    yc,
    yt,
    cylinder,
    yend,
    yfar,
    PointOnObject(id: 'yglue', curve: yfar, parameter: 0.8),
    s1,
    s2,
    Segment(id: 'yseg', point1: s1, point2: s2),
    p1,
    p2,
    p3,
    plane,
    to,
    tr,
    tc,
    ta,
    Cone(id: 'tcone', base: tc, apex: ta),
    VolumeMeasurement(
      id: 'kvolume',
      solid: cone,
      attributes: const ObjectAttributes(labelDy: 6),
    ),
    VolumeMeasurement(
      id: 'yvolume',
      solid: cylinder,
      attributes: const ObjectAttributes(labelDy: 6),
    ),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// A line's meets with a cone and a cylinder (intent 015): a slanting
/// line through both solids, and the line from the cone's apex to its
/// rim, which is in the side.
Construction buildSolidMeets() {
  final c = Construction();
  FreePoint at(String id, double x, double y, [double h = 0]) =>
      FreePoint(id: id, position: Vec2(x, y), height: h);
  final ko = at('ko', -110, 0);
  final kr = at('kr', -40, 0);
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = at('ka', -110, 0, 140);
  final cone = Cone(id: 'cone', base: kc, apex: ka);
  final yo = at('yo', 100, 0);
  final yr = at('yr', 160, 0);
  final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
  final yt = at('yt', 100, 0, 120);
  final cylinder = Cylinder(id: 'cyl', base: yc, top: yt);
  final a = at('a', -220, 0, 30);
  final b = at('b', 220, 0, 85);
  final line = LineThroughTwoPoints(id: 'line', point1: a, point2: b);
  final side = LineThroughTwoPoints(id: 'side', point1: ka, point2: kr);
  for (final object in <GeoObject>[
    ko,
    kr,
    kc,
    ka,
    cone,
    yo,
    yr,
    yc,
    yt,
    cylinder,
    a,
    b,
    line,
    side,
    for (final branch in [0, 1]) ...[
      LineSolidIntersectionPoint(
        id: 'kmeet$branch',
        line: line,
        solid: cone,
        branch: branch,
      ),
      LineSolidIntersectionPoint(
        id: 'ymeet$branch',
        line: line,
        solid: cylinder,
        branch: branch,
      ),
      LineSolidIntersectionPoint(
        id: 'smeet$branch',
        line: side,
        solid: cone,
        branch: branch,
      ),
    ],
  ]) {
    c.add(object);
  }
  return c;
}

/// Intent 015: sections of cones and cylinders.
///
/// A cone cut parallel to a line of its side, through a diameter of its
/// base and the middle of the opposite line: a parabola, exactly, from
/// points anyone can tap. The same cone through its apex and two points
/// of its rim: a triangle. A leaning cylinder cut aslant through its far
/// end. And the three areas.
Construction buildRoundSections() {
  final ko = FreePoint(id: 'ko', position: const Vec2(-120, 0));
  final kr = FreePoint(id: 'kr', position: const Vec2(-40, 0));
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = RaisedPoint(
    id: 'ka',
    foot: ko,
    height: 160,
    attributes: const ObjectAttributes(name: 'A'),
  );
  final cone = Cone(id: 'cone', base: kc, apex: ka);
  final north = PointOnObject(id: 'north', curve: kc, parameter: math.pi / 2);
  final south = PointOnObject(id: 'south', curve: kc, parameter: -math.pi / 2);
  final half = Midpoint(id: 'half', point1: ka, point2: kr);
  final along = ThreePointPlane(
    id: 'along',
    point1: north,
    point2: south,
    point3: half,
  );
  final parabola = RoundSection(
    id: 'parabola',
    plane: along,
    solid: cone,
    attributes: const ObjectAttributes(name: 'p', fillAlpha: 0.35),
  );
  final west = PointOnObject(id: 'west', curve: kc, parameter: 2.6);
  final upright = ThreePointPlane(
    id: 'upright',
    point1: ka,
    point2: west,
    point3: south,
  );
  final triangle = RoundSection(
    id: 'triangle',
    plane: upright,
    solid: cone,
    attributes: const ObjectAttributes(name: 't', fillAlpha: 0.35),
  );
  final yo = FreePoint(id: 'yo', position: const Vec2(110, 0));
  final yr = FreePoint(id: 'yr', position: const Vec2(170, 0));
  final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
  final yt = FreePoint(id: 'yt', position: const Vec2(130, 20), height: 150);
  final cylinder = Cylinder(id: 'cyl', base: yc, top: yt);
  final s1 = FreePoint(id: 's1', position: const Vec2(60, -60), height: 90);
  final s2 = FreePoint(id: 's2', position: const Vec2(60, 60), height: 80);
  final s3 = FreePoint(id: 's3', position: const Vec2(200, 0), height: 170);
  final slant = ThreePointPlane(
    id: 'slant',
    point1: s1,
    point2: s2,
    point3: s3,
  );
  final ellipse = RoundSection(
    id: 'ellipse',
    plane: slant,
    solid: cylinder,
    attributes: const ObjectAttributes(name: 'e', fillAlpha: 0.35),
  );
  final construction = Construction();
  for (final object in <GeoObject>[
    ko,
    kr,
    kc,
    ka,
    cone,
    north,
    south,
    half,
    along,
    parabola,
    west,
    upright,
    triangle,
    yo,
    yr,
    yc,
    yt,
    cylinder,
    s1,
    s2,
    s3,
    slant,
    ellipse,
    PointOnObject(id: 'pglue', curve: parabola, parameter: 1.2),
    PointOnObject(id: 'eglue', curve: ellipse, parameter: 2.0),
    AreaMeasurement(id: 'parea', subject: parabola),
    AreaMeasurement(id: 'tarea', subject: triangle),
    AreaMeasurement(id: 'earea', subject: ellipse),
  ]) {
    construction.add(object);
  }
  return construction;
}

/// The current geometry of [object], by kind — what a round-trip must
/// reproduce exactly (same parent doubles → same recompute output).
Object? geometryOf(GeoObject object) => switch (object) {
  // A point or line with no value in its sheet is its space value.
  GeoPoint(:final position) => position ?? object.spacePosition,
  GeoLine(:final line) => line ?? object.spaceLine,
  GeoPlane(:final frame) => frame,
  GeoPolyhedron(:final spaceVertices) => spaceVertices,
  GeoRoundSolid(:final shape) => shape,
  GeoSolid(:final spaceCentre) => spaceCentre,
  // A conic-valued kind has no circle projection; its value is the matrix,
  // so that is what a round-trip must reproduce.
  // A section of a cone or a cylinder is its cut, which its conic does
  // not say.
  RoundSection(:final conic, :final cut) => (
    conic,
    cut?.kind,
    cut?.area,
    cut?.centre,
  ),
  GeoCircle(:final circle) => circle ?? object.conic,
  // An angle of space has no chart marker; its value is its arms.
  GeoAngle(:final angle) => angle ?? object.spaceAngle,
  GeoPolygon(:final polygonVertices) => polygonVertices,
  // A measurement of space hangs from a point of space.
  GeoMeasurement(:final value, :final anchor) => (
    value,
    anchor ?? object.spaceAnchor,
    object.witness,
  ),
  GeoLocus(:final samples) => samples,
  GeoText(:final renderedText, :final anchor) => (renderedText, anchor),
};

/// Intent 017: a cube from the Cube tool, on corners whose rotations
/// and translations do not round to parallel, with the distances the
/// intent's fixture asks for: between each pair of opposite faces, from
/// an edge to the face opposite, between parallel edges, and from a
/// corner to a space diagonal not through it. Every one is the side,
/// but for the last, which is the side times √6⁄3, and the edges across
/// a face, at the side times √2.
///
/// Ids: the tool's own, `q0` on; the face planes `f0` to `f5`; the
/// measurements as named here.
Construction buildCubeDistances() {
  final c = Construction();
  var ids = 0;
  final tool = CubeTool(newId: () => 'q${ids++}');
  tool.onInput(ToolInput(const Vec2(-60.1, -40.2), objects: c.objects));
  (tool.onInput(
    ToolInput(const Vec2(67.37, 10.91), objects: c.objects),
  ) as ToolCommitted).command.apply(c);
  final cube = c.objects.whereType<Prism>().single;
  final base = cube.base;
  final far = [cube.top, ...c.objects.whereType<TranslatedPoint>()];
  Segment edge(GeoPoint p, GeoPoint q) =>
      c.objects.whereType<Segment>().firstWhere(
        (s) =>
            (identical(s.point1, p) && identical(s.point2, q)) ||
            (identical(s.point1, q) && identical(s.point2, p)),
      );
  final faces = [
    for (var f = 0; f < 6; f++) FacePlane(id: 'f$f', solid: cube, face: f),
  ];
  final diagonal = Segment(id: 'diag', point1: base[0], point2: far[2]);
  for (final object in <GeoObject>[
    ...faces,
    diagonal,
    PlaneDistanceMeasurement(id: 'ends', plane1: faces[0], plane2: faces[1]),
    PlaneDistanceMeasurement(id: 'sides02', plane1: faces[2], plane2: faces[4]),
    PlaneDistanceMeasurement(id: 'sides13', plane1: faces[3], plane2: faces[5]),
    LinePlaneDistanceMeasurement(
      id: 'topEdge',
      line: edge(far[0], far[1]),
      plane: faces[0],
    ),
    LinePlaneDistanceMeasurement(
      id: 'baseEdge',
      line: edge(base[0], base[1]),
      plane: faces[4],
    ),
    LineDistanceMeasurement(
      id: 'baseEdges',
      line1: edge(base[0], base[1]),
      line2: edge(base[2], base[3]),
    ),
    LineDistanceMeasurement(
      id: 'uprights',
      line1: edge(base[0], far[0]),
      line2: edge(base[2], far[2]),
    ),
    LineDistanceMeasurement(
      id: 'across',
      line1: edge(base[1], base[2]),
      line2: edge(far[3], far[0]),
    ),
    PointLineDistanceMeasurement(id: 'corner', point: base[1], line: diagonal),
  ]) {
    c.add(object);
  }
  return c;
}

/// Intent 020: a cube of side 120 cut through the midpoints of six of
/// its edges, the plane on the midpoints of three of them. The section
/// is a regular hexagon of side 60√2. Each corner is a point named for
/// the cube's edge it is on, and each side a segment named for its
/// face, over its two hidden ends.
///
/// Ids: the tool's own, `h0` on; `m0` to `m2` the midpoints, `cut` the
/// plane, `hex` the section, `k0` to `k5` the corners in the section's
/// order, `side0` on the sides with ends `side0a` and `side0b`; `len`
/// one side's length and `around` the perimeter, 360√2.
Construction buildCubeHexagon() {
  final c = Construction();
  var ids = 0;
  final tool = CubeTool(newId: () => 'h${ids++}');
  tool.onInput(ToolInput(const Vec2(-60, -60), objects: c.objects));
  (tool.onInput(
    ToolInput(const Vec2(60, -60), objects: c.objects),
  ) as ToolCommitted).command.apply(c);
  final cube = c.objects.whereType<Prism>().single;
  final base = cube.base;
  final far = [cube.top, ...c.objects.whereType<TranslatedPoint>()];
  final middles = [
    Midpoint(id: 'm0', point1: base[1], point2: base[2]),
    Midpoint(id: 'm1', point1: base[3], point2: far[3]),
    Midpoint(id: 'm2', point1: far[0], point2: far[1]),
  ];
  final plane = ThreePointPlane(
    id: 'cut',
    point1: middles[0],
    point2: middles[1],
    point3: middles[2],
  );
  final section = SectionPolygon(
    id: 'hex',
    plane: plane,
    solid: cube,
    attributes: const ObjectAttributes(name: 's', fillAlpha: 0.35),
  );
  middles.forEach(c.add);
  c
    ..add(plane)
    ..add(section);
  final corners = section.corners;
  for (var k = 0; k < corners.length; k++) {
    c.add(
      SectionCorner(
        id: 'k$k',
        section: section,
        name: corners[k].$1,
        attributes: ObjectAttributes(name: 'K${k + 1}'),
      ),
    );
  }
  final sides = section.straightSides;
  for (var k = 0; k < sides.length; k++) {
    // The segment's id is asked for first, then its two ends'.
    final ends = ['side$k', 'side${k}a', 'side${k}b'].iterator;
    final side = newSectionSide(section, sides[k].$1, () {
      ends.moveNext();
      return ends.current;
    });
    c
      ..add(side.point1)
      ..add(side.point2)
      ..add(side);
  }
  final first = c.byId('side0')! as Segment;
  c
    ..add(
      DistanceMeasurement(
        id: 'len',
        point1: first.point1,
        point2: first.point2,
      ),
    )
    ..add(LengthMeasurement(id: 'around', subject: section));
  return c;
}

/// Intent 020: a right cone of radius 80 and height 160, cut through
/// its axis: a triangle whose three sides are segments, the two lines
/// of the side each the slant height 80√5, and its two corners on the
/// rim as points.
///
/// Ids: `ko`, `kr`, `kc` the base, `ka` the apex, `cone`; `east` and
/// `west` on the rim, `axial` the plane, `tri` the section; `r0`, `r1`
/// the rim corners; `chord`, `line0`, `line1` the sides, each with ends
/// `…a` and `…b`; `slant0`, `slant1`, `across` their lengths and
/// `around` the perimeter.
Construction buildConeAxialSection() {
  final ko = FreePoint(id: 'ko', position: const Vec2(20, -10));
  final kr = FreePoint(id: 'kr', position: const Vec2(100, -10));
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = RaisedPoint(
    id: 'ka',
    foot: ko,
    height: 160,
    attributes: const ObjectAttributes(name: 'A'),
  );
  final cone = Cone(id: 'cone', base: kc, apex: ka);
  final east = PointOnObject(id: 'east', curve: kc, parameter: 0.4);
  final west = PointOnObject(id: 'west', curve: kc, parameter: 0.4 + math.pi);
  final plane = ThreePointPlane(
    id: 'axial',
    point1: ka,
    point2: east,
    point3: west,
  );
  final section = RoundSection(
    id: 'tri',
    plane: plane,
    solid: cone,
    attributes: const ObjectAttributes(name: 't', fillAlpha: 0.35),
  );
  final c = Construction();
  for (final object in <GeoObject>[
    ko,
    kr,
    kc,
    ka,
    cone,
    east,
    west,
    plane,
    section,
    for (var k = 0; k < 2; k++)
      SectionCorner(
        id: 'r$k',
        section: section,
        name: SectionCornerName.rim(0, k),
      ),
  ]) {
    c.add(object);
  }
  for (final (id, number, measure) in const [
    ('chord', CutChord.baseChord, 'across'),
    ('line0', CutChord.sideLine0, 'slant0'),
    ('line1', CutChord.sideLine1, 'slant1'),
  ]) {
    final ids = [id, '${id}a', '${id}b'].iterator;
    final side = newSectionSide(section, number, () {
      ids.moveNext();
      return ids.current;
    });
    c
      ..add(side.point1)
      ..add(side.point2)
      ..add(side)
      ..add(
        DistanceMeasurement(
          id: measure,
          point1: side.point1,
          point2: side.point2,
        ),
      );
  }
  c.add(LengthMeasurement(id: 'around', subject: section));
  return c;
}

/// Intent 020, stage C: a prism over a U, cut aslant across both arms.
/// The section is in two pieces, each a rectangle 60 by 90·√1.25, and
/// it is one object: one area and one perimeter, the sums.
///
/// The U is 180 wide and 150 deep with a notch 60 wide from y = 60 up,
/// and the prism is 90 high. The plane is y + z⁄2 = 135: across the
/// arms from y = 135 at the bottom to y = 90 at the top. Lowered until
/// its top edge passes y = 60 (the notch's floor), the two pieces join
/// into one.
///
/// Ids: `u0` to `u7` the base, `ut` over `u0` and `f1` to `f7` over the
/// others, `u` the prism, `e0` on its edges; `w0` to `w2` on the plane
/// `cut`; `pieces` the section; `area` and `around`.
Construction buildUPrismSection() {
  const outline = [
    (0.0, 0.0),
    (180.0, 0.0),
    (180.0, 150.0),
    (120.0, 150.0),
    (120.0, 60.0),
    (60.0, 60.0),
    (60.0, 150.0),
    (0.0, 150.0),
  ];
  final base = [
    for (var i = 0; i < outline.length; i++)
      FreePoint(id: 'u$i', position: Vec2(outline[i].$1, outline[i].$2)),
  ];
  final top = RaisedPoint(id: 'ut', foot: base[0], height: 90);
  // As the Prism tool builds it: the far corners, the solid, and every
  // edge a segment.
  final names = [for (var i = 1; i < outline.length; i++) 'f$i', 'u'].iterator;
  final built = PrismTool(
    newId: () {
      names.moveNext();
      return names.current;
    },
  ).build(base, top, null);
  final prism = built.solid;
  final edges = [
    for (final (k, (i, j)) in prism.edges.indexed)
      Segment(id: 'e$k', point1: built.corners[i], point2: built.corners[j]),
  ];
  final on = [
    FreePoint(id: 'w0', position: const Vec2(-30, 135)),
    FreePoint(id: 'w1', position: const Vec2(210, 135)),
    FreePoint(id: 'w2', position: const Vec2(-30, 90), height: 90),
  ];
  final plane = ThreePointPlane(
    id: 'cut',
    point1: on[0],
    point2: on[1],
    point3: on[2],
  );
  final section = SectionPolygon(
    id: 'pieces',
    plane: plane,
    solid: prism,
    attributes: const ObjectAttributes(name: 's', fillAlpha: 0.35),
  );
  final c = Construction();
  for (final object in <GeoObject>[
    ...base,
    top,
    ...built.created,
    ...edges,
    ...on,
    plane,
    section,
    AreaMeasurement(id: 'area', subject: section),
    LengthMeasurement(id: 'around', subject: section),
  ]) {
    c.add(object);
  }
  return c;
}

/// The Cut tool on [solid] and [plane], the solid tapped at [at]: the
/// section, the part on that side and then the other, under [ids] in
/// that order.
void _cutBothWays(
  Construction c,
  GeoSolid solid,
  GeoPlane plane,
  Vec3 at,
  List<String> ids,
) {
  final names = ids.iterator;
  final tool = CutTool(
    newId: () {
      names.moveNext();
      return names.current;
    },
  );
  tool.onInput(ToolInput(Vec2.zero, hit: plane, objects: c.objects));
  (tool.onInput(
    ToolInput(
      Vec2.zero,
      hit: solid,
      objects: c.objects,
      surfacePointOn: (_) => at,
    ),
  ) as ToolCommitted).command.apply(c);
  (tool.onInput(
    ToolInput(Vec2.zero, hit: c.byId(ids[1]), objects: c.objects),
  ) as ToolCommitted).command.apply(c);
}

/// Intent 021: a cube of side 120 cut through the three corners next to
/// one corner, as the Cut tool cuts it. The corner is a tetrahedron of
/// 120³⁄6, and the rest is five times that.
///
/// Ids: the cube tool's own, `c0` on; `cut` the plane, `tri` the
/// section, `corner` and `rest` the two parts, `vc` and `vr` their
/// volumes.
Construction buildCubeCornerCut() {
  final c = Construction();
  var ids = 0;
  final tool = CubeTool(newId: () => 'c${ids++}');
  tool.onInput(ToolInput(const Vec2(-60, -60), objects: c.objects));
  (tool.onInput(
    ToolInput(const Vec2(60, -60), objects: c.objects),
  ) as ToolCommitted).command.apply(c);
  final cube = c.objects.whereType<Prism>().single;
  final plane = ThreePointPlane(
    id: 'cut',
    point1: cube.base[1],
    point2: cube.base[3],
    point3: cube.top,
  );
  c.add(plane);
  _cutBothWays(c, cube, plane, cube.base[0].spacePosition!, [
    'tri',
    'corner',
    'rest',
  ]);
  c
    ..add(VolumeMeasurement(id: 'vc', solid: c.byId('corner')! as GeoSolid))
    ..add(VolumeMeasurement(id: 'vr', solid: c.byId('rest')! as GeoSolid));
  return c;
}

/// Intent 021: a pyramid of height 160 over a square of side 120, cut
/// level at half its height by the plane on the midpoints of three of
/// its slant edges, as the Cut tool cuts it. The top is an eighth of
/// the pyramid and the frustum seven; the frustum's sides are four
/// trapezia of 120 and 60 by √7300.
///
/// Ids: `p0` to `p3` the base, `apex`, `pyr`, `e0` on its edges; `m0`
/// to `m2` the midpoints, `cut` the plane, `square` the section,
/// `frustum` and `top` the parts; `vf` and `vt` their volumes and `lat`
/// the frustum's lateral area.
Construction buildPyramidFrustum() {
  final base = [
    for (final (i, (x, y)) in const [
      (0.0, 0.0),
      (120.0, 0.0),
      (120.0, 120.0),
      (0.0, 120.0),
    ].indexed)
      FreePoint(id: 'p$i', position: Vec2(x, y)),
  ];
  final apex = FreePoint(id: 'apex', position: const Vec2(60, 60), height: 160);
  final built = PyramidTool(newId: () => 'pyr').build(base, apex, null);
  final pyramid = built.solid;
  final middles = [
    for (var i = 0; i < 3; i++)
      Midpoint(id: 'm$i', point1: base[i], point2: apex),
  ];
  final plane = ThreePointPlane(
    id: 'cut',
    point1: middles[0],
    point2: middles[1],
    point3: middles[2],
  );
  final c = Construction();
  for (final object in <GeoObject>[
    ...base,
    apex,
    ...built.created,
    for (final (k, (i, j)) in pyramid.edges.indexed)
      Segment(id: 'e$k', point1: built.corners[i], point2: built.corners[j]),
    ...middles,
    plane,
  ]) {
    c.add(object);
  }
  _cutBothWays(c, pyramid, plane, base[0].spacePosition!, [
    'square',
    'frustum',
    'top',
  ]);
  final frustum = c.byId('frustum')! as GeoSolid;
  final top = c.byId('top')! as GeoSolid;
  // The two parts told apart by colour, as a figure of them would be.
  c.setAttributes(top.id, top.attributes.copyWith(colorArgb: 0xFFC0392B));
  c
    ..add(VolumeMeasurement(id: 'vf', solid: frustum))
    ..add(VolumeMeasurement(id: 'vt', solid: top))
    ..add(SurfaceAreaMeasurement(id: 'lat', solid: frustum, lateral: true));
  return c;
}

/// Intent 021, stage B: a cube of side 120 cut level at a third of its
/// height, and the slab under that plane cut again by a plane that
/// leans across it, as the Cut tool cuts them. Three parts that fill
/// the cube: 1 152 000 over the first plane, and under it 312 000 and
/// 264 000 either side of the second.
///
/// Ids: the cube tool's own, `c0` on; `a0` to `a2` on the level plane
/// `level`, `b0` to `b2` on the leaning one `lean`; `mid` the cube's
/// section, `slab` and `upper` its parts; `wall` the slab's section,
/// `near` and `far` its parts; `vu`, `vn` and `vf` the three volumes.
Construction buildCubeCutTwice() {
  final c = Construction();
  var ids = 0;
  final tool = CubeTool(newId: () => 'c${ids++}');
  tool.onInput(ToolInput(const Vec2(-60, -60), objects: c.objects));
  (tool.onInput(
    ToolInput(const Vec2(60, -60), objects: c.objects),
  ) as ToolCommitted).command.apply(c);
  final cube = c.objects.whereType<Prism>().single;
  final corners = [for (final p in cube.base) p.position!];
  final centre = (corners[0] + corners[2]) / 2.0;
  ThreePointPlane on(String id, String prefix, List<(Vec2, double)> at) {
    final points = [
      for (final (i, (offset, height)) in at.indexed)
        FreePoint(id: '$prefix$i', position: centre + offset, height: height),
    ];
    points.forEach(c.add);
    final plane = ThreePointPlane(
      id: id,
      point1: points[0],
      point2: points[1],
      point3: points[2],
    );
    c.add(plane);
    return plane;
  }

  final level = on('level', 'a', const [
    (Vec2(-90, -90), 40),
    (Vec2(90, -90), 40),
    (Vec2(-90, 90), 40),
  ]);
  final lean = on('lean', 'b', const [
    (Vec2(0, -90), 0),
    (Vec2(0, 90), 0),
    (Vec2(30, -90), 120),
  ]);
  _cutBothWays(c, cube, level, cube.base[0].spacePosition!, [
    'mid',
    'slab',
    'upper',
  ]);
  final slab = c.byId('slab')! as GeoSolid;
  // The slab's corner with the least x: on the near side of the lean.
  final nearCorner = [for (final p in cube.base) p.spacePosition!]
      .reduce((a, b) => a.x <= b.x ? a : b);
  _cutBothWays(c, slab, lean, nearCorner, ['wall', 'near', 'far']);
  c
    ..add(VolumeMeasurement(id: 'vu', solid: c.byId('upper')! as GeoSolid))
    ..add(VolumeMeasurement(id: 'vn', solid: c.byId('near')! as GeoSolid))
    ..add(VolumeMeasurement(id: 'vf', solid: c.byId('far')! as GeoSolid));
  return c;
}

/// A plane level at [height] over the base plane, on three free points
/// `<id>0` to `<id>2` round ([x], [y]).
ThreePointPlane _levelPlane(
  Construction c,
  String id,
  double x,
  double y,
  double height,
) {
  final points = [
    for (final (i, (dx, dy)) in const [
      (-90.0, -70.0),
      (90.0, -70.0),
      (0.0, 90.0),
    ].indexed)
      FreePoint(id: '$id$i', position: Vec2(x + dx, y + dy), height: height),
  ];
  points.forEach(c.add);
  final plane = ThreePointPlane(
    id: id,
    point1: points[0],
    point2: points[1],
    point3: points[2],
  );
  c.add(plane);
  return plane;
}

/// Intent 021, stage C: a cone of radius 60 and height 160 cut level at
/// half its height, as the Cut tool cuts it. The tip is an eighth of
/// the cone and the frustum seven; the frustum's side is three quarters
/// of the cone's.
///
/// Ids: `ko`, `kr`, `kc` the base, `ka` the apex, `cone`; `level0` to
/// `level2` and `level` the plane, `disc` the section, `frustum` and
/// `tip` the parts; `vf` and `vt` their volumes, `lat` the frustum's
/// lateral area and `all` its whole surface.
Construction buildConeFrustum() {
  final c = Construction();
  final ko = FreePoint(id: 'ko', position: const Vec2(0, 0));
  final kr = FreePoint(id: 'kr', position: const Vec2(60, 0));
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = RaisedPoint(id: 'ka', foot: ko, height: 160);
  final cone = Cone(id: 'cone', base: kc, apex: ka);
  [ko, kr, kc, ka, cone].forEach(c.add);
  final level = _levelPlane(c, 'level', 0, 0, 80);
  _cutBothWays(c, cone, level, const Vec3(60, 0, 0), [
    'disc',
    'frustum',
    'tip',
  ]);
  final frustum = c.byId('frustum')! as GeoSolid;
  final tip = c.byId('tip')! as GeoSolid;
  c.setAttributes(tip.id, tip.attributes.copyWith(colorArgb: 0xFFC0392B));
  c
    ..add(VolumeMeasurement(id: 'vf', solid: frustum))
    ..add(VolumeMeasurement(id: 'vt', solid: tip))
    ..add(SurfaceAreaMeasurement(id: 'lat', solid: frustum, lateral: true))
    ..add(SurfaceAreaMeasurement(id: 'all', solid: frustum));
  return c;
}

/// Intent 021, stage C: a sphere of radius 100 cut level at 60 over its
/// centre, as the Cut tool cuts it. The cap is 40 high: `π 40² (300 −
/// 40) ⁄ 3` under `2π · 100 · 40` of the sphere.
///
/// Ids: `so`, `sr`, `sphere`; `level0` to `level2` and `level` the
/// plane, `circle` the section, `cap` and `rest` the parts; `vc` and
/// `vr` their volumes and `ac` the cap's curved area.
Construction buildSphereCap() {
  final c = Construction();
  final so = FreePoint(id: 'so', position: const Vec2(0, 0));
  final sr = FreePoint(id: 'sr', position: const Vec2(100, 0));
  final sphere = Sphere(id: 'sphere', centre: so, through: sr);
  [so, sr, sphere].forEach(c.add);
  final level = _levelPlane(c, 'level', 0, 0, 60);
  _cutBothWays(c, sphere, level, const Vec3(0, 0, 100), [
    'circle',
    'cap',
    'rest',
  ]);
  final cap = c.byId('cap')! as GeoSolid;
  c.setAttributes(cap.id, cap.attributes.copyWith(colorArgb: 0xFFC0392B));
  c
    ..add(VolumeMeasurement(id: 'vc', solid: cap))
    ..add(VolumeMeasurement(id: 'vr', solid: c.byId('rest')! as GeoSolid))
    ..add(SurfaceAreaMeasurement(id: 'ac', solid: cap, lateral: true));
  return c;
}

/// Intent 021, stage C: the round parts side by side. A cone's frustum
/// and tip, a sphere's cap and the rest of it, and a leaning cylinder
/// cut aslant through its far end into a wedge and what is left.
///
/// Ids: each solid's as in [buildConeFrustum] and [buildSphereCap],
/// the cone at the left and the sphere in the middle; `yo`, `yr`, `yc`,
/// `yt`, `cyl`, `yend`, `yrim` the cylinder, `s0` to `s2` and `slant`
/// its plane, `ellipse` the section, `wedge` and `stump` its parts,
/// `vw` and `vs` their volumes.
Construction buildRoundParts() {
  final c = Construction();
  final ko = FreePoint(id: 'ko', position: const Vec2(-260, 0));
  final kr = FreePoint(id: 'kr', position: const Vec2(-200, 0));
  final kc = CircleCenterPoint(id: 'kc', center: ko, onCircle: kr);
  final ka = RaisedPoint(id: 'ka', foot: ko, height: 160);
  final cone = Cone(id: 'cone', base: kc, apex: ka);
  [ko, kr, kc, ka, cone].forEach(c.add);
  final level = _levelPlane(c, 'level', -260, 0, 80);
  _cutBothWays(c, cone, level, const Vec3(-200, 0, 0), [
    'disc',
    'frustum',
    'tip',
  ]);

  final so = FreePoint(id: 'so', position: const Vec2(0, 0), height: 80);
  final sr = FreePoint(id: 'sr', position: const Vec2(80, 0), height: 80);
  final sphere = Sphere(id: 'sphere', centre: so, through: sr);
  [so, sr, sphere].forEach(c.add);
  final over = _levelPlane(c, 'over', 0, 0, 120);
  _cutBothWays(c, sphere, over, const Vec3(0, 0, 160), [
    'circle',
    'cap',
    'rest',
  ]);

  final yo = FreePoint(id: 'yo', position: const Vec2(240, 0));
  final yr = FreePoint(id: 'yr', position: const Vec2(300, 0));
  final yc = CircleCenterPoint(id: 'yc', center: yo, onCircle: yr);
  final yt = FreePoint(id: 'yt', position: const Vec2(260, 20), height: 150);
  final cylinder = Cylinder(id: 'cyl', base: yc, top: yt);
  final yend = FacePlane(id: 'yend', solid: cylinder, face: Cylinder.farEnd);
  final yrim = SolidEndCircle(id: 'yrim', plane: yend);
  final s = [
    FreePoint(id: 's0', position: const Vec2(190, -60), height: 90),
    FreePoint(id: 's1', position: const Vec2(190, 60), height: 80),
    FreePoint(id: 's2', position: const Vec2(330, 0), height: 170),
  ];
  final slant = ThreePointPlane(
    id: 'slant',
    point1: s[0],
    point2: s[1],
    point3: s[2],
  );
  [yo, yr, yc, yt, cylinder, yend, yrim, ...s, slant].forEach(c.add);
  _cutBothWays(c, cylinder, slant, const Vec3(260, 20, 150), [
    'ellipse',
    'wedge',
    'stump',
  ]);
  for (final id in const ['tip', 'cap', 'wedge']) {
    c.setAttributes(id, c.byId(id)!.attributes.copyWith(colorArgb: 0xFFC0392B));
  }
  c
    ..add(VolumeMeasurement(id: 'vw', solid: c.byId('wedge')! as GeoSolid))
    ..add(VolumeMeasurement(id: 'vs', solid: c.byId('stump')! as GeoSolid));
  return c;
}

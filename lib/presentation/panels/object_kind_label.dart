import '../../domain/construction/geo_object.dart';
import '../../domain/construction/objects/angle_bisector_line.dart';
import '../../domain/construction/objects/apollonius_circle.dart';
import '../../domain/construction/objects/arc.dart';
import '../../domain/construction/objects/arc_angle.dart';
import '../../domain/construction/objects/area_measurement.dart';
import '../../domain/construction/objects/axis_rotated_point.dart';
import '../../domain/construction/objects/bifocal_conic.dart';
import '../../domain/construction/objects/centroid.dart';
import '../../domain/construction/objects/circle_center.dart';
import '../../domain/construction/objects/circle_segment.dart';
import '../../domain/construction/objects/circumcenter.dart';
import '../../domain/construction/objects/compass_circle.dart';
import '../../domain/construction/objects/cone.dart';
import '../../domain/construction/objects/cylinder.dart';
import '../../domain/construction/objects/diameter_circle.dart';
import '../../domain/construction/objects/dihedral_angle.dart';
import '../../domain/construction/objects/distance_measurement.dart';
import '../../domain/construction/objects/face_area_measurement.dart';
import '../../domain/construction/objects/five_point_conic.dart';
import '../../domain/construction/objects/fixed_angle_line.dart';
import '../../domain/construction/objects/focal_conic.dart';
import '../../domain/construction/objects/geo_sphere.dart';
import '../../domain/construction/objects/great_circle_arc.dart';
import '../../domain/construction/objects/great_circle_plane.dart';
import '../../domain/construction/objects/harmonic_conjugate_point.dart';
import '../../domain/construction/objects/homothetic_point.dart';
import '../../domain/construction/objects/image_plane.dart';
import '../../domain/construction/objects/incenter.dart';
import '../../domain/construction/objects/inscribed_circle.dart';
import '../../domain/construction/objects/intersection_point.dart';
import '../../domain/construction/objects/length_measurement.dart';
import '../../domain/construction/objects/line_angle.dart';
import '../../domain/construction/objects/line_distance_measurement.dart';
import '../../domain/construction/objects/line_plane_angle.dart';
import '../../domain/construction/objects/line_plane_distance_measurement.dart';
import '../../domain/construction/objects/line_plane_intersection_point.dart';
import '../../domain/construction/objects/line_solid_intersection_point.dart';
import '../../domain/construction/objects/line_sphere_intersection_point.dart';
import '../../domain/construction/objects/midpoint.dart';
import '../../domain/construction/objects/nine_point_circle.dart';
import '../../domain/construction/objects/orthocenter.dart';
import '../../domain/construction/objects/parallel_line.dart';
import '../../domain/construction/objects/perpendicular_bisector_line.dart';
import '../../domain/construction/objects/perpendicular_line.dart';
import '../../domain/construction/objects/perpendicular_to_plane_line.dart';
import '../../domain/construction/objects/plane_distance_measurement.dart';
import '../../domain/construction/objects/plane_intersection_line.dart';
import '../../domain/construction/objects/plane_reflected_point.dart';
import '../../domain/construction/objects/point_line_distance_measurement.dart';
import '../../domain/construction/objects/point_on_object.dart';
import '../../domain/construction/objects/point_on_side.dart';
import '../../domain/construction/objects/point_on_sphere.dart';
import '../../domain/construction/objects/point_plane_distance_measurement.dart';
import '../../domain/construction/objects/polar_line.dart';
import '../../domain/construction/objects/polyhedron_part.dart';
import '../../domain/construction/objects/prism.dart';
import '../../domain/construction/objects/projection_point.dart';
import '../../domain/construction/objects/proportional_raised_point.dart';
import '../../domain/construction/objects/pyramid.dart';
import '../../domain/construction/objects/radical_axis_line.dart';
import '../../domain/construction/objects/raised_point.dart';
import '../../domain/construction/objects/ratio_apollonius_circle.dart';
import '../../domain/construction/objects/ray.dart';
import '../../domain/construction/objects/round_part.dart';
import '../../domain/construction/objects/round_section.dart';
import '../../domain/construction/objects/scaled_compass_circle.dart';
import '../../domain/construction/objects/section_corner.dart';
import '../../domain/construction/objects/section_polygon.dart';
import '../../domain/construction/objects/sector.dart';
import '../../domain/construction/objects/segment.dart';
import '../../domain/construction/objects/segment_ratio_point.dart';
import '../../domain/construction/objects/side_line_end.dart';
import '../../domain/construction/objects/slope_measurement.dart';
import '../../domain/construction/objects/solid_end_circle.dart';
import '../../domain/construction/objects/space_line_angle.dart';
import '../../domain/construction/objects/sphere_center.dart';
import '../../domain/construction/objects/sphere_meet_circle.dart';
import '../../domain/construction/objects/sphere_meet_plane.dart';
import '../../domain/construction/objects/sphere_section_circle.dart';
import '../../domain/construction/objects/sphere_tangent_plane.dart';
import '../../domain/construction/objects/spherical_triangle.dart';
import '../../domain/construction/objects/stated_radius_circle.dart';
import '../../domain/construction/objects/surface_area_measurement.dart';
import '../../domain/construction/objects/tangent_line.dart';
import '../../domain/construction/objects/two_line_bisector_line.dart';
import '../../domain/construction/objects/volume_measurement.dart';
import '../../domain/math/rational.dart';
import '../../domain/math/round_shape.dart';
import '../../domain/projective/space/round_section.dart';

/// The user-facing name of an object's construction kind, for the
/// inspector and (later) the object tree.
///
/// A switch over concrete types rather than `runtimeType.toString()`:
/// dart2js minifies type names in release web builds. Concrete cases
/// come before their sealed kind, whose case doubles as the fallback
/// for types added later — a new object shows its kind ("Point") until
/// someone adds it here.
String objectKindLabel(GeoObject object) => switch (object) {
  // A section says how many sides it has now: the count is the first
  // thing asked of one, and it changes as the plane moves.
  // In several pieces it says how many, which is the first thing asked
  // of it then (intent 020).
  SectionPolygon(:final pieceCount) when pieceCount > 1 =>
    'Section ($pieceCount pieces)',
  SectionPolygon(:final sideCount) => switch (sideCount) {
    0 => 'Section (none)',
    final n => 'Section ($n sides)',
  },
  // A part says what it is a part of, down to the solid no plane cut.
  PolyhedronPart() => 'Part of a ${_rootKind(object)}',
  RoundPart(:final solid) => switch (solid) {
    GeoSphere() => 'Part of a sphere',
    Cone() => 'Part of a cone',
    Cylinder() => 'Part of a cylinder',
    _ => 'Part of a solid',
  },
  LinePlaneIntersectionPoint() => 'Line meets plane',
  LineSphereIntersectionPoint() => 'Line meets sphere',
  LineSolidIntersectionPoint(:final solid) =>
    solid is Cone ? 'Line meets cone' : 'Line meets cylinder',
  SphereSectionCircle() => 'Section of a sphere',
  SphereMeetCircle() => 'Spheres meet',
  GreatCircleArc() => 'Great-circle arc',
  SphericalTriangle() => 'Spherical triangle',
  ArcAngle() => 'Angle between arcs',
  SphereCenter() => 'Centre of a sphere',
  SolidEndCircle() => 'End of a cylinder',
  RoundSection() => _roundSectionLabel(object),
  SectionCorner() => 'Corner of a section',
  PerpendicularToPlaneLine() => 'Perpendicular to plane',
  PlaneIntersectionLine() => 'Planes meet',
  RaisedPoint() => 'Raised point',
  ProportionalRaisedPoint() => 'Raised point',
  Midpoint() => 'Midpoint',
  IntersectionPoint() => 'Intersection point',
  PointOnObject() => 'Point on object',
  PointOnSphere() => 'Point on a sphere',
  SideLineEnd(:final far) =>
    far ? 'Far end of a generator' : 'Foot of a generator',
  PointOnSide(:final solid) =>
    solid is Cone ? 'Point on a cone' : 'Point on a cylinder',
  SegmentRatioPoint() => 'Segment-ratio point',
  ProjectionPoint() => 'Projection point',
  HomotheticPoint() => 'Homothetic point',
  PlaneReflectedPoint() => 'Point mirrored in a plane',
  AxisRotatedPoint() => 'Point turned about a line',
  HarmonicConjugatePoint() => 'Harmonic conjugate',
  Centroid() => 'Centroid',
  Orthocenter() => 'Orthocenter',
  Incenter() => 'Incenter',
  Circumcenter() => 'Circumcenter',
  CircleCenter() => 'Circle center',
  GeoPoint() => 'Point',
  Segment() => 'Segment',
  Ray() => 'Ray',
  PerpendicularLine() => 'Perpendicular line',
  ParallelLine() => 'Parallel line',
  AngleBisectorLine() => 'Angle bisector',
  TwoLineBisectorLine() => 'Angle bisector',
  PerpendicularBisectorLine() => 'Perpendicular bisector',
  TangentLine() => 'Tangent line',
  PolarLine() => 'Polar line',
  RadicalAxisLine() => 'Radical axis',
  // The constant-stating kinds (Phase 184) carry their value in the
  // label: the number *is* what distinguishes them from the kind they
  // otherwise look like, and it is exact, so it is spelled exactly —
  // "45/2°", never "22.5°".
  FixedAngleLine(:final turn) => 'Line at ${turn * Rational.whole(180)}°',
  GeoLine() => 'Line',
  CircleSegment() => 'Circle segment',
  Arc() => 'Arc',
  Sector() => 'Sector',
  CompassCircle() => 'Compass circle',
  DiameterCircle() => 'Circle by diameter',
  NinePointCircle() => 'Nine-point circle',
  InscribedCircle() => 'Inscribed circle',
  ApolloniusCircle() => 'Apollonius circle',
  StatedRadiusCircle(:final radius) => 'Circle of radius $radius',
  ScaledCompassCircle(:final factor) => 'Compass circle × $factor',
  RatioApolloniusCircle(:final ratio) => 'Apollonius circle, ratio $ratio',
  FivePointConic() => 'Conic',
  // The stored parameter *is* the class here, so the label reads it
  // back rather than asking `ConicShape` — a parabola built as one
  // says so even where the classifier's √eps double root is noisy.
  FocalConic(:final eccentricity) when eccentricity == 1 => 'Parabola',
  FocalConic() => 'Conic',
  BifocalConic(:final difference) => difference ? 'Hyperbola' : 'Ellipse',
  GeoCircle() => 'Circle',
  LineAngle() || SpaceLineAngle() => 'Angle between lines',
  LinePlaneAngle() => 'Angle between a line and a plane',
  DihedralAngle() => 'Dihedral angle',
  GeoAngle() => 'Angle',
  GeoPolygon() => 'Polygon',
  DistanceMeasurement() => 'Distance',
  PointPlaneDistanceMeasurement() => 'Distance to a plane',
  LineDistanceMeasurement() => 'Distance between lines',
  PointLineDistanceMeasurement() => 'Distance to a line',
  PlaneDistanceMeasurement() => 'Distance between planes',
  LinePlaneDistanceMeasurement() => 'Distance from a line to a plane',
  AreaMeasurement() => 'Area',
  FaceAreaMeasurement() => 'Area of a face',
  VolumeMeasurement() => 'Volume',
  SurfaceAreaMeasurement(:final lateral) =>
    lateral ? 'Lateral area' : 'Surface area',
  LengthMeasurement(:final subject) =>
    subject is SectionPolygon || subject is RoundSection
        ? 'Perimeter'
        : 'Length',
  SlopeMeasurement() => 'Slope',
  GeoMeasurement() => 'Measurement',
  GeoText() => 'Text',
  Pyramid() => 'Pyramid',
  Prism() => 'Prism',
  // A round solid says its size, which nothing else on the canvas
  // prints: its radius, and for a cone and a cylinder the height over
  // the base, which is not the length of a leaning axis.
  GeoSphere(shape: SphereShape(:final radius)) =>
    'Sphere (radius ${_length(radius)})',
  Cone(:final shape?) =>
    'Cone (radius ${_length(shape.radius)}, '
        'height ${_length(shape.height.abs())})',
  Cylinder(:final shape?) =>
    'Cylinder (radius ${_length(shape.radius)}, '
        'height ${_length(shape.height.abs())})',
  GeoSphere() => 'Sphere',
  Cone() => 'Cone',
  Cylinder() => 'Cylinder',
  ImagePlane() => 'Image of a plane',
  SphereTangentPlane() => 'Tangent plane',
  SphereMeetPlane() => 'Plane two spheres share',
  GreatCirclePlane() => 'Plane of a great-circle arc',
  GeoPlane() => 'Plane',
  GeoSolid() => 'Solid',
  GeoLocus() => 'Locus',
};

/// A length to two places, with no trailing zeros: 80, 12.5, 0.33.
String _length(double value) {
  final fixed = value.toStringAsFixed(2);
  return fixed.contains('.')
      ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
      : fixed;
}

/// A section of a cone or a cylinder says what it is now, and what the
/// flat ends cut off it. Of the two straight shapes the ends are sides
/// like the others and go without saying.
String _roundSectionLabel(RoundSection section) {
  final cut = section.cut;
  if (cut == null) {
    return 'Section (none)';
  }
  final name = switch (cut.kind) {
    RoundCutKind.circle => 'circle',
    RoundCutKind.ellipse => 'ellipse',
    RoundCutKind.parabola => 'parabola',
    RoundCutKind.hyperbola => 'hyperbola',
    RoundCutKind.triangle => 'triangle',
    RoundCutKind.parallelogram => 'parallelogram',
  };
  final by = switch ((cut.cutsBase, cut.cutsFarEnd)) {
    _ when cut.arcs.isEmpty => '',
    (true, true) => ', cut by both ends',
    (true, false) => ', cut by the base',
    (false, true) => ', cut by the far end',
    (false, false) => '',
  };
  return 'Section: $name$by';
}

/// What a part is cut from, in a word: the solid at the bottom of a
/// part of a part.
String _rootKind(GeoSolid part) {
  var solid = part;
  while (solid is PolyhedronPart) {
    solid = solid.solid;
  }
  return switch (solid) {
    Prism() => 'prism',
    Pyramid() => 'pyramid',
    _ => 'solid',
  };
}

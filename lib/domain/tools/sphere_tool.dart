import '../construction/geo_object.dart';
import '../construction/objects/diameter_sphere.dart';
import '../construction/objects/fixed_radius_sphere.dart';
import '../construction/objects/four_point_sphere.dart';
import '../construction/objects/sphere.dart';
import 'multi_point_tool.dart';
import 'tool.dart';

/// Sphere (intent 004, milestone 5): its centre, then a point on it.
///
/// A tool of space, like Segment: it is handed any two points wherever
/// they are, and a tap on empty canvas makes a point in the active
/// plane. The same sphere twice is one sphere.
class SphereTool extends MultiPointTool implements ScopedTool {
  SphereTool({required super.newId});

  @override
  ToolScope get scope => ToolScope.space;

  @override
  int get pointCount => 2;

  @override
  List<GeoObject> buildObjects(List<GeoPoint> points) {
    final centre = points[0];
    final through = points[1];
    if (constructionObjects.any(
      (o) =>
          o is Sphere &&
          identical(o.centre, centre) &&
          identical(o.through, through),
    )) {
      return const [];
    }
    return [Sphere(id: newId(), centre: centre, through: through)];
  }
}

/// Sphere through four points (intent 019), in any order: the same four
/// are one sphere.
class FourPointSphereTool extends MultiPointTool implements ScopedTool {
  FourPointSphereTool({required super.newId});

  @override
  ToolScope get scope => ToolScope.space;

  @override
  int get pointCount => 4;

  @override
  List<GeoObject> buildObjects(List<GeoPoint> points) {
    if (constructionObjects.any(
      (o) =>
          o is FourPointSphere &&
          points.every((p) => o.points.any((q) => identical(p, q))),
    )) {
      return const [];
    }
    return [
      FourPointSphere(
        id: newId(),
        point1: points[0],
        point2: points[1],
        point3: points[2],
        point4: points[3],
      ),
    ];
  }
}

/// Sphere on a diameter (intent 019): its two ends, in either order.
class DiameterSphereTool extends MultiPointTool implements ScopedTool {
  DiameterSphereTool({required super.newId});

  @override
  ToolScope get scope => ToolScope.space;

  @override
  int get pointCount => 2;

  @override
  List<GeoObject> buildObjects(List<GeoPoint> points) {
    final [a, b] = points;
    if (constructionObjects.any(
      (o) =>
          o is DiameterSphere &&
          (identical(o.point1, a) && identical(o.point2, b) ||
              identical(o.point1, b) && identical(o.point2, a)),
    )) {
      return const [];
    }
    return [DiameterSphere(id: newId(), point1: a, point2: b)];
  }
}

/// Sphere of a given radius (intent 019): one tap for the centre, the
/// radius from a dialog before the tool is active, as for
/// `FixedRadiusCircleTool`.
class FixedRadiusSphereTool extends MultiPointTool implements ScopedTool {
  FixedRadiusSphereTool({required super.newId, required this.radius})
    : assert(
        radius.isFinite && radius > 0,
        'the dialog admits only finite positive radii',
      );

  /// Radius in world units, fixed for the tool's lifetime.
  final double radius;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  int get pointCount => 1;

  @override
  List<GeoObject> buildObjects(List<GeoPoint> points) {
    final centre = points.single;
    if (constructionObjects.any(
      (o) =>
          o is FixedRadiusSphere &&
          identical(o.centre, centre) &&
          o.radius == radius,
    )) {
      return const [];
    }
    return [FixedRadiusSphere(id: newId(), centre: centre, radius: radius)];
  }
}

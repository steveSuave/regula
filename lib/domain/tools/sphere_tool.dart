import '../construction/geo_object.dart';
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

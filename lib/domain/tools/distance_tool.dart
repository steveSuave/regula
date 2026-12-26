import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/distance_measurement.dart';
import '../construction/objects/length_measurement.dart';
import '../construction/objects/point_plane_distance_measurement.dart';
import '../construction/objects/round_section.dart';
import 'plane_target.dart';
import 'tool.dart';
import 'two_point_tool.dart';

/// The distance / length tool. Two point taps measure the distance
/// between them — the plain [TwoPointTool] flow, resolving each tap
/// through the point ladder. But a *first* tap whose topmost hit is a
/// circle, arc or sector instead commits a [LengthMeasurement] of that
/// curve (circumference, arc length, or sector perimeter) in one command.
///
/// Topmost-only keeps the rest of the ladder intact: an in-threshold
/// point outranks the curve and starts a point-to-point measurement, and
/// a tap near a line-circle crossing with the line on top still snaps an
/// intersection point. With one point already collected, curve taps glue
/// a `PointOnObject` as before, so point-to-curve-point distances remain
/// constructible.
///
/// **In space** (intent 004, milestone 4) the tool is `ToolScope.space`:
/// it is handed whatever is under the tap and never refuses for the
/// active plane's sake. Two points anywhere give a
/// [DistanceMeasurement], which reads itself in its sheet when the
/// points share one and in space when they do not. A point and then a
/// plane's patch or a face of a solid give a
/// [PointPlaneDistanceMeasurement]. The active plane is not such a
/// plane: a tap on its patch places a point in it, as it always has.
///
/// The ladder's creating rungs are kept to the active sheet. A new
/// point is glued to a curve, or snapped to a crossing, only when the
/// curve has a value in the active plane's own coordinates (or is a
/// line drawn from its space value, which hosts a glued point wherever
/// it is); a curve of another plane is passed over, so no planar object
/// is built across sheets.
class DistanceTool extends TwoPointTool {
  DistanceTool({required super.newId})
    : super(build: _distance, scope: ToolScope.space);

  static GeoObject _distance(String id, GeoPoint a, GeoPoint b) =>
      DistanceMeasurement(id: id, point1: a, point2: b);

  @override
  ToolResult onInput(ToolInput input) {
    // A section of a cone or a cylinder is a region with no length to
    // give (intent 015): on it the first tap is a point, as the second is.
    if (input.hit case final GeoCircle subject
        when collectedVertices.isEmpty && subject is! RoundSection) {
      return ToolCommitted(
        AddObjectCommand(LengthMeasurement(id: newId(), subject: subject)),
      );
    }
    if (collectedVertices case [final point]) {
      final target = planeTargetOf(input, newId);
      if (target != null) {
        return _toPlane(input, point, target);
      }
    }
    // A curve of another plane cannot take a point from here. Saying
    // so is better than quietly putting one on the plane behind it.
    final kept = _keptToTheActiveSheet(input);
    final hit = input.hit;
    if ((hit is GeoLine || hit is GeoCircle) && !kept.hits.contains(hit)) {
      return const ToolRefused(ScopeRefusal.notInPlane);
    }
    return super.onInput(kept);
  }

  ToolResult _toPlane(ToolInput input, GeoPoint point, PlaneTarget target) {
    if (input.objects.any(
      (o) =>
          o is PointPlaneDistanceMeasurement &&
          identical(o.point, point) &&
          identical(o.plane, target.plane),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    // A point the first tap made is not in the construction yet.
    final pointIsNew = !constructionObjects.any((o) => identical(o, point));
    reset();
    final commands = [
      if (pointIsNew) AddObjectCommand(point),
      if (target.isNew) AddObjectCommand(target.plane),
      AddObjectCommand(
        PointPlaneDistanceMeasurement(
          id: newId(),
          point: point,
          plane: target.plane,
        ),
      ),
    ];
    return ToolCommitted(
      commands.length == 1 ? commands.single : MacroCommand(commands),
    );
  }

  /// [input] as the point ladder may see it: every point, and the
  /// curves a new point could be put on from the active plane.
  ToolInput _keptToTheActiveSheet(ToolInput input) {
    final active = input.plane;
    final target = active == null ? Sheet.base : Sheet.of(active);
    bool usable(GeoObject hit) => switch (hit) {
      GeoLine() =>
        (hit.sheet == target && hit.projLine != null) ||
            (hit.line == null && hit.hasSpaceExtent),
      GeoCircle() => hit.sheet == target && hit.conic != null,
      _ => true,
    };
    return input.withHits([
      for (final hit in input.hits)
        if (usable(hit)) hit,
    ]);
  }
}

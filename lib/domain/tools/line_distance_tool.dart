import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/distance_measurement.dart';
import '../construction/objects/line_distance_measurement.dart';
import '../construction/objects/line_plane_distance_measurement.dart';
import '../construction/objects/plane_distance_measurement.dart';
import '../construction/objects/point_line_distance_measurement.dart';
import '../construction/objects/point_plane_distance_measurement.dart';
import '../math/vec2.dart';
import '../projective/absolute.dart';
import 'plane_target.dart';
import 'tool.dart';

/// Distance between lines and planes: two taps, each on a point, a
/// line, or a plane, give the distance between the two (intent 004,
/// milestone 4, for two lines; intent 017 for the rest).
///
/// | The two taps, in either order | What is measured |
/// |---|---|
/// | line, line | their common perpendicular |
/// | point, line | the perpendicular from the point |
/// | point, plane | the perpendicular from the point |
/// | plane, plane | the gap when parallel, else 0 |
/// | line, plane | the gap when parallel, else 0 |
/// | point, point | the distance |
///
/// Its own tool and not a mode of Distance, because a tap on a line
/// with the Distance tool already means "a point on this line", in
/// every document there is. This tool makes no point: a tap is read
/// for what is there.
///
/// **What a tap is on.** A point or a line among everything under it,
/// the first of them, so a line seen through a face or a patch is
/// taken. Failing both, the plane under it: a patch, or a face of a
/// solid (`planeTargetOf`). The active plane is a plane like any other
/// here, since the tool has no other use for a tap on it. A tap on
/// what is already held, or on nothing, is ignored. The same pair
/// again, in either order, is one measurement.
class LineDistanceTool implements ToolInputPreview, ScopedTool {
  LineDistanceTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  /// Space is Euclidean: there is no common perpendicular to speak of
  /// under another absolute.
  bool availableUnder(Absolute absolute) => absolute.isEuclidean;

  GeoObject? _first;

  /// Whether [_first] is a face's plane this tool made, to be added by
  /// its own command.
  bool _firstIsNew = false;

  @override
  bool get hasPartialInput => _first != null;

  @override
  List<Vec2> get previewPositions => const [];

  @override
  List<String> get previewObjectIds => switch (_first) {
    null => const [],
    final GeoPlane plane => [planeTargetHighlightId(plane)],
    final other => [other.id],
  };

  @override
  ToolResult onInput(ToolInput input) {
    if (!availableUnder(input.absolute)) {
      return const ToolIgnored();
    }
    final first = _first;
    var picked = input.hits
        .where((hit) => hit is GeoPoint || hit is GeoLine)
        .where((hit) => !identical(hit, first))
        .firstOrNull;
    var pickedIsNew = false;
    if (picked == null &&
        !input.hits.any((hit) => hit is GeoPoint || hit is GeoLine)) {
      final target = planeTargetOf(
        input,
        newId,
        takeActive: true,
        held: [if (first is GeoPlane) first],
      );
      if (target != null && !identical(target.plane, first)) {
        picked = target.plane;
        pickedIsNew = target.isNew;
      }
    }
    if (picked == null) {
      return const ToolIgnored();
    }
    if (first == null) {
      _first = picked;
      _firstIsNew = pickedIsNew;
      return const ToolAccepted();
    }
    final firstIsNew = _firstIsNew;
    reset();
    final measurement = _between(first, picked, input.objects);
    if (measurement == null) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final commands = [
      if (firstIsNew) AddObjectCommand(first),
      if (pickedIsNew) AddObjectCommand(picked),
      AddObjectCommand(measurement),
    ];
    return ToolCommitted(
      commands.length == 1 ? commands.single : MacroCommand(commands),
    );
  }

  /// The measurement between [a] and [b], or null when [objects] has
  /// it already.
  GeoMeasurement? _between(
    GeoObject a,
    GeoObject b,
    Iterable<GeoObject> objects,
  ) {
    bool same(GeoObject x, GeoObject y, GeoObject p, GeoObject q) =>
        (identical(x, p) && identical(y, q)) ||
        (identical(x, q) && identical(y, p));
    final id = newId();
    switch ((a, b)) {
      case (final GeoLine l, final GeoLine m):
        return objects.any(
              (o) =>
                  o is LineDistanceMeasurement && same(o.line1, o.line2, l, m),
            )
            ? null
            : LineDistanceMeasurement(id: id, line1: l, line2: m);
      case (final GeoPoint p, final GeoPoint q):
        return objects.any(
              (o) => o is DistanceMeasurement && same(o.point1, o.point2, p, q),
            )
            ? null
            : DistanceMeasurement(id: id, point1: p, point2: q);
      case (final GeoPlane p, final GeoPlane q):
        return objects.any(
              (o) =>
                  o is PlaneDistanceMeasurement &&
                  same(o.plane1, o.plane2, p, q),
            )
            ? null
            : PlaneDistanceMeasurement(id: id, plane1: p, plane2: q);
      case (final GeoPoint p, final GeoLine l) ||
          (final GeoLine l, final GeoPoint p):
        return objects.any(
              (o) =>
                  o is PointLineDistanceMeasurement &&
                  identical(o.point, p) &&
                  identical(o.line, l),
            )
            ? null
            : PointLineDistanceMeasurement(id: id, point: p, line: l);
      case (final GeoPoint p, final GeoPlane q) ||
          (final GeoPlane q, final GeoPoint p):
        return objects.any(
              (o) =>
                  o is PointPlaneDistanceMeasurement &&
                  identical(o.point, p) &&
                  identical(o.plane, q),
            )
            ? null
            : PointPlaneDistanceMeasurement(id: id, point: p, plane: q);
      case (final GeoLine l, final GeoPlane q) ||
          (final GeoPlane q, final GeoLine l):
        return objects.any(
              (o) =>
                  o is LinePlaneDistanceMeasurement &&
                  identical(o.line, l) &&
                  identical(o.plane, q),
            )
            ? null
            : LinePlaneDistanceMeasurement(id: id, line: l, plane: q);
      default:
        return null;
    }
  }

  @override
  void reset() {
    _first = null;
    _firstIsNew = false;
  }
}

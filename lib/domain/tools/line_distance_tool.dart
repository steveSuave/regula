import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/line_distance_measurement.dart';
import '../math/vec2.dart';
import '../projective/absolute.dart';
import 'tool.dart';

/// Distance between lines: two taps on two lines of space give the
/// length of their common perpendicular (intent 004, milestone 4).
///
/// Its own tool and not a mode of Distance, because a tap on a line
/// with the Distance tool already means "a point on this line", in
/// every document there is. Each tap is read for a line among
/// everything under it, so a line seen through a face or a patch is
/// taken; a tap on no line is ignored. The same pair again, in either
/// order, is one measurement.
class LineDistanceTool implements ToolInputPreview, ScopedTool {
  LineDistanceTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  /// Space is Euclidean: there is no common perpendicular to speak of
  /// under another absolute.
  bool availableUnder(Absolute absolute) => absolute.isEuclidean;

  GeoLine? _first;

  @override
  bool get hasPartialInput => _first != null;

  @override
  List<Vec2> get previewPositions => const [];

  @override
  List<String> get previewObjectIds => [?_first?.id];

  @override
  ToolResult onInput(ToolInput input) {
    if (!availableUnder(input.absolute)) {
      return const ToolIgnored();
    }
    final first = _first;
    final line = input.hits
        .whereType<GeoLine>()
        .where((l) => !identical(l, first))
        .firstOrNull;
    if (line == null) {
      return const ToolIgnored();
    }
    if (first == null) {
      _first = line;
      return const ToolAccepted();
    }
    reset();
    if (input.objects.any(
      (o) =>
          o is LineDistanceMeasurement &&
          ((identical(o.line1, first) && identical(o.line2, line)) ||
              (identical(o.line1, line) && identical(o.line2, first))),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    return ToolCommitted(
      AddObjectCommand(
        LineDistanceMeasurement(id: newId(), line1: first, line2: line),
      ),
    );
  }

  @override
  void reset() {
    _first = null;
  }
}

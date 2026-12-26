import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/volume_measurement.dart';
import '../projective/absolute.dart';
import 'tool.dart';

/// Volume: one tap on a solid gives its volume, as a
/// `VolumeMeasurement` in one command (intent 004, milestone 4).
///
/// The tap is read for a solid among everything under it, so a tap on
/// an edge or inside a section still finds the solid behind. A tap on
/// no solid is ignored, and so is one on a solid whose volume is
/// already shown.
class VolumeTool implements ScopedTool {
  VolumeTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  /// The label offset a new volume gets: under its anchor, not over
  /// it. A volume hangs from the middle of its solid, which is where
  /// the solid's own name hangs with the default offset, and the two
  /// would be printed on top of one another.
  static const double belowTheName = 6;

  /// Space is Euclidean.
  bool availableUnder(Absolute absolute) => absolute.isEuclidean;

  @override
  bool get hasPartialInput => false;

  @override
  ToolResult onInput(ToolInput input) {
    if (!availableUnder(input.absolute)) {
      return const ToolIgnored();
    }
    final solid = input.hits.whereType<GeoSolid>().firstOrNull;
    if (solid == null) {
      return const ToolIgnored();
    }
    if (input.objects.any(
      (o) => o is VolumeMeasurement && identical(o.solid, solid),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    return ToolCommitted(
      AddObjectCommand(
        VolumeMeasurement(
          id: newId(),
          solid: solid,
          attributes: const ObjectAttributes(labelDy: belowTheName),
        ),
      ),
    );
  }

  @override
  void reset() {
    // Stateless: every tap either commits or is ignored.
  }
}

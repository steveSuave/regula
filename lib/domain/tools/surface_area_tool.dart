import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/surface_area_measurement.dart';
import '../projective/absolute.dart';
import 'tool.dart';

/// Surface area: one tap on a solid gives the area of its whole
/// surface, as a `SurfaceAreaMeasurement` in one command (intent 017).
/// The inspector's switch makes it the lateral area.
///
/// The tap is read for a solid among everything under it, as the
/// Volume tool reads it. A tap on no solid is ignored, and so is one on
/// a solid whose whole surface is already shown; a solid whose
/// measurement was switched to lateral takes a second one, so both can
/// stand. Area on a solid still reads one face: that is the Area tool.
class SurfaceAreaTool implements ScopedTool {
  SurfaceAreaTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  /// The label offset a new surface area gets: a line under the
  /// volume's (`VolumeTool.belowTheName`), which is a line under the
  /// solid's name. All three hang from the middle of the solid.
  static const double belowTheVolume = 30;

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
      (o) =>
          o is SurfaceAreaMeasurement &&
          identical(o.solid, solid) &&
          !o.lateral,
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    return ToolCommitted(
      AddObjectCommand(
        SurfaceAreaMeasurement(
          id: newId(),
          solid: solid,
          attributes: const ObjectAttributes(labelDy: belowTheVolume),
        ),
      ),
    );
  }

  @override
  void reset() {
    // Stateless: every tap either commits or is ignored.
  }
}

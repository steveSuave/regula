import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/area_measurement.dart';
import '../construction/objects/face_area_measurement.dart';
import 'tool.dart';

/// One tap measures a region's area: the topmost in-threshold polygon or
/// circle (consulted from `hit`/`extraHits`, so a vertex point drawn over
/// the region can't shadow it) becomes an `AreaMeasurement` in one
/// `AddObjectCommand`. The tap never falls through to the point ladder —
/// this tool measures existing regions, it doesn't create points — and
/// any tap without a measurable region is ignored.
///
/// **In space** (intent 004, milestone 4) the tool is `ToolScope.space`,
/// so it is handed a polygon over points of space, which the active
/// plane's scope sees through, and a region of any plane; an
/// `AreaMeasurement` has one parent and builds nothing across sheets.
/// Failing a polygon or a circle, a tap inside a face of a solid
/// measures that face: a `FaceAreaMeasurement`. A polygon drawn on a
/// face is above it and wins. The same face twice is one measurement.
class AreaTool implements ScopedTool {
  AreaTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  bool get hasPartialInput => false;

  @override
  ToolResult onInput(ToolInput input) {
    final subject = input.hits
        .where((object) => object is GeoPolygon || object is GeoCircle)
        .firstOrNull;
    if (subject != null) {
      return ToolCommitted(
        AddObjectCommand(AreaMeasurement(id: newId(), subject: subject)),
      );
    }
    final solid = input.hits.whereType<GeoPolyhedron>().firstOrNull;
    final face = solid == null ? null : input.faceUnder?.call(solid);
    if (solid == null || face == null) {
      return ToolIgnored(input.hit == null ? null : ScopeRefusal.notAnArea);
    }
    if (input.objects.any(
      (o) =>
          o is FaceAreaMeasurement &&
          identical(o.solid, solid) &&
          o.face == face,
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    return ToolCommitted(
      AddObjectCommand(
        FaceAreaMeasurement(id: newId(), solid: solid, face: face),
      ),
    );
  }

  @override
  void reset() {
    // Stateless: every tap either commits or is ignored.
  }
}

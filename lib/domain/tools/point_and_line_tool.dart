import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import 'point_resolution.dart';
import 'tool.dart';

/// Builds the derived object from the collected point and line. Named
/// parameters match the `RelativeLine` constructors, so
/// `PerpendicularLine.new` / `ParallelLine.new` tear-offs slot in
/// directly (the extra optional `attributes` parameter doesn't hurt
/// assignability).
typedef PointAndLineBuilder = GeoObject Function({
  required String id,
  required GeoPoint through,
  required GeoLine reference,
});

/// Collects one point and one line — in either order — then builds one
/// object on them (perpendicular line, parallel line).
///
/// As a tool of the plane: a tap on an existing point fills the point
/// slot; empty canvas creates
/// a new free point there, like `PointTool`. A tap on a line fills the
/// line slot. Input for an already-filled slot is ignored, as are
/// circles. As in `MultiPointTool`, a new free point is held privately
/// until commit and grouped with the built object in one `MacroCommand`,
/// so the step is a single undo unit.
///
/// As a tool of space its point is made by the rule all of them share:
/// see [_takeInSpace].
class PointAndLineTool implements SpacePointPreview, ScopedTool {
  PointAndLineTool({
    required this.newId,
    required this.build,
    this.scope = ToolScope.plane,
  });

  /// [ToolScope.space] for the builders that need no plane: the parallel
  /// through a point, and the plane perpendicular to a line.
  @override
  final ToolScope scope;

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  final PointAndLineBuilder build;

  GeoPoint? _point;
  bool _pointIsNew = false;
  GeoLine? _line;

  /// Only a *new* free point gets a marker (it isn't in the construction
  /// yet); a consumed existing point or line is haloed instead.
  @override
  bool get hasPartialInput => _point != null || _line != null;

  @override
  List<Vec2> get previewPositions => [if (_pointIsNew) ?_point?.position];

  @override
  List<Vec3> get previewSpacePositions => spaceOnlyPositions([
    if (_point case final point?) (point: point, isNew: _pointIsNew),
  ]);

  @override
  List<String> get previewObjectIds => [
    if (!_pointIsNew) ?_point?.id,
    ?_line?.id,
  ];

  @override
  ToolResult onInput(ToolInput input) {
    if (scope == ToolScope.space) {
      final taken = _takeInSpace(input);
      if (taken != null) {
        return taken;
      }
      return _commitWhenFull();
    }
    switch (input.hit) {
      case final GeoPoint hit:
        if (_point != null) return const ToolIgnored();
        _point = hit;
        _pointIsNew = false;
      case final GeoLine hit:
        if (_line != null) return const ToolIgnored();
        _line = hit;
      case GeoCircle() ||
          GeoAngle() ||
          GeoPolygon() ||
          GeoMeasurement() ||
          GeoLocus() ||
          GeoPlane() ||
          GeoSolid() ||
          GeoText():
        return const ToolIgnored();
      case null:
        if (_point != null || !input.placed) return const ToolIgnored();
        _point = input.freePoint(id: newId());
        _pointIsNew = true;
    }

    return _commitWhenFull();
  }

  /// One tap for a tool of space (intent 032): null when it filled a
  /// slot, else what to answer.
  ///
  /// A point under the tap is the point, and a line is the line while
  /// there is none. Every other tap is a tap for the point and goes to
  /// [resolveSpacePoint], as for every tool of space: a sphere, a circle
  /// or a second line under it takes the point, and bare ground gives a
  /// free one.
  ToolResult? _takeInSpace(ToolInput input) {
    final hit = input.hit;
    if (hit is GeoPoint) {
      if (_point != null) return const ToolIgnored(ScopeRefusal.notUsable);
      _point = hit;
      _pointIsNew = false;
      return null;
    }
    if (hit is GeoLine && _line == null) {
      _line = hit;
      return null;
    }
    if (_point != null) {
      // The point is held and the tap found no line to go with it.
      return const ToolIgnored(ScopeRefusal.notUsable);
    }
    final made = resolveSpacePoint(input, newId);
    if (made.refusal case final refusal?) {
      return ToolRefused(refusal);
    }
    final resolved = made.resolved;
    if (resolved == null) return const ToolIgnored();
    _point = resolved.point;
    _pointIsNew = resolved.isNew;
    return null;
  }

  ToolResult _commitWhenFull() {
    final point = _point;
    final line = _line;
    if (point == null || line == null) {
      return const ToolAccepted();
    }

    final pointIsNew = _pointIsNew;
    reset();
    final derived = build(id: newId(), through: point, reference: line);
    return ToolCommitted(
      pointIsNew
          ? MacroCommand([AddObjectCommand(point), AddObjectCommand(derived)])
          : AddObjectCommand(derived),
    );
  }

  @override
  void reset() {
    _point = null;
    _pointIsNew = false;
    _line = null;
  }
}

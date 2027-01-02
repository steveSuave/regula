import '../commands/command.dart';
import '../commands/set_point_on_sphere_command.dart';
import '../construction/arc_hold.dart';
import '../construction/construction.dart';
import '../construction/objects/point_on_sphere.dart';
import '../math/vec3.dart';
import '../projective/space/sphere_parameter.dart';

/// One drag of a point glued to a sphere, over its surface (intent 022).
/// The surface sibling of `SpaceSlideSession`.
///
/// The canvas reads where the pointer is on the sphere
/// (`Sphere3.pointUnder`) and hands this session the place; the session
/// keeps of it the direction from the centre. The preview is a static
/// solve at each frame: space is real, so there is nothing to continue
/// through.
///
/// Preview frames set the parameter directly through
/// `Construction.setPointOnSphere` (the sanctioned drag-preview
/// carve-out); [end] rolls the preview back and returns the one
/// [SetPointOnSphereCommand] for the caller to execute, or null when the
/// point did not move; [cancel] rolls back.
class SphereSlideSession {
  SphereSlideSession._(this._construction, this.pointId, this._stored)
    : _parameter = _stored,
      _arcs = _construction.holdArcs();

  /// Null while [point] has no position to be grabbed at.
  static SphereSlideSession? start(
    Construction construction,
    PointOnSphere point,
  ) => point.spacePosition == null
      ? null
      : SphereSlideSession._(construction, point.id, point.parameter);

  final Construction _construction;

  /// The gesture's hold on great-circle arcs (intent 031), released
  /// before the preview is rolled back.
  final ArcHold _arcs;
  final String pointId;

  /// The parameter the document held, which [cancel] restores exactly.
  final SphereParameter _stored;

  SphereParameter _parameter;

  /// Whether a preview has written to the construction.
  bool _touched = false;

  /// Previews the point at the place of its sphere nearest [position]. A
  /// no-op once the point or its sphere is gone (an undo under the
  /// gesture), and for a place that names no direction.
  void update(Vec3 position) {
    final point = _point;
    if (point == null) {
      return;
    }
    final parameter = PointOnSphere.parameterNear(point.sphere, position);
    if (parameter == null || parameter == _parameter) {
      return;
    }
    _parameter = parameter;
    _touched = true;
    _construction.setPointOnSphere(pointId, parameter);
  }

  Command? end() {
    final to = _parameter;
    cancel();
    if (to == _stored) {
      return null;
    }
    return SetPointOnSphereCommand(pointId: pointId, from: _stored, to: to);
  }

  void cancel() {
    _arcs.release();
    if (_point != null && _touched) {
      _construction.setPointOnSphere(pointId, _stored);
    }
    _touched = false;
    _parameter = _stored;
  }

  PointOnSphere? get _point => switch (_construction.byId(pointId)) {
    final PointOnSphere point => point,
    _ => null,
  };
}

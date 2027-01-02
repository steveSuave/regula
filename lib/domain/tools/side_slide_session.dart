import '../commands/command.dart';
import '../commands/set_point_on_side_command.dart';
import '../construction/arc_hold.dart';
import '../construction/construction.dart';
import '../construction/objects/point_on_side.dart';
import '../projective/space/side_parameter.dart';

/// One drag of a point glued to the side of a cone or a cylinder, over
/// it (intent 030). The sibling of `SphereSlideSession`.
///
/// The canvas reads where the pointer is on the side
/// (`DiscSolidShape.sideUnder`) and hands this session the angle and the
/// share of the way up, either of which may be missing: the angle at a
/// cone's apex, where the point keeps the one it arrived with, and the
/// share on a cylinder seen along its axis.
///
/// Preview frames set the parameter directly through
/// `Construction.setPointOnSide` (the sanctioned drag-preview
/// carve-out); [end] rolls the preview back and returns the one
/// [SetPointOnSideCommand] for the caller to execute, or null when the
/// point did not move; [cancel] rolls back.
class SideSlideSession {
  SideSlideSession._(this._construction, this.pointId, this._stored)
    : _parameter = _stored,
      _arcs = _construction.holdArcs();

  /// Null while [point] has no position to be grabbed at.
  static SideSlideSession? start(
    Construction construction,
    PointOnSide point,
  ) => point.spacePosition == null
      ? null
      : SideSlideSession._(construction, point.id, point.parameter);

  final Construction _construction;

  /// The gesture's hold on great-circle arcs (intent 031), released
  /// before the preview is rolled back.
  final ArcHold _arcs;
  final String pointId;

  /// The parameter the document held, which [cancel] restores exactly.
  final SideParameter _stored;

  SideParameter _parameter;

  /// Whether a preview has written to the construction.
  bool _touched = false;

  /// Previews the point at [angle] and [along], keeping what is null. A
  /// no-op once the point or its solid is gone (an undo under the
  /// gesture), and for numbers that are not finite.
  void update({double? angle, double? along}) {
    if (_point == null) {
      return;
    }
    final toAngle = angle ?? _parameter.angle;
    final toAlong = along ?? _parameter.along;
    if (!toAngle.isFinite || !toAlong.isFinite) {
      return;
    }
    final parameter = SideParameter.normalized(toAngle, toAlong);
    if (parameter == _parameter) {
      return;
    }
    _parameter = parameter;
    _touched = true;
    _construction.setPointOnSide(pointId, parameter);
  }

  Command? end() {
    final to = _parameter;
    cancel();
    if (to == _stored) {
      return null;
    }
    return SetPointOnSideCommand(pointId: pointId, from: _stored, to: to);
  }

  void cancel() {
    _arcs.release();
    if (_point != null && _touched) {
      _construction.setPointOnSide(pointId, _stored);
    }
    _touched = false;
    _parameter = _stored;
  }

  PointOnSide? get _point => switch (_construction.byId(pointId)) {
    final PointOnSide point => point,
    _ => null,
  };
}

import '../construction/construction.dart';
import '../projective/space/sphere_parameter.dart';
import 'command.dart';

/// Moves a point glued to a sphere (`PointOnSphere`) over it, by setting
/// where on the sphere it is (intent 022).
///
/// One drag emits exactly one of these, with the gesture's start ([from])
/// and end ([to]) as they are stored, so the command replays in either
/// direction to the bit. There are no branch changes to carry, as a
/// slide along a curve of the plane has: space is real and nothing
/// downstream is continued.
class SetPointOnSphereCommand implements Command {
  SetPointOnSphereCommand({
    required this.pointId,
    required this.from,
    required this.to,
  });

  final String pointId;
  final SphereParameter from;
  final SphereParameter to;

  @override
  void apply(Construction construction) =>
      construction.setPointOnSphere(pointId, to);

  @override
  void undo(Construction construction) =>
      construction.setPointOnSphere(pointId, from);
}

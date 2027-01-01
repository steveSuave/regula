import '../construction/construction.dart';
import '../projective/space/side_parameter.dart';
import 'command.dart';

/// Moves a point glued to the side of a cone or a cylinder
/// (`PointOnSide`) over it, by setting where on the side it is (intent
/// 030).
///
/// One drag emits exactly one of these, with the gesture's start ([from])
/// and end ([to]) as they are stored, so the command replays in either
/// direction to the bit.
class SetPointOnSideCommand implements Command {
  SetPointOnSideCommand({
    required this.pointId,
    required this.from,
    required this.to,
  });

  final String pointId;
  final SideParameter from;
  final SideParameter to;

  @override
  void apply(Construction construction) =>
      construction.setPointOnSide(pointId, to);

  @override
  void undo(Construction construction) =>
      construction.setPointOnSide(pointId, from);
}

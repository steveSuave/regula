import '../construction/construction.dart';
import 'command.dart';

/// Makes a great-circle arc the longer of its two, or the shorter again
/// (intent 031): the inspector's switch, as one undoable step.
///
/// [from] is recorded, not assumed to be the opposite of [to], so the
/// command is honest when it changes nothing.
class SetArcWayCommand implements Command {
  SetArcWayCommand({required this.arcId, required this.from, required this.to});

  final String arcId;
  final bool from;
  final bool to;

  @override
  void apply(Construction construction) =>
      construction.setArcWay(arcId, long: to);

  @override
  void undo(Construction construction) =>
      construction.setArcWay(arcId, long: from);
}

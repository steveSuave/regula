import '../construction/construction.dart';
import 'command.dart';

/// Makes a surface area measurement read the lateral area, or the whole
/// surface again (intent 017): the inspector's switch, as one undoable
/// step.
///
/// [from] is recorded, not assumed to be the opposite of [to], so the
/// command is honest when it changes nothing.
class SetSurfacePartCommand implements Command {
  SetSurfacePartCommand({
    required this.measurementId,
    required this.from,
    required this.to,
  });

  final String measurementId;
  final bool from;
  final bool to;

  @override
  void apply(Construction construction) =>
      construction.setSurfacePart(measurementId, lateral: to);

  @override
  void undo(Construction construction) =>
      construction.setSurfacePart(measurementId, lateral: from);
}

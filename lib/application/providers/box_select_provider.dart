import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'construction_provider.dart';
import 'space_view_provider.dart';
import 'tool_provider.dart';

part 'box_select_provider.g.dart';

/// Whether the next one-pointer drag in the space view draws a selection
/// box instead of turning the figure (intent 018).
///
/// For one box: the canvas switches it off when the box is finished. A
/// lasting mode would leave the user with a figure that no longer turns.
/// It also goes off with the space view, with a tool, and with the
/// document, because in none of those does the button that shows it mean
/// anything any more.
///
/// Session state, never saved.
@Riverpod(keepAlive: true, name: 'boxSelectProvider')
class BoxSelectNotifier extends _$BoxSelectNotifier {
  @override
  bool build() {
    ref.listen(spaceViewProvider, (_, on) {
      if (!on) {
        off();
      }
    });
    ref.listen(toolProvider.select((ActiveToolState s) => s.tool), (_, tool) {
      if (tool != null) {
        off();
      }
    });
    ref.listen(
      constructionProvider.select((ConstructionState s) => s.construction),
      (_, _) => off(),
    );
    return false;
  }

  /// The button: on, putting an active tool away, since a box selects
  /// and a tool owns the canvas; or off again.
  void toggle() {
    if (state) {
      off();
      return;
    }
    ref.read(toolProvider.notifier).deactivate();
    state = true;
  }

  void off() => state = false;
}

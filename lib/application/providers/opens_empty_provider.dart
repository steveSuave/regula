import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'opens_empty_provider.g.dart';

/// Whether the tab started on an empty sheet, and so is owed the opening
/// view. The view is centred on the canvas, which has no size until the
/// first frame, so `restoreDocument` leaves this for the screen to take.
/// False where nothing restored anything: a container made by a test opens
/// at the bare default, one pixel per unit from the corner.
/// DECISIONS §"An empty sheet opens on the origin, in ones".
@Riverpod(keepAlive: true, name: 'opensEmptyProvider')
class OpensEmptyNotifier extends _$OpensEmptyNotifier {
  @override
  bool build() => false;

  void mark() => state = true;

  /// Hands the note over, once.
  bool take() {
    final owed = state;
    state = false;
    return owed;
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../persistence/link_arrival.dart';

part 'arriving_link_provider.g.dart';

/// The payload of a link that has reached the tab and is waiting for the
/// editor to open it, or null. A second link replaces a first that nobody
/// has taken yet.
@Riverpod(keepAlive: true, name: 'arrivingLinkProvider')
class ArrivingLinkNotifier extends _$ArrivingLinkNotifier {
  @override
  String? build() => null;

  void arrive(String payload) => state = payload;

  /// Hands the payload over, once.
  String? take() {
    final payload = state;
    state = null;
    return payload;
  }
}

/// The address a link is made from. Null off the web, where there is no
/// File > Copy link.
@Riverpod(keepAlive: true, name: 'pageAddressProvider')
Uri? pageAddressOf(Ref ref) => pageAddress();

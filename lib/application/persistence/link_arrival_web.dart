/// The web arm of `link_arrival.dart`.
///
/// Flutter keeps two history entries of its own, and takes a third for a
/// route the user asks for: it remembers the fragment as the route's name,
/// writes it back into the address at the next Back, and pushes a route
/// this app does not have. So a link never reaches it: the listener here
/// stops the event. It can because it is registered first, before the
/// Flutter binding exists. Being a capturing listener would not do it, since
/// browsers call the window's own in the order they were added.
///
/// The entry the browser made for the pasted link cannot be deleted, only
/// emptied and stepped back from. It is marked, because Flutter would take
/// it for a route again when the user goes Forward onto it.
library;

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'document_link.dart';

const _spent = 'regula.spent';

Uri? pageAddress() => Uri.parse(web.window.location.href).removeFragment();

void listenForLinks(void Function(String payload) onPayload) {
  final location = web.window.location;
  final history = web.window.history;

  String? payload() {
    final hash = location.hash;
    return hash.isEmpty ? null : linkPayload(hash.substring(1));
  }

  String plainAddress() => '${location.pathname}${location.search}';

  final first = payload();
  if (first != null) {
    history.replaceState(history.state, '', plainAddress());
    onPayload(first);
  }

  // Set while the step back from a spent entry is on its way: Flutter would
  // read its own entry coming back as a route to push.
  var steppingBack = false;
  web.window.addEventListener(
    'popstate',
    ((web.PopStateEvent event) {
      if (steppingBack) {
        steppingBack = false;
        event.stopImmediatePropagation();
        return;
      }
      final arrived = payload();
      if (arrived == null && !_isSpent(event.state)) {
        return;
      }
      event.stopImmediatePropagation();
      if (arrived != null) {
        history.replaceState(_spent.toJS, '', plainAddress());
      }
      steppingBack = true;
      history.back();
      if (arrived != null) {
        onPayload(arrived);
      }
    }).toJS,
  );
}

bool _isSpent(JSAny? state) =>
    state.isA<JSString>() && (state! as JSString).toDart == _spent;

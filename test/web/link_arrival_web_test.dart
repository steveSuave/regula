@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/link_arrival.dart';
import 'package:web/web.dart' as web;

/// Intent 012: a pasted link is taken before anyone else hears of it.
void main() {
  test('a pasted link arrives, and leaves no payload behind', () async {
    final location = web.window.location;
    final before = location.href;
    final arrived = <String>[];
    var othersHeard = 0;
    // First, as `main()` has it: order is what keeps the others out.
    listenForLinks(arrived.add);
    final others = ((web.Event _) => othersHeard++).toJS;
    web.window.addEventListener('popstate', others);
    addTearDown(() => web.window.removeEventListener('popstate', others));

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 300));

    location.hash = 'c=abc';
    await settle();
    expect(arrived, ['abc']);
    expect(location.href, before);

    // Forward onto the emptied entry: stepped back from, and not a link.
    web.window.history.forward();
    await settle();
    expect(arrived, ['abc']);
    expect(location.href, before);
    expect(othersHeard, 0);
    expect(pageAddress().toString(), before.split('#').first);
  });
}

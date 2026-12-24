@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/document_store.dart';
import 'package:web/web.dart' as web;

/// Intent 012: the seam. Only a browser can say that the conditional import
/// reached the real `sessionStorage`; the VM's arm keeps nothing and passes
/// every other test.
void main() {
  final session = web.window.sessionStorage;
  final store = platformDocumentStore();

  void empty() {
    session.clear();
  }

  setUp(empty);
  tearDown(empty);

  test('writes, reads and clears the tab\'s own slot', () {
    expect(store.read(), isNull);
    store.write('one');
    store.write('two');
    expect(store.read(), 'two');
    expect(session.getItem('regula.document'), 'two');
    store.clear();
    expect(store.read(), isNull);
  });

  test('set aside, a copy survives the next write', () {
    store.write('bad');
    store.setAside();
    expect(store.read(), isNull);
    store.write('good');
    expect(session.getItem('regula.document.rejected'), 'bad');
    expect(store.read(), 'good');
  });

  test('a write the browser refuses throws', () {
    // Past every browser's quota, which is about five million characters.
    expect(() => store.write('x' * 20000000), throwsA(anything));
  });

  test('leaving the page calls back', () {
    var left = 0;
    onPageLeft(() => left++);
    web.window.dispatchEvent(web.Event('pagehide'));
    expect(left, 1);
  });
}

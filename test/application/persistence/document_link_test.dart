import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/deflate.dart';
import 'package:regula/application/persistence/document_link.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';

void main() {
  final page = Uri.parse('https://example.test/regula/');

  Future<String> payloadOf(Object? json) async => base64Url
      .encode(await deflateRaw(utf8.encode(jsonEncode(json))))
      .replaceAll('=', '');

  final fixtures = [
    for (final directory in ['test/fixtures', 'test/space_fixtures'])
      ...Directory(directory)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.rgl') || f.path.endsWith('.json')),
  ];

  for (final file in fixtures) {
    test('${file.path} goes through a link and back', () async {
      final original = decodeDocument(
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      );
      final document = encodeDocument(
        original.construction,
        viewport: original.viewport,
        settings: original.settings,
      );
      final link = (await encodeDocumentLink(document, page: page))!;
      expect(link, startsWith('https://example.test/regula/#c='));
      // Nothing in it that an address, or a client looking for the end of
      // one, would escape or stop at.
      expect(link.split('#c=').last, matches(RegExp(r'^[A-Za-z0-9_-]+$')));

      final decoded = await decodeLinkPayload(
        linkPayload(Uri.parse(link).fragment)!,
      );
      expect(
        encodeDocument(
          decoded.construction,
          viewport: decoded.viewport,
          settings: decoded.settings,
        ),
        document,
      );
    });
  }

  test('only a marked fragment is a construction\'s', () {
    expect(linkPayload('c=abc'), 'abc');
    expect(linkPayload('/settings'), isNull);
    expect(linkPayload(''), isNull);
  });

  test('a construction too large for a link gives none', () async {
    final construction = Construction();
    for (var i = 0; i < 2000; i++) {
      construction.add(
        FreePoint(id: 'p$i', position: Vec2(i * 1.2345678, i * i / 7)),
      );
    }
    final document = encodeDocument(
      construction,
      viewport: const ViewportState(),
    );
    expect(await encodeDocumentLink(document, page: page), isNull);
  });

  test('anything wrong with a payload is a FormatException', () async {
    final whole = await payloadOf(
      encodeDocument(Construction(), viewport: const ViewportState()),
    );
    for (final payload in [
      '',
      '!!!',
      'abc',
      whole.substring(0, whole.length ~/ 2),
      await payloadOf([1, 2]),
      await payloadOf({'version': 999}),
      'A' * (maxLinkLength + 1),
    ]) {
      await expectLater(decodeLinkPayload(payload), throwsFormatException);
    }
  });
}

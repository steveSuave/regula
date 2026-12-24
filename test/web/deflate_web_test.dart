@TestOn('browser')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/deflate.dart';
import 'package:regula/application/persistence/document_link.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';

import '../deflate_vector.dart';

/// Intent 012: the browser's compressor, held to the vector the VM's is
/// held to, so that a link made on one is read by the other.
void main() {
  test('reads the fixed vector, and its own output', () async {
    expect(
      utf8.decode(await inflateRaw(base64Url.decode(deflatedVector))),
      vectorText,
    );
    final deflated = await deflateRaw(utf8.encode(vectorText));
    expect(utf8.decode(await inflateRaw(deflated)), vectorText);
  });

  test('garbage, and a stream cut short, are format errors', () async {
    for (final bytes in [
      Uint8List.fromList([255, 255, 255, 255]),
      base64Url.decode(deflatedVector).sublist(0, 6),
    ]) {
      await expectLater(inflateRaw(bytes), throwsFormatException);
    }
  });

  test('a construction goes through a link and back', () async {
    final document = encodeDocument(
      Construction()..add(FreePoint(id: 'a', position: const Vec2(1, 2))),
      viewport: const ViewportState(scale: 2),
    );
    final link = await encodeDocumentLink(
      document,
      page: Uri.parse('https://example.test/regula/'),
    );
    final decoded = await decodeLinkPayload(
      linkPayload(Uri.parse(link!).fragment)!,
    );
    expect(
      encodeDocument(decoded.construction, viewport: decoded.viewport),
      document,
    );
  });
}

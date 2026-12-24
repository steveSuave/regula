import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/deflate.dart';

import '../../deflate_vector.dart';

void main() {
  test('reads the fixed vector, and its own output', () async {
    expect(
      utf8.decode(await inflateRaw(base64Url.decode(deflatedVector))),
      vectorText,
    );
    final deflated = await deflateRaw(utf8.encode(vectorText));
    expect(utf8.decode(await inflateRaw(deflated)), vectorText);
  });

  test('garbage is a format error', () async {
    await expectLater(
      inflateRaw(Uint8List.fromList([255, 255, 255, 255])),
      throwsFormatException,
    );
  });
}

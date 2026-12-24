import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/stored_document.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/math/vec2.dart';

void main() {
  const settings = DocumentSettings(showAxes: true, snapToGrid: true);
  const viewport = ViewportState(
    pan: Vec2(3, -4),
    scale: 1.5,
    rotation: 0.25,
    tilt: 0.96,
    panZ: 7,
  );

  final fixtures = [
    for (final directory in ['test/fixtures', 'test/space_fixtures'])
      ...Directory(directory)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.rgl') || f.path.endsWith('.json')),
  ];

  test('there are fixtures of both kinds', () {
    expect(fixtures.length, greaterThan(15));
  });

  for (final file in fixtures) {
    test('${file.path} comes back as it was stored', () {
      final decoded = decodeDocument(
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      );
      final text = encodeStoredDocument(
        decoded.construction,
        viewport: viewport,
        settings: settings,
        inSpace: true,
      );
      final read = readStoredDocument(text) as StoredDocument;

      expect(read.viewport, viewport);
      expect(read.inSpace, isTrue);
      expect(read.decoded.settings, settings);
      expect(
        encodeStoredDocument(
          read.decoded.construction,
          viewport: read.viewport,
          settings: read.decoded.settings,
          inSpace: read.inSpace,
        ),
        text,
      );
    });
  }

  Map<String, dynamic> stored() => jsonDecode(
    encodeStoredDocument(
      Construction(),
      viewport: viewport,
      settings: settings,
      inSpace: true,
    ),
  ) as Map<String, dynamic>;

  group('a view that is missing or malformed reads as planar', () {
    for (final (name, view) in <(String, Object?)>[
      ('missing', null),
      ('not a map', 3),
      ('not in space, but tilted', {'space': false, 'tilt': 1, 'panZ': 2}),
      ('no tilt', {'space': true, 'panZ': 2}),
      ('tilt of text', {'space': true, 'tilt': 'x', 'panZ': 2}),
      ('past the end', {'space': true, 'tilt': math.pi + 1, 'panZ': 2}),
    ]) {
      test(name, () {
        final json = stored()..['view'] = view;
        final read = readStoredDocument(jsonEncode(json)) as StoredDocument;
        expect(read.inSpace, isFalse);
        expect(read.viewport.tilt, 0);
        expect(read.viewport.panZ, 0);
        expect(read.viewport.pan, viewport.pan);
      });
    }
  });

  group('what cannot be read is a reason, never a throw', () {
    final whole = jsonEncode(stored());
    final future = stored();
    (future['document'] as Map<String, dynamic>)['version'] = 999;
    final broken = stored();
    (broken['document'] as Map<String, dynamic>)['objects'] = [
      {'type': 'noSuchThing', 'id': 'a'},
    ];
    for (final (name, text) in [
      ('empty', ''),
      ('truncated', whole.substring(0, whole.length ~/ 2)),
      ('a list', '[]'),
      ('a bare document', jsonEncode(stored()['document'])),
      ('another wrapper', jsonEncode(stored()..['regula'] = 2)),
      ('a version from the future', jsonEncode(future)),
      ('an unknown object', jsonEncode(broken)),
    ]) {
      test(name, () {
        final read = readStoredDocument(text) as UnreadableDocument;
        expect(read.text, text);
        expect(read.reason, isNotEmpty);
      });
    }
  });
}

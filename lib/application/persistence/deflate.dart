/// Raw deflate, with what each platform already has (intent 012): the
/// browser's `CompressionStream`, `dart:io`'s zlib elsewhere. Each reads
/// what the other writes, and one fixed vector is checked on both sides
/// (`deflate_test.dart`, `test/web/deflate_web_test.dart`).
///
/// A **conditional import, never a runtime check**, as
/// `event_loop_yield.dart` explains.
library;

import 'dart:typed_data';

import 'deflate_io.dart'
    if (dart.library.js_interop) 'deflate_web.dart'
    as platform;

Future<Uint8List> deflateRaw(Uint8List bytes) => platform.deflateRaw(bytes);

/// Throws [FormatException] when [bytes] is not a raw deflate stream. One
/// that was cut short throws in a browser and gives its beginning elsewhere,
/// so what comes out still has to be checked.
Future<Uint8List> inflateRaw(Uint8List bytes) => platform.inflateRaw(bytes);

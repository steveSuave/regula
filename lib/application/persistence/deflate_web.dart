/// The web arm of `deflate.dart`.
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<Uint8List> deflateRaw(Uint8List bytes) {
  final stream = web.CompressionStream('deflate-raw');
  return _through(bytes, stream.readable, stream.writable);
}

Future<Uint8List> inflateRaw(Uint8List bytes) async {
  final stream = web.DecompressionStream('deflate-raw');
  try {
    return await _through(bytes, stream.readable, stream.writable);
  } on Object {
    throw const FormatException('Not a deflate stream');
  }
}

Future<Uint8List> _through(
  Uint8List bytes,
  web.ReadableStream readable,
  web.WritableStream writable,
) async {
  final piped = web.Response(
    web.Blob([bytes.toJS].toJS).stream().pipeThrough(
      web.ReadableWritablePair(readable: readable, writable: writable),
    ),
  );
  final buffer = await piped.arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

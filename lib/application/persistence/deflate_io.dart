/// The arm of `deflate.dart` for every platform but the web.
library;

import 'dart:io';
import 'dart:typed_data';

final _codec = ZLibCodec(raw: true, level: 9);

Future<Uint8List> deflateRaw(Uint8List bytes) async =>
    Uint8List.fromList(_codec.encode(bytes));

Future<Uint8List> inflateRaw(Uint8List bytes) async =>
    Uint8List.fromList(_codec.decode(bytes));

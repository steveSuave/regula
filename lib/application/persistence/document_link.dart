/// A construction as a link (intent 012, stage 2): the document File > Save
/// would write, deflated, in the fragment of the app's own address.
/// DECISIONS §"A link is a file in the fragment".
library;

import 'dart:convert';

import 'construction_codec.dart';
import 'deflate.dart';

/// The longest address that is made, and the longest payload that is read.
/// Browsers take more, but chat and mail clients start cutting addresses
/// off, and a link that breaks on the way is worse than none. Reading has a
/// limit because a small payload can inflate to a very large one.
const int maxLinkLength = 8000;

/// What marks a fragment as a construction.
const String linkMarker = 'c=';

/// The payload of [fragment] (without its `#`), or null when it is not a
/// construction's.
String? linkPayload(String fragment) => fragment.startsWith(linkMarker)
    ? fragment.substring(linkMarker.length)
    : null;

/// The link to [document], as `encodeDocument` gives it, at the address
/// [page]; or null when it would be longer than [maxLinkLength].
Future<String?> encodeDocumentLink(
  Map<String, dynamic> document, {
  required Uri page,
}) async {
  final deflated = await deflateRaw(utf8.encode(jsonEncode(document)));
  // Unpadded: some clients end a link at the first `=` they do not expect.
  final payload = base64Url.encode(deflated).replaceAll('=', '');
  final link = '${page.removeFragment()}#$linkMarker$payload';
  return link.length > maxLinkLength ? null : link;
}

/// Reads a payload back, as a file from a stranger is read: throws
/// [FormatException], and nothing else, for anything wrong with it.
Future<DecodedDocument> decodeLinkPayload(String payload) async {
  if (payload.length > maxLinkLength) {
    throw const FormatException('The link is too long');
  }
  final Object? json;
  try {
    final deflated = base64Url.decode(base64Url.normalize(payload));
    json = jsonDecode(utf8.decode(await inflateRaw(deflated)));
  } on FormatException {
    // The decoders' own messages are about offsets and bytes.
    throw const FormatException(
      'The link is damaged or incomplete. It may have been cut off on the '
      'way.',
    );
  }
  if (json is! Map<String, dynamic>) {
    throw const FormatException('The link does not hold a construction');
  }
  return decodeDocument(json);
}

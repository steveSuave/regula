/// The text a tab keeps of its document (intent 012): what the codec
/// writes, plus the camera a file deliberately leaves out.
library;

import 'dart:convert';
import 'dart:math' as math;

import '../../domain/construction/construction.dart';
import '../providers/document_settings_provider.dart';
import '../providers/viewport_provider.dart';
import 'construction_codec.dart';

/// The shape of the wrapper, and only that: the document inside carries its
/// own `version` and migrates by it.
const int _wrapperVersion = 1;

String encodeStoredDocument(
  Construction construction, {
  required ViewportState viewport,
  required DocumentSettings settings,
  required bool inSpace,
}) => jsonEncode({
  'regula': _wrapperVersion,
  'document': encodeDocument(
    construction,
    viewport: viewport,
    settings: settings,
  ),
  'view': {'space': inSpace, 'tilt': viewport.tilt, 'panZ': viewport.panZ},
});

/// What reading a stored text gave.
sealed class StoredDocumentRead {
  const StoredDocumentRead();
}

class StoredDocument extends StoredDocumentRead {
  const StoredDocument({
    required this.decoded,
    required this.viewport,
    required this.inSpace,
  });

  final DecodedDocument decoded;

  /// The document's viewport with the camera put back on it.
  final ViewportState viewport;

  final bool inSpace;
}

class UnreadableDocument extends StoredDocumentRead {
  const UnreadableDocument(this.text, this.reason);

  /// The stored text as it was found, for the user to download.
  final String text;

  final String reason;
}

/// Reads [text] back. Never throws: this runs before the first frame, where
/// anything that escaped would be an app that does not start, at this load
/// and at every refresh after it.
StoredDocumentRead readStoredDocument(String text) {
  try {
    final json = jsonDecode(text);
    if (json case {
      'regula': _wrapperVersion,
      'document': final Map<String, dynamic> document,
    }) {
      final decoded = decodeDocument(document);
      final view = _readView(json['view']);
      return StoredDocument(
        decoded: decoded,
        viewport: ViewportState(
          pan: decoded.viewport.pan,
          scale: decoded.viewport.scale,
          rotation: decoded.viewport.rotation,
          tilt: view.tilt,
          panZ: view.panZ,
        ),
        inSpace: view.inSpace,
      );
    }
    return UnreadableDocument(text, 'Not a stored construction');
  } on FormatException catch (error) {
    return UnreadableDocument(text, error.message);
  } on Object catch (error) {
    return UnreadableDocument(text, '$error');
  }
}

/// The camera, or the planar view for anything that is not one. Off always
/// means tilt 0, so a camera is taken whole or not at all.
({bool inSpace, double tilt, double panZ}) _readView(Object? json) {
  if (json case {'space': true, 'tilt': final num tilt, 'panZ': final num panZ}
      when tilt >= 0 && tilt <= math.pi && panZ.isFinite) {
    return (inSpace: true, tilt: tilt.toDouble(), panZ: panZ.toDouble());
  }
  return (inSpace: false, tilt: 0, panZ: 0);
}

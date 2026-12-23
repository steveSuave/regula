import '../commands/change_attributes_command.dart';
import '../commands/command.dart';
import '../construction/construction.dart';
import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';

/// What a style gesture does to one object's attributes. The object is
/// passed because the same setting is stored differently by kind (see
/// `withFill` in `style_traits.dart`).
typedef AttributeChange = ObjectAttributes Function(
  GeoObject object,
  ObjectAttributes attributes,
);

/// One style gesture — a slider being slid, a colour being picked — over
/// a set of objects: the attribute sibling of `DragSession` (intent 008).
///
/// Preview frames write the attributes directly, the sanctioned
/// drag-preview exception, and [end] rolls the preview back and returns
/// the gesture's one command. [cancel] rolls back and returns nothing.
class AttributeSession {
  AttributeSession(this.construction, Iterable<String> ids)
    : _original = {
        for (final id in ids)
          if (construction.byId(id) case final GeoObject object)
            id: object.attributes,
      };

  final Construction construction;
  final Map<String, ObjectAttributes> _original;

  /// Previews [change], applied to the attributes each object had when
  /// the gesture began — not to the last frame's.
  void update(AttributeChange change) {
    _original.forEach((id, original) {
      final object = construction.byId(id);
      if (object == null) {
        return;
      }
      final next = change(object, original);
      if (next != object.attributes) {
        construction.setAttributes(id, next);
      }
    });
  }

  /// Rolls the preview back and returns the gesture's command, or null
  /// when it ended where it began.
  Command? end() {
    final changed = {
      for (final MapEntry(key: id, value: original) in _original.entries)
        if (construction.byId(id) case final GeoObject object
            when object.attributes != original)
          id: object.attributes,
    };
    cancel();
    return changed.isEmpty ? null : ChangeAttributesCommand(changed);
  }

  /// Rolls the preview back. Objects that have since left the
  /// construction are skipped.
  void cancel() => update((_, original) => original);
}

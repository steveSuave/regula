import '../commands/change_attributes_command.dart';
import '../construction/geo_object.dart';
import '../construction/style_traits.dart';
import 'tool.dart';

/// Gives the style of one object to others, a tap each (intent 008).
///
/// It carries the style as it was when the tool was made, not the object:
/// a source since restyled or deleted changes nothing. It takes whatever
/// is tapped, on any plane or none, so its scope is space. Each tap that
/// changes something is one command, and a tap on an object that already
/// looks so is none.
class CopyStyleTool implements ScopedTool {
  CopyStyleTool(GeoObject source) : style = ObjectStyle.of(source);

  final ObjectStyle style;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  bool get hasPartialInput => false;

  @override
  ToolResult onInput(ToolInput input) {
    final hit = input.hit;
    if (hit == null) {
      return const ToolIgnored();
    }
    final styled = style.appliedTo(hit);
    return styled == hit.attributes
        ? const ToolIgnored()
        : ToolCommitted(ChangeAttributesCommand({hit.id: styled}));
  }

  @override
  void reset() {
    // Every tap stands alone, and the style is what the tool is.
  }
}

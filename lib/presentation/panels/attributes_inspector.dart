import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/attribute_session_provider.dart';
import '../../application/providers/command_stack_provider.dart';
import '../../application/providers/construction_provider.dart';
import '../../application/providers/selection_provider.dart';
import '../../application/providers/tool_provider.dart';
import '../../domain/commands/change_attributes_command.dart';
import '../../domain/commands/command.dart';
import '../../domain/commands/macro_command.dart';
import '../../domain/commands/set_arc_way_command.dart';
import '../../domain/commands/set_surface_part_command.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/construction/object_attributes.dart';
import '../../domain/construction/object_naming.dart';
import '../../domain/construction/objects/expression_text.dart';
import '../../domain/construction/objects/geo_sphere.dart';
import '../../domain/construction/objects/great_circle_arc.dart';
import '../../domain/construction/objects/line_through_two_points.dart';
import '../../domain/construction/objects/segment.dart';
import '../../domain/construction/objects/surface_area_measurement.dart';
import '../../domain/construction/style_traits.dart';
import '../../domain/tools/copy_style_tool.dart';
import '../canvas/measure_format.dart';
import 'color_section.dart';
import 'object_kind_label.dart';
import 'style_slider.dart';

/// Side panel showing the current selection's attributes.
///
/// Shown and hidden by its own app-bar button, like the object tree —
/// *not* by the selection. It used to appear the moment anything was
/// picked, which meant a tap on the canvas resized the canvas under the
/// pointer. With an empty selection it says what to do instead of
/// collapsing: a panel the user opened and that then vanished reads as
/// broken.
///
/// A single selected object gets its kind as the header plus editable
/// fields (name, visibility, label visibility, color, width). A
/// multi-selection shows the count, the same controls applied to the
/// whole selection (a dash or no highlight means the values are mixed;
/// a tap sets everything), and a read-only list of what's in it. Width
/// is two controls — stroke width for line-like kinds, point size for
/// points — each shown only when the selection contains that kind and
/// applied only to it.
///
/// Hiding a selected object does not deselect it: hidden objects can't
/// be hit on the canvas, so staying in the inspector is the way back to
/// un-hiding until the object tree panel lands.
///
/// Every edit is one [ChangeAttributesCommand] on the shared stack, so
/// attribute changes undo exactly like geometry changes. Sizes, fill and
/// counts are sliders ([StyleSlider]), whose whole slide is one command;
/// the extent, a mode, stays buttons. Deletion is
/// deliberately *not* here (Phase 41): it isn't styling, and compact
/// mode hid the old button behind the palette icon — the app-bar
/// delete button and the Del/Backspace shortcut are the delete paths.
class AttributesInspector extends ConsumerWidget {
  const AttributesInspector({super.key, this.fadeWhileStyling = false});

  /// Whether everything but the control being dragged fades out during a
  /// style gesture. On for the phone's drawer, which covers the figure
  /// the user is trying to watch; its host clears the scrim and the
  /// drawer's own surface by the same signal.
  final bool fadeWhileStyling;

  static const double panelWidth = 280;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIds = ref.watch(selectionProvider);
    // Watched (not read) so undo/redo of attribute edits refreshes the
    // fields — the revision bumps on every construction change.
    final construction = ref.watch(constructionProvider).construction;
    // The selection prunes deleted ids by *listening*, which can lag this
    // build by a frame — byId's null filters casualties out meanwhile.
    final objects = [
      for (final id in selectedIds)
        if (construction.byId(id) case final GeoObject object) object,
    ];
    if (objects.isEmpty) {
      // The panel is opened by its app-bar button now, not by the
      // selection, so an empty selection has to say what to do rather
      // than collapse to nothing — the object tree's behaviour, and for
      // its reason: a panel the user opened and that then vanished
      // reads as broken.
      return SizedBox(
        width: panelWidth,
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Select an object to style it.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final single = objects.length == 1 ? objects.first : null;
    // Width means different things per kind, so the two selectors each
    // target their own slice of the selection.
    final points = [
      for (final object in objects)
        if (object is GeoPoint) object,
    ];
    final strokes = objects.where(hasStroke).toList();
    final dashables = objects.where(hasDash).toList();
    final angles = [
      for (final object in objects)
        if (object is GeoAngle) object,
    ];
    final fillables = objects.where(hasFill).toList();
    // The kinds with a measurable value (Phase 35): segment lengths and
    // angle degrees.
    final measurables = [
      for (final object in objects)
        if (object is Segment || object is GeoAngle) object,
    ];
    // The kinds whose label renders a numeric value (Phase 72): the
    // measurables, measurements (whose value is the object itself), and
    // texts with `{…}` slots — the decimals row targets all of them. A
    // literal-only text is excluded: the row would be a silent no-op.
    final valued = [
      for (final object in objects)
        if (object is Segment ||
            object is GeoAngle ||
            object is GeoMeasurement ||
            (object is ExpressionText && object.hasExpressions))
          object,
    ];
    // The kinds that carry equal-mark ticks (Phase 51): segments only —
    // the classic congruence notation at the midpoint.
    final tickables = [
      for (final object in objects)
        if (object is Segment) object,
    ];
    // A text never composes `name = content` (its content is the whole
    // on-canvas presence — see labelText), so the show-label toggle
    // would be a silent no-op on a text-only selection.
    final labelables = [
      for (final object in objects)
        if (object is! GeoText) object,
    ];
    // The kinds the lineClip modes apply to (Phase 44): lines and rays.
    // Segments are already their own clip and ignore the attribute.
    final clippables = [
      for (final object in objects)
        if (object is GeoLine && object is! Segment) object,
    ];
    // Mode 1 clips to the defining pair, which only a LineThroughTwoPoints
    // has on its carrier — the segment is offered only when one is here.
    final hasDefiningPair = clippables.any((o) => o is LineThroughTwoPoints);
    return SizedBox(
      width: panelWidth,
      child: Row(
        children: [
          if (!fadeWhileStyling) const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: _faded(context, ref, [
                Text(
                  single != null
                      ? (single.attributes.name.isEmpty
                            ? objectKindLabel(single)
                            : '${single.attributes.name} — '
                                  '${objectKindLabel(single)}')
                      : '${objects.length} selected',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                if (single != null) ...[
                  _NameField(
                    // Keyed by id *and* name: an external change (undo,
                    // selecting another object) swaps the field out for a
                    // fresh one; the user's own typing changes neither.
                    key: ValueKey((single.id, single.attributes.name)),
                    initialName: single.attributes.name,
                    onCommit: (text) => _renameTo(ref, single.id, text),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.format_paint_outlined, size: 18),
                    label: const Text('Copy style'),
                    onPressed: () {
                      ref
                          .read(toolProvider.notifier)
                          .activate(CopyStyleTool(single));
                      // The objects to tap are behind the phone's drawer.
                      Scaffold.maybeOf(context)?.closeEndDrawer();
                    },
                  ),
                ],
                _AttributeToggle(
                  label: 'Visible',
                  values: [
                    for (final object in objects) object.attributes.visible,
                  ],
                  onChanged: (value) => _setForAll(
                    ref,
                    objects,
                    (attributes) => attributes.copyWith(visible: value),
                  ),
                ),
                if (labelables.isNotEmpty)
                  _AttributeToggle(
                    label: 'Show label',
                    values: [
                      for (final object in labelables)
                        object.attributes.labelVisible,
                    ],
                    onChanged: (value) => _setForAll(
                      ref,
                      labelables,
                      (attributes) => attributes.copyWith(labelVisible: value),
                    ),
                  ),
                if (measurables.isNotEmpty)
                  _AttributeToggle(
                    label: 'Show value',
                    values: [
                      for (final object in measurables)
                        object.attributes.showValue,
                    ],
                    onChanged: (value) => _setForAll(
                      ref,
                      measurables,
                      (attributes) => attributes.copyWith(showValue: value),
                    ),
                  ),
                // A surface area reads the whole surface or the side
                // alone (intent 017). A sphere has no base to leave out.
                if (objects
                        .whereType<SurfaceAreaMeasurement>()
                        .where((surface) => surface.solid is! GeoSphere)
                        .toList()
                    case final surfaces when surfaces.isNotEmpty)
                  _AttributeToggle(
                    key: const ValueKey('surface-lateral'),
                    label: 'Lateral only',
                    values: [for (final surface in surfaces) surface.lateral],
                    onChanged: (value) =>
                        _setSurfacePart(ref, surfaces, lateral: value),
                  ),
                // An arc of a great circle is the shorter of the two at
                // rest, or the longer when asked (intent 031).
                if (objects.whereType<GreatCircleArc>().toList() case final arcs
                    when arcs.isNotEmpty)
                  _AttributeToggle(
                    key: const ValueKey('arc-longer-way'),
                    label: 'The longer way',
                    values: [for (final arc in arcs) arc.plane.long],
                    onChanged: (value) => _setArcWay(ref, arcs, long: value),
                  ),
                if (valued.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  StyleSlider(
                    key: const ValueKey('value-decimals'),
                    label: 'Decimals',
                    range: _decimalsRange,
                    objects: valued,
                    // The effective count, so a fresh length shows 2 and a
                    // fresh angle 1 until one is chosen.
                    read: (object) =>
                        (object.attributes.valueDecimals ??
                                (object is GeoAngle
                                    ? defaultAngleDecimals
                                    : defaultLengthDecimals))
                            .toDouble(),
                    write: (_, attributes, value) =>
                        attributes.copyWith(valueDecimals: value!.toInt()),
                  ),
                ],
                const SizedBox(height: 8),
                ColorSection(
                  key: const ValueKey('color'),
                  objects: objects,
                  fadeWhileStyling: fadeWhileStyling,
                  onPick: (argb) => _setForAll(
                    ref,
                    objects,
                    (attributes) => attributes.copyWith(colorArgb: argb),
                  ),
                ),
                if (strokes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StyleSlider(
                    key: const ValueKey('stroke-width'),
                    label: 'Stroke width',
                    range: _strokeRange,
                    objects: strokes,
                    read: (object) => object.attributes.strokeWidth,
                    write: (_, attributes, value) =>
                        attributes.copyWith(strokeWidth: value!),
                  ),
                ],
                if (dashables.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StyleSlider(
                    key: const ValueKey('dash-style'),
                    label: 'Line style',
                    range: _dashRange,
                    objects: dashables,
                    read: (object) => object.attributes.dashPeriod > 0
                        ? object.attributes.dashPeriod
                        : null,
                    write: (_, attributes, value) =>
                        attributes.copyWith(dashPeriod: value ?? 0),
                  ),
                ],
                if (tickables.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StyleSlider(
                    key: const ValueKey('tick-marks'),
                    label: 'Equal marks',
                    range: _tickRange,
                    objects: tickables,
                    read: (object) => object.attributes.tickMarks > 0
                        ? object.attributes.tickMarks.toDouble()
                        : null,
                    write: (_, attributes, value) =>
                        attributes.copyWith(tickMarks: value?.toInt() ?? 0),
                  ),
                ],
                if (clippables.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _PresetSelector(
                    key: const ValueKey('line-extent'),
                    label: 'Extent',
                    presets: [
                      for (final preset in _extentPresets)
                        if (preset.$3 != 1 || hasDefiningPair) preset,
                    ],
                    values: [
                      for (final object in clippables)
                        object.attributes.lineClip.toDouble(),
                    ],
                    onChanged: (mode) => _setForAll(
                      ref,
                      clippables,
                      (attributes) =>
                          attributes.copyWith(lineClip: mode.toInt()),
                    ),
                  ),
                ],
                if (points.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StyleSlider(
                    key: const ValueKey('point-size'),
                    label: 'Point size',
                    range: _pointRange,
                    objects: points,
                    read: (object) => object.attributes.pointSize,
                    write: (_, attributes, value) =>
                        attributes.copyWith(pointSize: value!),
                  ),
                ],
                if (angles.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StyleSlider(
                    key: const ValueKey('marker-radius'),
                    label: 'Marker size',
                    range: _markerRange,
                    objects: angles,
                    read: (object) => object.attributes.angleMarkerRadius,
                    write: (_, attributes, value) =>
                        attributes.copyWith(angleMarkerRadius: value!),
                  ),
                ],
                const SizedBox(height: 12),
                StyleSlider(
                  key: const ValueKey('label-size'),
                  label: 'Label size',
                  range: _labelRange,
                  objects: objects,
                  read: (object) => object.attributes.labelFontSize,
                  write: (_, attributes, value) =>
                      attributes.copyWith(labelFontSize: value!),
                ),
                if (fillables.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StyleSlider(
                    key: const ValueKey('fill'),
                    label: 'Fill',
                    range: _fillRange,
                    objects: fillables,
                    read: (object) => switch (shownFill(object)) {
                      final double alpha => alpha * 100,
                      null => null,
                    },
                    write: (object, attributes, value) => withFill(
                      object,
                      attributes,
                      value == null ? null : value / 100,
                    ),
                  ),
                ],
                if (single == null) ...[
                  const Divider(),
                  for (final object in objects)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        object.attributes.name.isEmpty
                            ? objectKindLabel(object)
                            : object.attributes.name,
                      ),
                      subtitle: object.attributes.name.isEmpty
                          ? null
                          : Text(objectKindLabel(object)),
                    ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  /// [rows] with every one but the owner of the style gesture in progress
  /// faded out, and that one on a surface of its own; [rows] as they are
  /// where nothing fades.
  ///
  /// By opacity and never by leaving a row out: the slider being dragged
  /// has to stay where it is in the tree, or its gesture ends.
  List<Widget> _faded(BuildContext context, WidgetRef ref, List<Widget> rows) {
    if (!fadeWhileStyling) {
      return rows;
    }
    final owner = ref.watch(attributeSessionProvider);
    final surface = Theme.of(context).colorScheme.surfaceContainerLow;
    return [
      for (final row in rows)
        AnimatedOpacity(
          key: row.key == null ? null : ValueKey(('fade', row.key)),
          duration: const Duration(milliseconds: 120),
          opacity: owner == null || row.key == owner ? 1 : 0,
          child: row is StyleSlider
              ? ColoredBox(
                  color: row.key == owner ? surface : Colors.transparent,
                  child: row,
                )
              : row,
        ),
    ];
  }

  /// Commits a rename as one command; unchanged names (and objects that
  /// vanished between the field's build and its commit) do nothing, so
  /// tabbing through the field never pollutes the undo stack.
  ///
  /// Names stay unique (Phase 27): if another object already holds the
  /// submitted name, it is evicted to the first free numbered variant
  /// ([evictedName]) in the same command, so both renames are one undo
  /// unit and the user's chosen name is never rejected.
  void _renameTo(WidgetRef ref, String id, String text) {
    final construction = ref.read(constructionProvider).construction;
    final object = construction.byId(id);
    final name = text.trim();
    if (object == null || object.attributes.name == name) {
      return;
    }
    final updates = {id: object.attributes.copyWith(name: name)};
    if (name.isNotEmpty) {
      final holder = construction.objects.cast<GeoObject?>().firstWhere(
        (other) => other!.id != id && other.attributes.name == name,
        orElse: () => null,
      );
      if (holder != null) {
        final used = {
          for (final other in construction.objects)
            if (other.attributes.name.isNotEmpty) other.attributes.name,
        };
        updates[holder.id] = holder.attributes.copyWith(
          name: evictedName(used, name),
        );
      }
    }
    ref
        .read(commandStackProvider.notifier)
        .execute(ChangeAttributesCommand(updates));
  }

  /// Makes every one of [arcs] the longer of its two, or the shorter, in
  /// one command. Re-read by id at commit time; the ones that already
  /// are stay out of the command.
  void _setArcWay(
    WidgetRef ref,
    List<GreatCircleArc> arcs, {
    required bool long,
  }) {
    final construction = ref.read(constructionProvider).construction;
    final commands = <Command>[
      for (final stale in arcs)
        if (construction.byId(stale.id) case final GreatCircleArc now
            when now.plane.long != long)
          SetArcWayCommand(arcId: now.id, from: now.plane.long, to: long),
    ];
    if (commands.isEmpty) {
      return;
    }
    ref
        .read(commandStackProvider.notifier)
        .execute(
          commands.length == 1 ? commands.single : MacroCommand(commands),
        );
  }

  /// Makes every one of [surfaces] read the lateral area, or the whole
  /// surface, in one command. Re-read by id at commit time; the ones
  /// that already read it stay out of the command.
  void _setSurfacePart(
    WidgetRef ref,
    List<SurfaceAreaMeasurement> surfaces, {
    required bool lateral,
  }) {
    final construction = ref.read(constructionProvider).construction;
    final commands = <Command>[
      for (final stale in surfaces)
        if (construction.byId(stale.id) case final SurfaceAreaMeasurement now
            when now.lateral != lateral)
          SetSurfacePartCommand(
            measurementId: now.id,
            from: now.lateral,
            to: lateral,
          ),
    ];
    if (commands.isEmpty) {
      return;
    }
    ref
        .read(commandStackProvider.notifier)
        .execute(
          commands.length == 1 ? commands.single : MacroCommand(commands),
        );
  }

  /// Applies [change] to every selected object in one command, so a
  /// multi-object toggle undoes as a single step. Objects re-read by id
  /// at commit time (cf. [_renameTo]); ones the change leaves untouched
  /// stay out of the command.
  void _setForAll(
    WidgetRef ref,
    List<GeoObject> objects,
    ObjectAttributes Function(ObjectAttributes) change,
  ) {
    final construction = ref.read(constructionProvider).construction;
    final updates = <String, ObjectAttributes>{};
    for (final stale in objects) {
      final object = construction.byId(stale.id);
      if (object == null) {
        continue;
      }
      final updated = change(object.attributes);
      if (updated != object.attributes) {
        updates[object.id] = updated;
      }
    }
    if (updates.isEmpty) {
      return;
    }
    ref
        .read(commandStackProvider.notifier)
        .execute(ChangeAttributesCommand(updates));
  }
}

/// One boolean attribute over the whole selection, as a checkbox row.
///
/// All-on shows checked, all-off unchecked, mixed the tristate dash.
/// Tapping ignores Flutter's three-way cycle: anything but all-on turns
/// everything on; all-on turns everything off.
class _AttributeToggle extends StatelessWidget {
  const _AttributeToggle({
    required this.label,
    required this.values,
    required this.onChanged,
    super.key,
  });

  final String label;
  final List<bool> values;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final allOn = values.every((value) => value);
    final anyOn = values.any((value) => value);
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(label),
      tristate: true,
      value: allOn || !anyOn ? allOn : null,
      onChanged: (_) => onChanged(!allOn),
    );
  }
}

/// What each slider offers. Off, where there is one, is the far left:
/// a dash period of 0 is a solid line, and no fill is no fill.
///
/// Strokes start at 0.5: under a device pixel a line gets fainter and not
/// thinner, and at 0.2 it is 15 % ink on a 1x screen.
const _strokeRange = StyleRange(min: 0.5, max: 8, step: 0.1);
const _dashRange = StyleRange(min: 4, max: 64, step: 0.5, offLabel: 'Solid');
const _pointRange = StyleRange(min: 1, max: 16, step: 0.1);
const _labelRange = StyleRange(min: 6, max: 48, step: 0.5);
const _markerRange = StyleRange(
  min: minMarkerRadius,
  max: maxMarkerRadius,
  step: markerRadiusStep,
);
const _fillRange = StyleRange(
  min: 1,
  max: 100,
  step: 1,
  unit: '%',
  offLabel: 'None',
);

/// `ObjectAttributes.tickMarks`, 0 being None.
const _tickRange = StyleRange.count(min: 1, max: 4, offLabel: 'None');

/// `ObjectAttributes.valueDecimals`.
const _decimalsRange = StyleRange.count(min: 0, max: 10);

/// The Phase 44 line-extent presets (`ObjectAttributes.lineClip`, carried
/// as doubles for [_PresetSelector]). The 'D' segment
/// is offered only while a `LineThroughTwoPoints` is selected; on other
/// kinds mode 1 draws infinite (see `lineClipSpan`).
const _extentPresets = <(String, String, double)>[
  ('∞', 'Infinite', 0),
  ('D', 'Between the defining points', 1),
  ('P', 'Span of the incident points', 2),
];

/// A labelled-segment preset row, for modes: each tap is
/// exactly one command. Single-character segment labels with the full
/// word in the tooltip (full words overflow the 280-px panel).
///
/// Nothing is highlighted when the values are mixed, or uniform but not
/// among the presets (possible once saved files arrive).
class _PresetSelector extends StatelessWidget {
  const _PresetSelector({
    super.key,
    required this.label,
    required this.presets,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final List<(String, String, double)> presets;
  final List<double> values;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final uniform = values.toSet().length == 1;
    final presetValues = [for (final (_, _, value) in presets) value];
    final selected = uniform && presetValues.contains(values.first)
        ? {values.first}
        : const <double>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        SegmentedButton<double>(
          segments: [
            for (final (short, word, value) in presets)
              ButtonSegment(value: value, label: Text(short), tooltip: word),
          ],
          selected: selected,
          // Allowing empty lets `selected` model the mixed state; a tap
          // on the already-selected segment then arrives as an empty set
          // and is a no-op.
          emptySelectionAllowed: true,
          showSelectedIcon: false,
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            textStyle: WidgetStatePropertyAll(
              Theme.of(context).textTheme.bodySmall,
            ),
          ),
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              onChanged(selection.first);
            }
          },
        ),
      ],
    );
  }
}

/// The name editor: commits on submit and on focus loss. Owns its
/// controller; external name changes replace the whole widget via the
/// parent's key instead of mutating the controller mid-edit.
class _NameField extends StatefulWidget {
  const _NameField({
    super.key,
    required this.initialName,
    required this.onCommit,
  });

  final String initialName;
  final ValueChanged<String> onCommit;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      // hasFocus covers the descendant TextField, so this fires when the
      // user clicks away; a double commit after submit is a no-op.
      onFocusChange: (focused) {
        if (!focused) {
          widget.onCommit(_controller.text);
        }
      },
      child: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'Name',
          isDense: true,
          border: OutlineInputBorder(),
        ),
        onSubmitted: widget.onCommit,
      ),
    );
  }
}

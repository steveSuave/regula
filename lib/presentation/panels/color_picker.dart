import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// `RRGGBB` of an ARGB int, upper case.
String hexOf(int argb) =>
    (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

/// The opaque ARGB int `RRGGBB` names, with or without `#`, or null.
int? parseHex(String text) {
  final match = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(text.trim());
  return match == null
      ? null
      : 0xFF000000 | int.parse(match.group(1)!, radix: 16);
}

/// [argb] as hue, saturation and value, keeping from [previous] what
/// [argb] does not say: a grey has no hue, and black has no saturation
/// either. Without this, dragging through a corner of the square would
/// throw the hue bar back to red.
HSVColor hsvKeeping(int argb, HSVColor previous) {
  final hsv = HSVColor.fromColor(Color(0xFF000000 | argb));
  if (hsv.value == 0) {
    return hsv.withHue(previous.hue).withSaturation(previous.saturation);
  }
  return hsv.saturation == 0 ? hsv.withHue(previous.hue) : hsv;
}

/// A colour picker for the inspector: a saturation–brightness square, a
/// hue bar and a hex field (intent 008).
///
/// Inside the panel and not in a dialog, so the figure shows the colour
/// while it is chosen. Every drag calls [onStart], [onChanged] for each
/// frame, then [onEnd] or [onCancel]; an accepted hex is [onStart],
/// [onChanged], [onEnd] at once.
class ColorPicker extends StatefulWidget {
  const ColorPicker({
    super.key,
    required this.argb,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
    required this.onCancel,
  });

  /// The colour the selection has now.
  final int argb;
  final VoidCallback onStart;
  final ValueChanged<int> onChanged;
  final VoidCallback onEnd;
  final VoidCallback onCancel;

  @override
  State<ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<ColorPicker> {
  static const double _squareHeight = 140;
  static const double _barHeight = 28;

  late HSVColor _hsv = hsvKeeping(
    widget.argb,
    const HSVColor.fromAHSV(1, 0, 1, 1),
  );

  static int _argbOf(HSVColor hsv) => hsv.toColor().toARGB32();

  @override
  void didUpdateWidget(ColorPicker old) {
    super.didUpdateWidget(old);
    // The colour changed under the picker — an undo, another selection —
    // unless it is the one the picker itself just set.
    if (_argbOf(_hsv) != 0xFF000000 | widget.argb) {
      _hsv = hsvKeeping(widget.argb, _hsv);
    }
  }

  void _drag(HSVColor hsv) {
    setState(() => _hsv = hsv);
    widget.onChanged(_argbOf(hsv));
  }

  void _commitHex(int argb) {
    widget.onStart();
    widget.onChanged(argb);
    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DragArea(
          key: const ValueKey('color-square'),
          label: 'Saturation and brightness',
          height: _squareHeight,
          painter: _SquarePainter(_hsv),
          onStart: widget.onStart,
          onEnd: widget.onEnd,
          onCancel: widget.onCancel,
          onAt: (at) => _drag(_hsv.withSaturation(at.dx).withValue(1 - at.dy)),
        ),
        const SizedBox(height: 8),
        _DragArea(
          key: const ValueKey('color-hue'),
          label: 'Hue',
          height: _barHeight,
          painter: _HuePainter(_hsv.hue),
          onStart: widget.onStart,
          onEnd: widget.onEnd,
          onCancel: widget.onCancel,
          onAt: (at) => _drag(_hsv.withHue(at.dx * 360)),
        ),
        const SizedBox(height: 12),
        _HexField(argb: widget.argb, onCommit: _commitHex),
      ],
    );
  }
}

/// A rectangle that reports where in it the pointer is, each coordinate
/// from 0 to 1, from touch-down until release.
///
/// It takes the pointer at once. Both directions mean something in it,
/// so neither the panel's scroll nor the drawer's swipe may have a share.
class _DragArea extends StatefulWidget {
  const _DragArea({
    super.key,
    required this.label,
    required this.height,
    required this.painter,
    required this.onStart,
    required this.onAt,
    required this.onEnd,
    required this.onCancel,
  });

  final String label;
  final double height;
  final CustomPainter painter;
  final VoidCallback onStart;
  final ValueChanged<Offset> onAt;
  final VoidCallback onEnd;
  final VoidCallback onCancel;

  @override
  State<_DragArea> createState() => _DragAreaState();
}

class _DragAreaState extends State<_DragArea> {
  /// The pointer being followed; a second finger is ignored.
  int? _pointer;

  void _report(Offset local) {
    final size = context.size!;
    widget.onAt(
      Offset(
        (local.dx / size.width).clamp(0, 1),
        (local.dy / size.height).clamp(0, 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      child: RawGestureDetector(
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (_pointer != null) {
              return;
            }
            _pointer = event.pointer;
            widget.onStart();
            _report(event.localPosition);
          },
          onPointerMove: (event) {
            if (event.pointer == _pointer) {
              _report(event.localPosition);
            }
          },
          onPointerUp: (event) {
            if (event.pointer == _pointer) {
              _pointer = null;
              widget.onEnd();
            }
          },
          onPointerCancel: (event) {
            if (event.pointer == _pointer) {
              _pointer = null;
              widget.onCancel();
            }
          },
          child: CustomPaint(
            painter: widget.painter,
            size: Size(double.infinity, widget.height),
          ),
        ),
      ),
    );
  }
}

/// A ring readable on any colour: white inside a dark one.
void _paintThumb(Canvas canvas, Offset at) {
  final ring = Paint()..style = PaintingStyle.stroke;
  canvas
    ..drawCircle(
      at,
      8,
      ring
        ..color = const Color(0xFF000000)
        ..strokeWidth = 4,
    )
    ..drawCircle(
      at,
      8,
      ring
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 2,
    );
}

class _SquarePainter extends CustomPainter {
  const _SquarePainter(this.hsv);

  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hue = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(colors: [const Color(0xFFFFFFFF), hue])
              .createShader(rect),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
          ).createShader(rect),
      );
    _paintThumb(
      canvas,
      Offset(hsv.saturation * size.width, (1 - hsv.value) * size.height),
    );
  }

  @override
  bool shouldRepaint(_SquarePainter old) => old.hsv != hsv;
}

class _HuePainter extends CustomPainter {
  const _HuePainter(this.hue);

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            for (var i = 0; i <= 6; i++)
              HSVColor.fromAHSV(1, i * 60.0, 1, 1).toColor(),
          ],
        ).createShader(rect),
    );
    _paintThumb(canvas, Offset(hue / 360 * size.width, size.height / 2));
  }

  @override
  bool shouldRepaint(_HuePainter old) => old.hue != hue;
}

/// The hex field: commits on submit and on focus loss. Text that is not a
/// colour is refused with a message and changes nothing.
class _HexField extends StatefulWidget {
  const _HexField({required this.argb, required this.onCommit});

  final int argb;
  final ValueChanged<int> onCommit;

  @override
  State<_HexField> createState() => _HexFieldState();
}

class _HexFieldState extends State<_HexField> {
  late final _controller = TextEditingController(text: hexOf(widget.argb));
  final _focus = FocusNode();
  String? _error;

  @override
  void didUpdateWidget(_HexField old) {
    super.didUpdateWidget(old);
    if (old.argb != widget.argb) {
      _controller.text = hexOf(widget.argb);
      _error = null;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _commit() {
    final argb = parseHex(_controller.text);
    setState(
      () => _error = argb == null ? 'Six hex digits, like 1E88E5' : null,
    );
    // Unchanged text commits nothing: with Auto the field shows the
    // theme's colour, and leaving it must not pin that colour.
    if (argb != null && hexOf(argb) != hexOf(widget.argb)) {
      widget.onCommit(argb);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        if (!focused) {
          _commit();
        }
      },
      child: TextField(
        key: const ValueKey('color-hex'),
        controller: _controller,
        focusNode: _focus,
        decoration: InputDecoration(
          labelText: 'Hex',
          prefixText: '#',
          errorText: _error,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (_) => _commit(),
      ),
    );
  }
}

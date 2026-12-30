import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../domain/math/vec2.dart';
import '../../domain/prover/fact_naming.dart';
import 'canvas_viewport.dart';
import 'dash_path.dart';
import 'proof_marks.dart';
import 'sheet_canvas.dart';

/// How the marks of a statement being read are inked (intent 014).
///
/// Sizes are logical pixels and do not scale with zoom, like the
/// figure's own ticks and angle markers, and start at the large end of
/// those: a mark is read at a glance, often on a phone.
class ProofMarkStyle {
  const ProofMarkStyle({
    required this.first,
    required this.second,
    required this.backing,
    this.strokeWidth = 3.5,
  });

  /// The colour of the first side of a relation, and of a statement
  /// with one side.
  final Color first;

  /// The colour of the second side.
  final Color second;

  /// Drawn under every mark, a little wider: the canvas's own colour, so
  /// a mark reads over a figure of any colour.
  final Color backing;

  final double strokeWidth;

  /// The same marks, faint and in one colour: the statements a step
  /// cites, behind the step itself.
  ProofMarkStyle faint(Color neutral) => ProofMarkStyle(
    first: neutral,
    second: neutral,
    backing: backing.withValues(alpha: 0),
    strokeWidth: 2,
  );

  static const double tickHalf = 7;
  static const double tickSpacing = 6;
  static const double arcRadius = 24;
  static const double arcStep = 6;
  static const double arrowLength = 12;
  static const double squareSide = 15;
  static const double overshoot = 22;
  static const double stubLength = 48;
  static const double dashPeriod = 9;

  /// The long dashes of a stroke both sides share.
  static const double sharedDashPeriod = 28;
  static const double ghostRadius = 6.5;
}

/// Paints [marks] in the planar frame [flat], through [canvas].
void paintProofMarks(
  SheetCanvas canvas,
  CanvasViewport flat,
  Iterable<ProofMark> marks,
  ProofMarkStyle style,
) {
  final list = List.of(marks);
  if (list.isEmpty) return;
  // Every backing first, so one mark's backing never cuts another mark.
  if (style.backing.a > 0) {
    final backing = Paint()
      ..color = style.backing
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = style.strokeWidth + 3;
    for (final mark in list) {
      _paintMark(canvas, flat, mark, backing, backing: true);
    }
  }
  for (final mark in list) {
    final paint = Paint()
      ..color = mark.side == StatementSide.second ? style.second : style.first
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = style.strokeWidth;
    _paintMark(canvas, flat, mark, paint);
  }
}

void _paintMark(
  SheetCanvas canvas,
  CanvasViewport flat,
  ProofMark mark,
  Paint paint, {
  bool backing = false,
}) {
  Offset at(Vec2 world) => flat.worldToScreen(world);
  Offset? unit(Offset from, Offset to) {
    final d = to - from;
    final length = d.distance;
    return length < 1e-9 || !length.isFinite ? null : d / length;
  }

  void line(Offset from, Offset to, {bool dashed = false, double? period}) {
    if (!dashed) {
      canvas.drawLine(from, to, paint);
      return;
    }
    canvas.drawPath(
      Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy),
      paint,
      dashPeriod: period ?? ProofMarkStyle.dashPeriod,
    );
  }

  switch (mark) {
    case StrokeMark():
      var from = at(mark.from);
      var to = at(mark.to);
      final along = unit(from, to);
      if (along == null) return;
      if (mark.overshoot) {
        from -= along * ProofMarkStyle.overshoot;
        to += along * ProofMarkStyle.overshoot;
      }
      line(
        from,
        to,
        dashed: mark.dashed || (mark.shared && !backing),
        period: mark.shared && !mark.dashed
            ? ProofMarkStyle.sharedDashPeriod
            : null,
      );
      final middle = (from + to) / 2;
      final normal = Offset(-along.dy, along.dx);
      for (var i = 0; i < mark.ticks; i++) {
        final centre =
            middle +
            along * ((i - (mark.ticks - 1) / 2) * ProofMarkStyle.tickSpacing);
        canvas.drawLine(
          centre - normal * ProofMarkStyle.tickHalf,
          centre + normal * ProofMarkStyle.tickHalf,
          paint,
        );
      }
      if (mark.arrow) {
        const length = ProofMarkStyle.arrowLength;
        final tip = middle + along * (length / 2);
        final base = tip - along * length;
        canvas.drawLine(tip, base + normal * (length * 0.5), paint);
        canvas.drawLine(tip, base - normal * (length * 0.5), paint);
      }
    case StubMark():
      final origin = at(mark.origin);
      final along = unit(origin, at(mark.toward));
      if (along == null) return;
      line(origin, origin + along * ProofMarkStyle.stubLength, dashed: true);
    case CircleMark():
      final centre = at(mark.centre);
      final radius = flat.worldToScreenLength(mark.radius);
      if (!radius.isFinite) return;
      canvas.drawCircle(centre, radius, paint);
    case ArcMark():
      final vertex = at(mark.vertex);
      final d1 = unit(vertex, at(mark.toward1));
      final d2 = unit(vertex, at(mark.toward2));
      if (d1 == null || d2 == null) return;
      final start = math.atan2(d1.dy, d1.dx);
      var sweep = math.atan2(d2.dy, d2.dx) - start;
      if (sweep > math.pi) sweep -= 2 * math.pi;
      if (sweep <= -math.pi) sweep += 2 * math.pi;
      for (var i = 0; i < mark.count; i++) {
        canvas.drawArc(
          Rect.fromCircle(
            center: vertex,
            radius: ProofMarkStyle.arcRadius + i * ProofMarkStyle.arcStep,
          ),
          start,
          sweep,
          false,
          paint,
        );
      }
    case SquareMark():
      final vertex = at(mark.vertex);
      final d1 = unit(vertex, at(mark.toward1));
      final d2 = unit(vertex, at(mark.toward2));
      if (d1 == null || d2 == null) return;
      const side = ProofMarkStyle.squareSide;
      final c1 = vertex + d1 * side;
      final c2 = vertex + d2 * side;
      final c12 = vertex + (d1 + d2) * side;
      canvas.drawLine(c1, c12, paint);
      canvas.drawLine(c12, c2, paint);
  }
}

/// A point the figure does not show, drawn while a statement names it
/// (requirement 4): hollow, dashed, with its name.
void paintGhostPoint(
  SheetCanvas canvas,
  CanvasViewport flat,
  Vec2 position,
  String name,
  ProofMarkStyle style,
) {
  final centre = canvas.toScreen(flat.worldToScreen(position));
  if (!centre.dx.isFinite || !centre.dy.isFinite) return;
  final ring = Path()
    ..addOval(
      Rect.fromCircle(center: centre, radius: ProofMarkStyle.ghostRadius),
    );
  canvas.screen.drawPath(ring, Paint()..color = style.backing);
  canvas.screen.drawPath(
    dashPath(ring, 5),
    Paint()
      ..color = style.first
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  if (name.isEmpty) return;
  final text = TextPainter(
    text: TextSpan(
      text: name,
      style: TextStyle(
        color: style.first,
        fontSize: 15,
        fontStyle: FontStyle.italic,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(
    canvas.screen,
    centre + const Offset(ProofMarkStyle.ghostRadius + 4, -20),
  );
  text.dispose();
}

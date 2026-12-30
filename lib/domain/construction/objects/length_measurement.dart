import 'dart:math' as math;

import '../../math/vec2.dart';
import '../../projective/absolute.dart';
import '../geo_object.dart';
import 'circle_segment.dart';
import 'round_section.dart';
import 'section_polygon.dart';
import 'sector.dart';

/// The live length of a circular curve, displayed as canvas text on its
/// rim. What "length" means follows the subject's shape: a full circle is
/// a closed curve, so its circumference (2πr, anchored at the top); an
/// arc is an open curve, so its arc length (r·sweep, anchored at the
/// arc's midpoint); a sector is a closed region, so its full perimeter
/// (2r + r·sweep — both radii included; anchored at the rim midpoint).
/// Undefined while the subject is.
///
/// **A cross-section reads its perimeter** (intent 020): a polygon's
/// sides end to end (every piece's, when it is in several), and for a section of a cone or a cylinder its
/// straight edges and the length of its curved ones (`RoundCut.perimeter`).
/// It hangs from the topmost point of the boundary in the section's own
/// plane, as a circle's hangs from its top.
///
/// [subject] is a plain [GeoObject] with the allowed kind enforced in the
/// constructor — the `AreaMeasurement.subject` precedent, so an ill-typed
/// save normalizes to `FormatException` through the codec's ArgumentError
/// handler.
///
/// Migrated (Phase 112): reads the subject's conic and projects it to
/// center-and-radius form itself — circumference and arc length are chart
/// quantities (the metric boundary). A carrier that is not a real circle
/// (degenerate line pair, complex) leaves the measurement undefined; the
/// angular extent stays affine metadata per DECISIONS §Parameterization.
class LengthMeasurement extends GeoMeasurement {
  LengthMeasurement({
    required super.id,
    required this.subject,
    super.attributes,
  }) {
    if (subject is! GeoCircle && subject is! SectionPolygon) {
      throw ArgumentError(
        'LengthMeasurement requires a circle, arc, sector or section parent',
      );
    }
    recompute();
  }

  /// A [GeoCircle] (full circle, `Arc`, `Sector`, a section of a round
  /// solid) or a [SectionPolygon], enforced in the constructor.
  final GeoObject subject;

  double? _value;
  Vec2? _anchor;

  @override
  double? get value => _value;

  @override
  Vec2? get anchor => _anchor;

  @override
  List<GeoObject> get parents => [subject];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    // Euclidean-only (Phase 124). Arc length is an *integral* of distance, not a substitution:
    // a hyperbolic circle of radius r has circumference 2π·sinh r, and no
    // re-founding of the endpoint formula produces that.
    // Under a proper absolute this is undefined rather than wrong: a
    // number computed in the chart would silently be the Euclidean
    // answer to a question the document is not asking.
    if (!absolute.isEuclidean) {
      _value = null;
      _anchor = null;
      return;
    }
    final subject = this.subject;
    if (subject is SectionPolygon) {
      _ofLoops(subject.polygonLoops);
      return;
    }
    if (subject is RoundSection) {
      // Its `conic` is the whole side's, and the base may have cut a
      // piece off it: the cut's own boundary is what has a length.
      final cut = subject.cut;
      _value = cut?.perimeter;
      _anchor = cut?.farthest(const Vec2(0, 1));
      return;
    }
    final curve = subject as GeoCircle;
    final circle = curve.conic?.toCircleEq();
    if (circle == null) {
      _value = null;
      _anchor = null;
      return;
    }
    final extent = curve.angularExtent;
    if (extent == null) {
      _value = 2 * math.pi * circle.radius;
      _anchor = circle.pointAt(math.pi / 2);
      return;
    }
    final (start, sweep) = extent;
    final arcLength = circle.radius * sweep;
    _value = switch (curve) {
      Sector() => 2 * circle.radius + arcLength,
      CircleSegment() => 2 * circle.radius * math.sin(sweep / 2) + arcLength,
      _ => arcLength,
    };
    _anchor = circle.pointAt(start + sweep / 2);
  }

  /// Every piece's sides, hung from the topmost corner of them all.
  void _ofLoops(List<List<Vec2>> loops) {
    if (loops.isEmpty) {
      _value = null;
      _anchor = null;
      return;
    }
    var sum = 0.0;
    var top = loops.first.first;
    for (final vertices in loops) {
      for (var i = 0; i < vertices.length; i++) {
        final at = vertices[i];
        sum += at.distanceTo(vertices[(i + 1) % vertices.length]);
        if (at.y > top.y || (at.y == top.y && at.x < top.x)) {
          top = at;
        }
      }
    }
    _value = sum;
    _anchor = top;
  }
}

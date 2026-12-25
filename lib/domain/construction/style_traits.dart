import 'geo_object.dart';
import 'object_attributes.dart';
import 'objects/arc.dart';
import 'objects/circle_segment.dart';
import 'objects/five_point_conic.dart';

/// Which styles mean something for which kinds, and how fill is read and
/// written (intent 008). Asked by the attributes inspector and by the
/// Copy style tool, which must give the same answer: a row or a copy that
/// the painter ignores would be a silent no-op.

/// The opacity of each face of a solid that has no fill of its own.
/// Two faces lie along every view ray through a convex solid, so the
/// solid reads at about twice this.
const double solidFaceAlpha = 0.1;

/// The opacity of a round solid's silhouette when it has no fill of its
/// own: twice a face's tint, since a view ray crosses its surface twice
/// and the silhouette is painted once.
const double roundSolidAlpha = 2 * solidFaceAlpha;

/// The opacity of a plane's patch when the plane has no fill of its own.
const double patchFillAlpha = 0.12;

/// The radii an angle's marker can be given, in logical pixels, by the
/// panel's slider and by the handle on the figure alike.
const double minMarkerRadius = 8;
const double maxMarkerRadius = 120;
const double markerRadiusStep = 0.5;

/// Whether [object] is drawn as a stroke. Measurements and texts are
/// pure label text, and a point is a dot.
bool hasStroke(GeoObject object) =>
    object is! GeoPoint && object is! GeoMeasurement && object is! GeoText;

/// Whether [object]'s stroke can be dashed. Angle markers never dash.
bool hasDash(GeoObject object) => hasStroke(object) && object is! GeoAngle;

/// Whether the painter can fill [object]: angle markers, polygons, discs,
/// sectors and circle segments, planes and solids. Arcs are excluded, their fill shape
/// being ambiguous, and so are conics: a hyperbola bounds nothing, and a
/// clipped ellipse would have to be closed along the viewport's edges.
///
/// By *kind*, not by the current value: an undefined circle keeps its
/// fill, and a conic that happens to be a circle today does not gain one.
bool hasFill(GeoObject object) =>
    object is GeoAngle ||
    object is GeoPolygon ||
    object is GeoPlane ||
    object is GeoSolid ||
    object is CircleSegment ||
    (object is GeoCircle && object is! Arc && object is! FivePointConic);

/// The fill opacity [object] is drawn with, or null for none.
double? shownFill(GeoObject object) {
  final alpha = object.attributes.fillAlpha ?? _defaultFill(object);
  return alpha == null || alpha <= 0 ? null : alpha;
}

/// [attributes] with [object]'s fill set to [alpha], null being none.
///
/// A null `fillAlpha` means unfilled for most kinds but "the kind's own
/// tint" for planes and solids, so there none is stored as 0.
ObjectAttributes withFill(
  GeoObject object,
  ObjectAttributes attributes,
  double? alpha,
) => attributes.copyWith(
  fillAlpha: alpha ?? (_defaultFill(object) == null ? null : 0),
);

double? _defaultFill(GeoObject object) => switch (object) {
  GeoPlane() => patchFillAlpha,
  GeoRoundSolid() => roundSolidAlpha,
  GeoSolid() => solidFaceAlpha,
  _ => null,
};

/// How an object looks, apart from the object: what copying a style
/// copies (intent 008).
///
/// Not here is what says something about one object rather than how it
/// looks: its name, whether it, its label or its value shows, decimals,
/// the label's place, equal marks, and a line's extent.
class ObjectStyle {
  ObjectStyle.of(GeoObject source)
    : _from = source.attributes,
      _point = source is GeoPoint,
      _stroke = hasStroke(source),
      _dash = hasDash(source),
      _marker = source is GeoAngle,
      _fills = hasFill(source),
      _fill = shownFill(source);

  final ObjectAttributes _from;
  final bool _point;
  final bool _stroke;
  final bool _dash;
  final bool _marker;
  final bool _fills;
  final double? _fill;

  /// [target]'s attributes in this style: colour and label size always,
  /// and each of the rest that both kinds have. Fill goes over as it is
  /// seen, so a plane at its own tint gives a polygon that tint.
  ObjectAttributes appliedTo(GeoObject target) {
    final own = target.attributes;
    final styled = own.copyWith(
      colorArgb: _from.colorArgb,
      labelFontSize: _from.labelFontSize,
      pointSize: _point && target is GeoPoint ? _from.pointSize : own.pointSize,
      strokeWidth: _stroke && hasStroke(target)
          ? _from.strokeWidth
          : own.strokeWidth,
      dashPeriod: _dash && hasDash(target) ? _from.dashPeriod : own.dashPeriod,
      angleMarkerRadius: _marker && target is GeoAngle
          ? _from.angleMarkerRadius
          : own.angleMarkerRadius,
    );
    return _fills && hasFill(target) && shownFill(target) != _fill
        ? withFill(target, styled, _fill)
        : styled;
  }
}

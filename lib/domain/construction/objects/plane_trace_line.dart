import '../../math/line_eq.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_line.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';
import '../object_attributes.dart';

/// The line a plane draws on the sheet of another, in that sheet's own
/// coordinates (intent 019): what a circle of the sheet is crossed with
/// where it meets the plane.
///
/// Scaffolding ([isInternal]), as a `ChartLine` is. `PlaneIntersectionLine`
/// read through one of those would be the same line, but it takes two
/// planes, and the sheet may be the base plane's, which is no object.
///
/// **Total, as the other meets are.** The coordinates of the sheet put
/// into the plane's equation are a line whatever the two do: parallel
/// planes give the line at infinity, which crosses no circle in a real
/// point, and tracing carries what is built on it through. A plane on its
/// own sheet gives the zero triple, which is no line.
///
/// Parallel is parallel to rounding, as it is for the distances of space
/// (`directionRoundingBand`). Two planes that are one plane on paper and a
/// last bit apart in the machine would otherwise have a trace of noise,
/// through the middle of the figure.
class PlaneTraceLine extends GeoLine {
  PlaneTraceLine({
    required super.id,
    required this.plane,
    this.onto,
    ObjectAttributes? attributes,
  }) : super(attributes: attributes ?? const ObjectAttributes(visible: false)) {
    recompute();
  }

  /// The plane whose trace this is.
  final GeoPlane plane;

  /// The plane it is drawn on, or null for the base plane.
  final GeoPlane? onto;

  ProjLine? _carrier;
  LineEq? _line;

  @override
  bool get isInternal => true;

  @override
  Sheet get sheet => switch (onto) {
    null => Sheet.base,
    final onto => Sheet.of(onto),
  };

  @override
  ProjLine? get projLine => _carrier;

  @override
  LineEq? get line => _line;

  @override
  List<GeoObject> get parents => [plane, ?onto];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _carrier = null;
    _line = null;
    final cutting = plane.frame;
    final frame = sheet.frame;
    if (cutting == null || frame == null) {
      return;
    }
    final normal = cutting.normal;
    // The height over the plane of the sheet's point (s, t). The offset is
    // taken between the two origins and not from the world's, so nothing
    // is lost far from it.
    final offset = normal.dot(frame.origin - cutting.origin);
    final trace = parallelToRounding(normal, frame.normal)
        ? ProjLine.real(0, 0, offset)
        : ProjLine.real(normal.dot(frame.u), normal.dot(frame.v), offset);
    if (trace.isZero) {
      return;
    }
    _carrier = kernelOrigin.projLineToKernel(trace);
    _line = worldLine(_carrier);
  }
}

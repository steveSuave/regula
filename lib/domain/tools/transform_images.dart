import '../construction/geo_object.dart';
import '../construction/incidence.dart';
import '../construction/objects/angle_bisector_line.dart';
import '../construction/objects/apollonius_circle.dart';
import '../construction/objects/arc.dart';
import '../construction/objects/bifocal_conic.dart';
import '../construction/objects/central_reflection_point.dart';
import '../construction/objects/circle_center_point.dart';
import '../construction/objects/circle_segment.dart';
import '../construction/objects/compass_circle.dart';
import '../construction/objects/diameter_circle.dart';
import '../construction/objects/five_point_conic.dart';
import '../construction/objects/fixed_radius_circle.dart';
import '../construction/objects/homothetic_point.dart';
import '../construction/objects/inscribed_circle.dart';
import '../construction/objects/line_through_two_points.dart';
import '../construction/objects/nine_point_circle.dart';
import '../construction/objects/perpendicular_bisector_line.dart';
import '../construction/objects/polygon.dart';
import '../construction/objects/ray.dart';
import '../construction/objects/reflected_point.dart';
import '../construction/objects/rotated_point.dart';
import '../construction/objects/sector.dart';
import '../construction/objects/segment.dart';
import '../construction/objects/stated_radius_circle.dart';
import '../construction/objects/three_point_circle.dart';
import '../construction/objects/translated_point.dart';
import '../construction/objects/vertex_angle.dart';
import 'transform_equivalence.dart';

/// Which transform is applied: the four Phase 24 isometries plus dilation
/// (Phase 68), a similarity.
enum ObjectTransform {
  reflectAboutLine,
  reflectAboutPoint,
  rotate,
  translate,
  dilate,
}

/// What [TransformImages.build] made of a figure.
class TransformImagesResult {
  const TransformImagesResult({required this.added, required this.images});

  /// The objects to add, in dependency order: image points first, in the
  /// order they were first asked for, then the curves in the order of
  /// their sources. Empty when the whole image is in the construction
  /// already.
  final List<GeoObject> added;

  /// The image of each source that has one, in the order of the sources:
  /// a new object of [added], or one that was there already.
  final List<GeoObject> images;
}

/// The image of a figure under one transform (intent 027).
///
/// **The image of a figure is built from the images of its points.**
/// Every point gets one transform point (`ReflectedPoint`,
/// `RotatedPoint` and the others), and every curve is built again, as
/// the same kind, over the images of what it rests on. Every transform
/// here is a *similarity*, which is all the rebuild needs: the isometries
/// give congruent images, a dilation a similar one (a rebuilt circle's
/// radius comes out right because its defining points scale together).
/// No new object kinds, so nothing here touches the save format.
///
/// A point is imaged once per build, and an image that is in [objects]
/// already ([equivalentExisting]: same kind, same parent instances, equal
/// parameters) is used and not made again, attributes untouched — so two
/// sides that share a corner share its image, across gestures as well as
/// within one (Phase 40).
///
/// A point the transform holds in place by construction is its own image
/// ([holdsInPlace]): a side turned about its own end keeps that end.
///
/// Orientation: a reflection in a line reverses it, so a reflected
/// `VertexAngle` swaps its arm points and the marker measures the image
/// of the same wedge; the other transforms keep it, a dilation of
/// negative ratio included (plane homothety is `k·I`, det `k² > 0`). An
/// `Arc` needs no care: the image of its via point picks the branch.
class TransformImages {
  TransformImages({
    required this.transform,
    required this.newId,
    required this.objects,
    this.mirror,
    this.params = const [],
    this.angle,
    this.ratio,
  });

  final ObjectTransform transform;

  /// Produces a fresh unique object id per call.
  final String Function() newId;

  /// The construction's objects, searched for images that exist already.
  final Iterable<GeoObject> objects;

  /// The mirror of [ObjectTransform.reflectAboutLine].
  final GeoLine? mirror;

  /// The centre of a point reflection, a rotation or a dilation; the tail
  /// and the tip of a translation's vector.
  final List<GeoPoint> params;

  /// Radians, counter-clockwise, for [ObjectTransform.rotate].
  final double? angle;

  /// The scale factor of [ObjectTransform.dilate].
  final double? ratio;

  final Map<GeoPoint, GeoPoint> _pointImages = Map.identity();
  final List<GeoObject> _newPoints = [];

  /// Whether [object] has an image under [transform]: a point, or a curve
  /// that can be built again over the images of what it rests on.
  static bool hasImage(ObjectTransform transform, GeoObject object) =>
      switch (object) {
        GeoPoint() ||
        Segment() ||
        Ray() ||
        LineThroughTwoPoints() ||
        CircleCenterPoint() ||
        DiameterCircle() ||
        CompassCircle() ||
        ThreePointCircle() ||
        NinePointCircle() ||
        InscribedCircle() ||
        ApolloniusCircle() ||
        FivePointConic() ||
        BifocalConic() ||
        Arc() ||
        VertexAngle() ||
        Polygon() ||
        PerpendicularBisectorLine() ||
        AngleBisectorLine() ||
        FixedRadiusCircle() ||
        StatedRadiusCircle() => true,
        // Rebuilding would give the complementary wedge.
        Sector() => transform != ObjectTransform.reflectAboutLine,
        _ => false,
      };

  /// The images of [sources], which must each have one ([hasImage]).
  TransformImagesResult build(Iterable<GeoObject> sources) {
    final curves = <GeoObject>[];
    final images = <GeoObject>[];
    for (final source in sources) {
      if (source is GeoPoint) {
        images.add(_pointImage(source));
        continue;
      }
      final rebuilt = _rebuild(source);
      // The fill comes along: a polygon or a circle segment without one
      // looks like something else.
      if (source.attributes.fillAlpha case final fill?) {
        rebuilt.attributes = rebuilt.attributes.copyWith(fillAlpha: fill);
      }
      final existing = equivalentExisting(objects, rebuilt);
      if (existing == null) {
        curves.add(rebuilt);
      }
      images.add(existing ?? rebuilt);
    }
    return TransformImagesResult(
      added: [..._newPoints, ...curves],
      images: images,
    );
  }

  /// Whether the transform holds [point] in place by construction: it is
  /// the centre of a rotation, a point reflection or a dilation, or it is
  /// on the mirror ([structurallyIncident], decided from parent ties and
  /// so true through every drag). Such a point is its own image, and
  /// nothing is stacked on it. A point that only happens to be there is
  /// imaged like any other: a drag takes it away.
  bool holdsInPlace(GeoPoint point) => switch (transform) {
    ObjectTransform.reflectAboutLine => structurallyIncident(mirror!, point),
    ObjectTransform.reflectAboutPoint ||
    ObjectTransform.rotate ||
    ObjectTransform.dilate => identical(point, params[0]),
    ObjectTransform.translate => false,
  };

  GeoPoint _pointImage(GeoPoint point) => _pointImages.putIfAbsent(point, () {
    if (holdsInPlace(point)) {
      return point;
    }
    final candidate = _candidate(point);
    if (equivalentExisting(objects, candidate) case final GeoPoint existing) {
      return existing;
    }
    _newPoints.add(candidate);
    return candidate;
  });

  GeoPoint _candidate(GeoPoint point) => switch (transform) {
    ObjectTransform.reflectAboutLine => ReflectedPoint(
      id: newId(),
      point: point,
      mirror: mirror!,
    ),
    ObjectTransform.reflectAboutPoint => CentralReflectionPoint(
      id: newId(),
      point: point,
      center: params[0],
    ),
    ObjectTransform.rotate => RotatedPoint(
      id: newId(),
      point: point,
      center: params[0],
      angle: angle!,
    ),
    ObjectTransform.translate => TranslatedPoint(
      id: newId(),
      point: point,
      vectorFrom: params[0],
      vectorTo: params[1],
    ),
    ObjectTransform.dilate => HomotheticPoint(
      id: newId(),
      point: point,
      center: params[0],
      ratio: ratio!,
    ),
  };

  /// What the transform multiplies every length by.
  double get _scale => transform == ObjectTransform.dilate ? ratio!.abs() : 1;

  /// The same kind built again over the images of [source]'s defining
  /// points.
  GeoObject _rebuild(GeoObject source) {
    final img = _pointImage;
    final swapArms = transform == ObjectTransform.reflectAboutLine;
    return switch (source) {
      final Segment s => Segment(
        id: newId(),
        point1: img(s.point1),
        point2: img(s.point2),
      ),
      final Ray r => Ray(
        id: newId(),
        origin: img(r.origin),
        through: img(r.through),
      ),
      final LineThroughTwoPoints l => LineThroughTwoPoints(
        id: newId(),
        point1: img(l.point1),
        point2: img(l.point2),
      ),
      final CircleCenterPoint c => CircleCenterPoint(
        id: newId(),
        center: img(c.center),
        onCircle: img(c.onCircle),
      ),
      final DiameterCircle c => DiameterCircle(
        id: newId(),
        point1: img(c.point1),
        point2: img(c.point2),
      ),
      final CompassCircle c => CompassCircle(
        id: newId(),
        radiusPoint1: img(c.radiusPoint1),
        radiusPoint2: img(c.radiusPoint2),
        center: img(c.center),
      ),
      final ThreePointCircle c => ThreePointCircle(
        id: newId(),
        point1: img(c.point1),
        point2: img(c.point2),
        point3: img(c.point3),
      ),
      final NinePointCircle c => NinePointCircle(
        id: newId(),
        vertex1: img(c.vertex1),
        vertex2: img(c.vertex2),
        vertex3: img(c.vertex3),
      ),
      final ApolloniusCircle c => ApolloniusCircle(
        id: newId(),
        point1: img(c.point1),
        point2: img(c.point2),
        point3: img(c.point3),
      ),
      final InscribedCircle c => InscribedCircle(
        id: newId(),
        vertex1: img(c.vertex1),
        vertex2: img(c.vertex2),
        vertex3: img(c.vertex3),
      ),
      final FivePointConic c => FivePointConic(
        id: newId(),
        points: [for (final p in c.points) img(p)],
      ),
      final BifocalConic c => BifocalConic(
        id: newId(),
        focus1: img(c.focus1),
        focus2: img(c.focus2),
        point: img(c.point),
        difference: c.difference,
      ),
      // Before Arc, which it is.
      final CircleSegment s => CircleSegment(
        id: newId(),
        start: img(s.start),
        via: img(s.via),
        end: img(s.end),
      ),
      final Arc a => Arc(
        id: newId(),
        start: img(a.start),
        via: img(a.via),
        end: img(a.end),
      ),
      final Sector s => Sector(
        id: newId(),
        center: img(s.center),
        start: img(s.start),
        end: img(s.end),
      ),
      final VertexAngle v => VertexAngle(
        id: newId(),
        arm1: img(swapArms ? v.arm2 : v.arm1),
        vertex: img(v.vertex),
        arm2: img(swapArms ? v.arm1 : v.arm2),
      ),
      final Polygon p => Polygon(
        id: newId(),
        vertices: [for (final v in p.vertices) img(v)],
      ),
      final PerpendicularBisectorLine l => PerpendicularBisectorLine(
        id: newId(),
        point1: img(l.point1),
        point2: img(l.point2),
      ),
      final AngleBisectorLine l => AngleBisectorLine(
        id: newId(),
        arm1: img(l.arm1),
        vertex: img(l.vertex),
        arm2: img(l.arm2),
      ),
      final FixedRadiusCircle c => FixedRadiusCircle(
        id: newId(),
        center: img(c.center),
        radius: c.radius * _scale,
      ),
      // A stated radius is an exact length a proof may cite. An isometry
      // keeps it; a dilation's ratio is a decimal from a dialog, which
      // cannot state one, so the image is the circle of that size and
      // says nothing.
      final StatedRadiusCircle c =>
        transform == ObjectTransform.dilate
            ? FixedRadiusCircle(
                id: newId(),
                center: img(c.center),
                radius: c.radius.toDouble() * _scale,
              )
            : StatedRadiusCircle(
                id: newId(),
                center: img(c.center),
                radius: c.radius,
              ),
      _ => throw StateError(
        'unsupported transform source: ${source.runtimeType}',
      ),
    };
  }
}

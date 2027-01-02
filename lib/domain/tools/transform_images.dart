import '../construction/geo_object.dart';
import '../construction/incidence.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/angle_bisector_line.dart';
import '../construction/objects/apollonius_circle.dart';
import '../construction/objects/arc.dart';
import '../construction/objects/axis_rotated_point.dart';
import '../construction/objects/bifocal_conic.dart';
import '../construction/objects/central_reflection_point.dart';
import '../construction/objects/chart_line.dart';
import '../construction/objects/chart_point.dart';
import '../construction/objects/circle_center_point.dart';
import '../construction/objects/circle_segment.dart';
import '../construction/objects/circumscribed_sphere.dart';
import '../construction/objects/compass_circle.dart';
import '../construction/objects/cone.dart';
import '../construction/objects/cylinder.dart';
import '../construction/objects/diameter_circle.dart';
import '../construction/objects/diameter_sphere.dart';
import '../construction/objects/face_plane.dart';
import '../construction/objects/five_point_conic.dart';
import '../construction/objects/fixed_radius_circle.dart';
import '../construction/objects/fixed_radius_sphere.dart';
import '../construction/objects/four_point_sphere.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/great_circle_arc.dart';
import '../construction/objects/great_circle_plane.dart';
import '../construction/objects/homothetic_point.dart';
import '../construction/objects/image_plane.dart';
import '../construction/objects/inscribed_circle.dart';
import '../construction/objects/inscribed_sphere.dart';
import '../construction/objects/line_through_two_points.dart';
import '../construction/objects/nine_point_circle.dart';
import '../construction/objects/parallel_line.dart';
import '../construction/objects/perpendicular_bisector_line.dart';
import '../construction/objects/perpendicular_line.dart';
import '../construction/objects/perpendicular_to_plane_line.dart';
import '../construction/objects/plane_intersection_line.dart';
import '../construction/objects/plane_reflected_point.dart';
import '../construction/objects/polygon.dart';
import '../construction/objects/polyhedron_part.dart';
import '../construction/objects/prism.dart';
import '../construction/objects/pyramid.dart';
import '../construction/objects/ray.dart';
import '../construction/objects/reflected_point.dart';
import '../construction/objects/rotated_point.dart';
import '../construction/objects/round_part.dart';
import '../construction/objects/sector.dart';
import '../construction/objects/segment.dart';
import '../construction/objects/solid_end_circle.dart';
import '../construction/objects/sphere.dart';
import '../construction/objects/sphere_tangent_plane.dart';
import '../construction/objects/stated_radius_circle.dart';
import '../construction/objects/tangent_line.dart';
import '../construction/objects/three_point_circle.dart';
import '../construction/objects/translated_point.dart';
import '../construction/objects/vertex_angle.dart';
import '../construction/space_image.dart';
import '../construction/space_incidence.dart';
import 'plane_scope.dart';
import 'transform_equivalence.dart';

/// Which transform is applied: the four Phase 24 isometries plus dilation
/// (Phase 68), a similarity.
enum ObjectTransform {
  reflectAboutLine,
  reflectAboutPoint,
  rotate,
  translate,
  dilate,

  /// The mirror image in a plane (intent 026).
  reflectInPlane,

  /// A turn about a line (intent 026).
  rotateAboutLine;

  /// Whether the transform is a map of space (intent 026), and so takes
  /// a point wherever it is, a plane, a sphere and a solid. A reflection
  /// in a line and a rotation about a point are maps of one plane.
  bool get inSpace => switch (this) {
    reflectAboutPoint ||
    translate ||
    dilate ||
    reflectInPlane ||
    rotateAboutLine => true,
    reflectAboutLine || rotate => false,
  };
}

/// What [TransformImages.build] made of a figure.
class TransformImagesResult {
  const TransformImagesResult({
    required this.added,
    required this.images,
    this.leftInPlane = 0,
  });

  /// How many sources were not built because the transform would carry
  /// them out of the plane they need ([TransformImages.leavesSheet]).
  final int leftInPlane;

  /// The objects to add, in dependency order: image points first, in the
  /// order they were first asked for, then the curves in the order of
  /// their sources. Empty when the whole image is in the construction
  /// already.
  final List<GeoObject> added;

  /// The image of each source that was built, in the order of the
  /// sources: a new object of [added], or one that was there already.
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
///
/// **In space** (intent 026) the rule is the same. A transform that is a
/// map of space ([ObjectTransform.inSpace]) images a point wherever it
/// is, and builds again what has a value in space: a line, a polygon and
/// an angle over points of space, a sphere, a plane as its `ImagePlane`,
/// and a pyramid or a prism as the solid tools build one, its corners,
/// the edges the source has, then the solid. A base of four or more is
/// in the `ImagePlane` of the source's base plane, which is what keeps
/// it a base (`liesIn`). What has a value only in a sheet, a circle or a
/// bisector, is built while the transform's own points are on that
/// sheet, and left out when they are not ([leavesSheet]).
class TransformImages {
  TransformImages({
    required this.transform,
    required this.newId,
    required this.objects,
    this.mirror,
    this.mirrorPlane,
    this.axis,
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

  /// The mirror of [ObjectTransform.reflectInPlane].
  final GeoPlane? mirrorPlane;

  /// The axis of [ObjectTransform.rotateAboutLine], which turns by
  /// [angle] about the line's own direction.
  final GeoLine? axis;

  /// The centre of a point reflection, a rotation or a dilation; the tail
  /// and the tip of a translation's vector.
  final List<GeoPoint> params;

  /// Radians, counter-clockwise, for [ObjectTransform.rotate].
  final double? angle;

  /// The scale factor of [ObjectTransform.dilate].
  final double? ratio;

  final Map<GeoPoint, GeoPoint> _pointImages = Map.identity();
  final List<GeoObject> _newPoints = [];
  final Map<GeoObject, GeoObject> _curveImages = Map.identity();

  /// What a rebuild made beside its object, in order: the plane of an
  /// image base, the edges of an image solid.
  final List<GeoObject> _beside = [];

  /// Everything but points that this build adds, in order.
  final List<GeoObject> _curves = [];

  /// What hangs from the object a rebuild is making, added after it: the
  /// far end of an image cylinder.
  final List<GeoObject> _after = [];

  /// Whether [object] has an image under [transform], as part of
  /// [figure]: a point, or a curve that can be built again over the
  /// images of what it rests on.
  ///
  /// A curve that rests on another curve (a parallel on its line, a
  /// tangent on its circle) has an image only when that curve is in
  /// [figure] and has one itself: its image is built over the other's,
  /// and nothing outside the figure is imaged for it. Alone, it has none.
  ///
  /// A tangent at a point of its circle is built again only when the
  /// point is one the circle is drawn through, so that the image point
  /// is on the image circle by construction too. From a point that is
  /// merely imaged onto the circle, the tangent would be read through a
  /// double root, which a rounding error can turn complex (DECISIONS
  /// §"Root collisions"): that one is left out.
  static bool hasImage(
    ObjectTransform transform,
    GeoObject object, {
    Set<GeoObject> figure = const {},
  }) {
    bool inFigure(GeoObject other) =>
        figure.contains(other) && hasImage(transform, other, figure: figure);
    return switch (object) {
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
      ParallelLine(:final reference) ||
      PerpendicularLine(:final reference) => inFigure(reference),
      // Objects of space, under a map of space. A face's plane is
      // scaffolding and is never the object meant.
      Sphere() ||
      FourPointSphere() ||
      DiameterSphere() ||
      FixedRadiusSphere() ||
      Pyramid() ||
      Prism() => transform.inSpace,
      // A part is its solid and a side of a plane (intent 021): both
      // come with it, as a pyramid's corners do, whether or not the
      // figure brought them.
      // So does the solid a sphere is around or inside (intent 019).
      PolyhedronPart(:final GeoSolid solid) ||
      RoundPart(:final GeoSolid solid) ||
      CircumscribedSphere(:final GeoSolid solid) ||
      InscribedSphere(
        :final GeoSolid solid,
      ) => transform.inSpace && hasImage(transform, solid, figure: figure),
      // A round solid stands on a circle, which comes with it as a
      // pyramid's corners do: an image when its base has one.
      Cone(:final base) || Cylinder(:final base) =>
        transform.inSpace && hasImage(transform, base, figure: figure),
      // An arc of a great circle is an arc of its sphere's image, so the
      // sphere comes first: imaged alone it would have nothing to be
      // drawn on (intent 031).
      GreatCircleArc(:final sphere) => transform.inSpace && inFigure(sphere),
      GeoPlane() => transform.inSpace && !object.isInternal,
      PerpendicularToPlaneLine(:final plane) =>
        transform.inSpace && inFigure(plane),
      PlaneIntersectionLine(:final plane1, :final plane2) =>
        transform.inSpace && inFigure(plane1) && inFigure(plane2),
      TangentLine(:final point, :final circle) =>
        inFigure(circle) &&
            (!structurallyIncident(circle, point) ||
                onCarrierDefiningPoints(circle)
                    .any((p) => identical(p, point))),
      _ => false,
    };
  }

  /// The images of [sources], which must each have one as part of the
  /// figure they make ([hasImage]).
  ///
  /// The curves are built in the construction's order, whatever order
  /// they come in, so that a parallel finds the image of its line made.
  ///
  /// A source the transform would carry out of the plane it needs is
  /// not built, nor is one that rests on it, and both are counted.
  TransformImagesResult build(Iterable<GeoObject> sources) {
    final order = <GeoObject, int>{};
    for (final (index, object) in objects.indexed) {
      order[object] = index;
    }
    // A source that is not in the construction yet (a point the tap has
    // just made) rests on nothing in the figure: first.
    final ordered = sources.toList()
      ..sort((a, b) => (order[a] ?? -1).compareTo(order[b] ?? -1));
    final curves = _curves;
    var leftInPlane = 0;
    for (final source in ordered) {
      if (source is GeoPoint) {
        _pointImage(source);
        continue;
      }
      if (_curveImages.containsKey(source)) {
        continue;
      }
      if (_hasNoSheetToLeave(source) || !_restsOnImages(source)) {
        leftInPlane++;
        continue;
      }
      _build(source);
    }
    return TransformImagesResult(
      added: [..._newPoints, ...curves],
      images: [
        for (final source in sources)
          if (source is GeoPoint)
            _pointImage(source)
          else
            ?_curveImages[source],
      ],
      leftInPlane: leftInPlane,
    );
  }

  /// The image of the curve [source], built and kept: the object itself,
  /// after what it needs beside it and before what hangs from it.
  GeoObject _build(GeoObject source) {
    final rebuilt = _rebuild(source);
    _curves.addAll(_beside);
    _beside.clear();
    final after = [..._after];
    _after.clear();
    // The fill comes along: a polygon or a circle segment without one
    // looks like something else.
    if (source.attributes.fillAlpha case final fill?) {
      rebuilt.attributes = rebuilt.attributes.copyWith(fillAlpha: fill);
    }
    final existing = equivalentExisting(objects, rebuilt);
    if (existing == null) {
      _curves
        ..add(rebuilt)
        ..addAll(after);
    }
    return _curveImages[source] = existing ?? rebuilt;
  }

  /// Whether [source] would be carried out of its sheet and has none as
  /// the figure stands: a circle through points of two planes. It is
  /// undefined, and there is no plane whose image it could be drawn in.
  bool _hasNoSheetToLeave(GeoObject source) =>
      leavesSheet(source) && !source.sheet.exists;

  /// [image], read in [plane]: itself when it is on that sheet, else the
  /// adapter that reads it there (`ChartPoint`, `ChartLine`), the one
  /// there is or a new one beside this build.
  ///
  /// **This is how a circle leaves its plane** (stage 5). A circle has a
  /// value only in a sheet, and the image of a point of its sheet is on
  /// no sheet. But it lies in the image of the sheet by construction
  /// (`liesIn`'s theorem for an `ImagePlane`), so it can be read there,
  /// and the image plane's frame is the source's carried by the map: the
  /// image has the coordinates the source has, times the scale, under a
  /// mirror too. So the same kind built over the adapters is the image,
  /// and an arc's sense, a tangent's branch and a reflex angle read as
  /// they did.
  T _readIn<T extends GeoObject>(GeoPlane plane, T image) {
    if (image.sheet.exists && identical(image.sheet.plane, plane)) {
      return image;
    }
    final existing = adapterOf(image, plane, [
      ...objects,
      ..._curves,
      ..._beside,
    ]);
    if (existing is T) {
      return existing;
    }
    final adapter = switch (image) {
      GeoPoint() => ChartPoint(id: newId(), source: image, plane: plane),
      GeoLine() => ChartLine(id: newId(), source: image, plane: plane),
      _ => throw StateError('no adapter for ${image.runtimeType}'),
    };
    _beside.add(adapter);
    return adapter as T;
  }

  /// Whether [source] has a value only in a sheet: a circle, an arc, a
  /// conic, and the lines that are drawn by a planar construction.
  ///
  /// An angle read in a plane is one of them. It is measured
  /// anticlockwise there, up to a full turn; over three points of space
  /// it would be read without a sense, and a reflex angle's image would
  /// be drawn as the angle that completes it.
  static bool needsSheet(GeoObject source) =>
      // An arc of a great circle has a plane of its own making, which
      // its image makes again from the images of its ends.
      (source is GeoCircle && source is! GreatCircleArc) ||
      (source is VertexAngle && source.spaceAngle == null) ||
      source is PerpendicularBisectorLine ||
      source is AngleBisectorLine ||
      source is PerpendicularLine ||
      source is TangentLine;

  /// Whether the transform would carry [source] out of the plane it
  /// needs: it has a value only in its sheet, and the centre or the
  /// vector is not on that sheet, or the map is a reflection in a plane
  /// or a turn about a line.
  /// Decided from where things were built, like every incidence here,
  /// and from the one stored number that takes a point of a plane off
  /// it: a centre lifted over the sheet has no value in it.
  bool leavesSheet(GeoObject source) =>
      transform.inSpace &&
      needsSheet(source) &&
      (mirrorPlane != null ||
          axis != null ||
          params.any(
            (param) => param.sheet != source.sheet || param.projPoint == null,
          ));

  /// Whether what [source] rests on beside its points has an image in
  /// this build: the line of a parallel, the circle of a tangent.
  bool _restsOnImages(GeoObject source) => switch (source) {
    ParallelLine(:final reference) ||
    PerpendicularLine(:final reference) => _curveImages.containsKey(reference),
    TangentLine(:final circle) => _curveImages.containsKey(circle),
    // And the images of its ends must be on it by construction, which
    // is what a file asks of an arc: the image of an image is not known
    // to be (intent 033).
    GreatCircleArc(:final sphere, :final start, :final end) =>
      switch (_curveImages[sphere]) {
        final GeoSphere image =>
          onSphere(_pointImage(start), image) &&
              onSphere(_pointImage(end), image),
        _ => false,
      },
    PerpendicularToPlaneLine(:final plane) => _curveImages.containsKey(plane),
    PlaneIntersectionLine(:final plane1, :final plane2) =>
      _curveImages.containsKey(plane1) && _curveImages.containsKey(plane2),
    _ => true,
  };

  /// The transform as a map of space, named by structure: what an
  /// `ImagePlane` is the image by.
  TransformSignature get _signature => switch (transform) {
    ObjectTransform.translate => TransformSignature(
      SpaceTransformKind.translation,
      [params[0], params[1]],
    ),
    ObjectTransform.reflectAboutPoint => TransformSignature(
      SpaceTransformKind.pointReflection,
      [params[0]],
    ),
    ObjectTransform.dilate => TransformSignature(SpaceTransformKind.homothety, [
      params[0],
    ], ratio),
    ObjectTransform.reflectInPlane => TransformSignature(
      SpaceTransformKind.planeReflection,
      [mirrorPlane!],
    ),
    ObjectTransform.rotateAboutLine => TransformSignature(
      SpaceTransformKind.axisRotation,
      [axis!],
      angle,
    ),
    ObjectTransform.reflectAboutLine ||
    ObjectTransform.rotate => throw StateError('$transform is no map of space'),
  };

  /// [candidate], or the object like it that is there already: in the
  /// construction, or made beside an earlier rebuild of this build.
  T _made<T extends GeoObject>(T candidate, List<GeoObject> into) {
    final existing = equivalentExisting([
      ...objects,
      ..._newPoints,
      ..._curves,
      ..._beside,
    ], candidate);
    if (existing is T) {
      return existing;
    }
    into.add(candidate);
    return candidate;
  }

  /// The image of [plane], null being the base plane: what a tapped
  /// plane becomes, and, [hidden], the plane of an image base.
  ImagePlane _imagePlane(GeoPlane? plane, {bool hidden = false}) => _made(
    ImagePlane(
      id: newId(),
      source: plane,
      transform: _signature,
      attributes: hidden
          ? const ObjectAttributes(visible: false)
          : const ObjectAttributes(),
    ),
    _beside,
  );

  /// The plane the image of [base] lies in by construction, for a solid
  /// that needs one: a base of four or more. The source's own plane when
  /// the transform holds every corner in place; else its image, made
  /// hidden, because the base is its picture.
  GeoPlane? _imageBasePlane(List<GeoPoint> base, GeoPlane? plane) {
    if (base.length <= 3) {
      return null;
    }
    if (base.every((corner) => identical(_pointImage(corner), corner))) {
      return plane;
    }
    return _imagePlane(plane, hidden: true);
  }

  /// The image of each edge of a solid that the source has as a segment:
  /// [corners] and [images] are the solid's vertices and their images in
  /// the solid's own order, with null where the source has no such
  /// point.
  void _imageEdges(
    GeoPolyhedron solid,
    List<GeoPoint?> corners,
    List<GeoPoint?> images,
  ) {
    bool has(Iterable<GeoObject> among, GeoPoint p, GeoPoint q) => among.any(
      (o) =>
          o is Segment &&
          ((identical(o.point1, p) && identical(o.point2, q)) ||
              (identical(o.point1, q) && identical(o.point2, p))),
    );
    for (final (i, j) in solid.edges) {
      final p = corners[i];
      final q = corners[j];
      final ip = images[i];
      final iq = images[j];
      if (p == null || q == null || ip == null || iq == null) {
        continue;
      }
      if (has(objects, p, q) &&
          !has(objects.followedBy(_curves).followedBy(_beside), ip, iq)) {
        _beside.add(Segment(id: newId(), point1: ip, point2: iq));
      }
    }
  }

  /// The image of a part (intent 021): the part of the image of its
  /// solid on the matching side of the image of its plane.
  ///
  /// The solid's image is made with it when the figure did not bring
  /// it, and is hidden with its edges when the source is, as the cut
  /// left it: a part strokes its own edges. The plane's image is made
  /// hidden unless the figure brought the plane.
  ///
  /// The side is the source's, turned over under a map that reverses
  /// orientation, because the image plane's normal is
  /// (`TransformSignature.reversesOrientation`). So the image of the
  /// part is the part of the image, under a mirror too.
  PolyhedronPart _rebuildPart(PolyhedronPart source) {
    final image = _polyhedronImage(source.solid);
    final plane =
        (_curveImages[source.plane] as GeoPlane?) ??
        _imagePlane(source.plane, hidden: true);
    return PolyhedronPart(
      id: newId(),
      solid: image,
      plane: plane,
      side: _signature.reversesOrientation ? -source.side : source.side,
    );
  }

  /// The image of [solid] for something that rests on it, a part of it or
  /// a sphere around or inside it: the one the figure brought, or one made
  /// here, hidden with its edges when the source is hidden.
  GeoPolyhedron _polyhedronImage(GeoPolyhedron solid) {
    var image = _curveImages[solid];
    if (image == null) {
      final from = _curves.length;
      image = _build(solid);
      if (!solid.attributes.visible) {
        for (final made in _curves.skip(from)) {
          if (made is GeoSolid || made is Segment) {
            made.attributes = made.attributes.copyWith(visible: false);
          }
        }
      }
    }
    return image as GeoPolyhedron;
  }

  /// The image of a part of a round solid, as [_rebuildPart] makes a
  /// flat one's: the image of its solid, hidden with its end circles
  /// when the source is, and the same rule for the side. A null plane
  /// is the base plane, whose image is a plane like any other.
  RoundPart _rebuildRoundPart(RoundPart source) {
    final solid = source.solid;
    var image = _curveImages[solid];
    if (image == null) {
      final from = _curves.length;
      image = _build(solid);
      if (!solid.attributes.visible) {
        for (final made in _curves.skip(from)) {
          if (made is GeoSolid || made is GeoCircle) {
            made.attributes = made.attributes.copyWith(visible: false);
          }
        }
      }
    }
    final plane =
        (_curveImages[source.plane] as GeoPlane?) ??
        _imagePlane(source.plane, hidden: true);
    return RoundPart(
      id: newId(),
      solid: image as GeoRoundSolid,
      plane: plane,
      side: _signature.reversesOrientation ? -source.side : source.side,
    );
  }

  /// The image of an arc of a great circle: the arc between the images
  /// of its ends on the image of its sphere, the same way round. Its
  /// plane is scaffolding and is made beside it.
  GreatCircleArc _rebuildGreatCircleArc(GreatCircleArc source) {
    final plane = GreatCirclePlane(
      id: newId(),
      sphere: _curveImages[source.sphere]! as GeoSphere,
      start: _pointImage(source.start),
      end: _pointImage(source.end),
      long: source.plane.long,
    );
    _beside.add(plane);
    return GreatCircleArc(id: newId(), plane: plane);
  }

  /// The image of the circle a round solid stands on: made with the
  /// solid when the figure did not bring it, as a pyramid's corners are.
  GeoCircle _baseImage(GeoCircle base) =>
      (_curveImages[base] ?? _build(base)) as GeoCircle;

  /// A cylinder comes with its far end, a plane and the circle drawn in
  /// it (`CylinderTool`), and the image gets its own where the source
  /// still has one.
  Cylinder _rebuildCylinder(Cylinder source) {
    final image = Cylinder(
      id: newId(),
      base: _baseImage(source.base),
      top: _pointImage(source.top),
    );
    final hasEnd = objects.any(
      (o) => o is SolidEndCircle && identical(o.plane.solid, source),
    );
    if (hasEnd) {
      final end = FacePlane(id: newId(), solid: image, face: Cylinder.farEnd);
      _after
        ..add(end)
        ..add(SolidEndCircle(id: newId(), plane: end));
    }
    return image;
  }

  Pyramid _rebuildPyramid(Pyramid source) {
    final base = [for (final corner in source.base) _pointImage(corner)];
    final apex = _pointImage(source.apex);
    final plane = _imageBasePlane(source.base, source.plane);
    _imageEdges(source, [...source.base, source.apex], [...base, apex]);
    return Pyramid(id: newId(), base: base, apex: apex, plane: plane);
  }

  /// A prism's far corners are translations of its base by the vector
  /// from the first base corner to the top (`PrismTool`), and the image
  /// prism gets its own the same way: it is what `liesIn` knows a far
  /// corner by.
  Prism _rebuildPrism(Prism source) {
    final base = [for (final corner in source.base) _pointImage(corner)];
    final top = _pointImage(source.top);
    final plane = _imageBasePlane(source.base, source.plane);
    final far = <GeoPoint?>[source.top];
    final farImages = <GeoPoint?>[top];
    for (var i = 1; i < source.base.length; i++) {
      final corner = equivalentExisting(
        objects,
        TranslatedPoint(
          id: '',
          point: source.base[i],
          vectorFrom: source.base.first,
          vectorTo: source.top,
        ),
      ) as GeoPoint?;
      far.add(corner);
      farImages.add(
        corner == null
            ? null
            : _made(
                TranslatedPoint(
                  id: newId(),
                  point: base[i],
                  vectorFrom: base.first,
                  vectorTo: top,
                ),
                _newPoints,
              ),
      );
    }
    _imageEdges(source, [...source.base, ...far], [...base, ...farImages]);
    return Prism(id: newId(), base: base, top: top, plane: plane);
  }

  /// The image of a tangent plane (intent 033): the plane that touches
  /// the image of its sphere at the image of its point, when the figure
  /// brought the sphere and the image point is on the image sphere by
  /// construction (`onSphere`'s theorem for an image). The image of the
  /// point comes with it, as a sphere's points come with a sphere.
  ///
  /// Tapped alone, or at a point whose image is not known to be on the
  /// image sphere, it is the image of a plane like any other, and no
  /// point is made for it.
  GeoPlane _rebuildTangentPlane(SphereTangentPlane source) {
    final sphere = _curveImages[source.sphere];
    if (sphere is GeoSphere) {
      final had = _pointImages.containsKey(source.point);
      final made = _newPoints.length;
      final touch = _pointImage(source.point);
      if (onSphere(touch, sphere)) {
        return SphereTangentPlane(id: newId(), sphere: sphere, point: touch);
      }
      if (!had) {
        _pointImages.remove(source.point);
        _newPoints.length = made;
      }
    }
    return ImagePlane(id: newId(), source: source, transform: _signature);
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
    // In the mirror by construction (`liesIn`).
    ObjectTransform.reflectInPlane => liesIn(point, mirrorPlane!),
    ObjectTransform.rotateAboutLine => structurallyIncident(axis!, point),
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
    ObjectTransform.reflectInPlane => PlaneReflectedPoint(
      id: newId(),
      point: point,
      mirror: mirrorPlane!,
    ),
    ObjectTransform.rotateAboutLine => AxisRotatedPoint(
      id: newId(),
      point: point,
      axis: axis!,
      angle: angle!,
    ),
  };

  /// What the transform multiplies every length by.
  double get _scale => transform == ObjectTransform.dilate ? ratio!.abs() : 1;

  /// The same kind built again over the images of [source]'s defining
  /// points.
  GeoObject _rebuild(GeoObject source) {
    // Carried out of its sheet, it is built in the image of the sheet.
    final into = leavesSheet(source)
        ? _imagePlane(source.sheet.plane, hidden: true)
        : null;
    GeoPoint img(GeoPoint point) =>
        into == null ? _pointImage(point) : _readIn(into, _pointImage(point));
    GeoLine lineImage(GeoLine line) {
      final image = _curveImages[line]! as GeoLine;
      return into == null ? image : _readIn(into, image);
    }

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
      final GreatCircleArc a => _rebuildGreatCircleArc(a),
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
      final ParallelLine l => ParallelLine(
        id: newId(),
        through: img(l.through),
        reference: _curveImages[l.reference]! as GeoLine,
      ),
      final PerpendicularLine l => PerpendicularLine(
        id: newId(),
        through: img(l.through),
        reference: lineImage(l.reference),
      ),
      // The branch says on which side of the line from the centre to the
      // point the tangent touches. A reflection in a line swaps the
      // sides; every other transform here keeps them.
      final TangentLine t => TangentLine(
        id: newId(),
        point: img(t.point),
        circle: _curveImages[t.circle]! as GeoCircle,
        branch: transform == ObjectTransform.reflectAboutLine
            ? 1 - t.branch
            : t.branch,
      ),
      final Sphere s => Sphere(
        id: newId(),
        centre: img(s.centre),
        through: img(s.through),
      ),
      final FourPointSphere s => FourPointSphere(
        id: newId(),
        point1: img(s.point1),
        point2: img(s.point2),
        point3: img(s.point3),
        point4: img(s.point4),
      ),
      final DiameterSphere s => DiameterSphere(
        id: newId(),
        point1: img(s.point1),
        point2: img(s.point2),
      ),
      final FixedRadiusSphere s => FixedRadiusSphere(
        id: newId(),
        centre: img(s.centre),
        radius: s.radius * _scale,
      ),
      final Pyramid p => _rebuildPyramid(p),
      final CircumscribedSphere s => CircumscribedSphere(
        id: newId(),
        solid: _polyhedronImage(s.solid),
      ),
      final InscribedSphere s => InscribedSphere(
        id: newId(),
        solid: _polyhedronImage(s.solid),
      ),
      final PolyhedronPart p => _rebuildPart(p),
      final RoundPart p => _rebuildRoundPart(p),
      final Cone c => Cone(
        id: newId(),
        base: _baseImage(c.base),
        apex: _pointImage(c.apex),
      ),
      final Cylinder c => _rebuildCylinder(c),
      final Prism p => _rebuildPrism(p),
      final PerpendicularToPlaneLine l => PerpendicularToPlaneLine(
        id: newId(),
        through: img(l.through),
        plane: _curveImages[l.plane]! as GeoPlane,
      ),
      final PlaneIntersectionLine l => PlaneIntersectionLine(
        id: newId(),
        plane1: _curveImages[l.plane1]! as GeoPlane,
        plane2: _curveImages[l.plane2]! as GeoPlane,
      ),
      final SphereTangentPlane p => _rebuildTangentPlane(p),
      // After the lines a plane gives: a plane's image is a plane.
      final GeoPlane p => ImagePlane(
        id: newId(),
        source: p,
        transform: _signature,
      ),
      _ => throw StateError(
        'unsupported transform source: ${source.runtimeType}',
      ),
    };
  }
}

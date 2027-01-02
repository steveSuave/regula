import '../projective/space/round_section.dart' show CutChord;
import 'geo_object.dart';
import 'objects/central_reflection_point.dart';
import 'objects/chart_line.dart';
import 'objects/chart_point.dart';
import 'objects/circumscribed_sphere.dart';
import 'objects/cone.dart';
import 'objects/cylinder.dart';
import 'objects/diameter_sphere.dart';
import 'objects/face_plane.dart';
import 'objects/fixed_radius_sphere.dart';
import 'objects/four_point_sphere.dart';
import 'objects/geo_sphere.dart';
import 'objects/great_circle_arc.dart';
import 'objects/great_circle_plane.dart';
import 'objects/homothetic_point.dart';
import 'objects/image_plane.dart';
import 'objects/inscribed_sphere.dart';
import 'objects/intersection_point.dart';
import 'objects/line_plane_intersection_point.dart';
import 'objects/line_point_plane.dart';
import 'objects/line_solid_intersection_point.dart';
import 'objects/line_sphere_intersection_point.dart';
import 'objects/line_through_two_points.dart';
import 'objects/midpoint.dart';
import 'objects/parallel_line.dart';
import 'objects/parallel_plane.dart';
import 'objects/perpendicular_plane.dart';
import 'objects/plane_intersection_line.dart';
import 'objects/plane_trace_line.dart';
import 'objects/point_on_object.dart';
import 'objects/point_on_side.dart';
import 'objects/point_on_sphere.dart';
import 'objects/polyhedron_part.dart';
import 'objects/prism.dart';
import 'objects/pyramid.dart';
import 'objects/ray.dart';
import 'objects/round_part.dart';
import 'objects/round_section.dart';
import 'objects/section_corner.dart';
import 'objects/section_polygon.dart';
import 'objects/segment.dart';
import 'objects/segment_ratio_point.dart';
import 'objects/side_line_end.dart';
import 'objects/sphere.dart';
import 'objects/sphere_center.dart';
import 'objects/sphere_meet_circle.dart';
import 'objects/sphere_section_circle.dart';
import 'objects/sphere_tangent_plane.dart';
import 'objects/three_point_plane.dart';
import 'objects/translated_point.dart';
import 'space_image.dart';

/// Whether [object] lies in [plane] **by construction** — the space
/// sibling of `structurallyIncident` (intent 004, milestone 2).
///
/// Parent ties and construction theorems only, never a test on current
/// positions: a point that merely happens to be in the plane is not in
/// it, because it need not stay. This is what lets a planar tool working
/// in a plane take an object from elsewhere (through a `ChartPoint` or
/// `ChartLine` adapter) without the figure ever lying: what it takes can
/// never leave.
///
/// The one input that is state and not structure is whether an object on
/// the plane's own sheet currently has a value there — a free point
/// placed in the plane and then lifted off it is not in it. That test is
/// exact (`height != 0`), like every degeneracy, and it is why an adapter
/// asks this again at each recompute.
///
/// Sound and incomplete. A point in the plane by a theorem this list
/// does not know is refused, which is the safe side; the list grows from
/// real cases.
///
/// Points:
/// - on the plane's sheet, with a value there;
/// - a defining point of the plane (always in it, wherever it is moved or
///   lifted, since the plane follows);
/// - where a line meets the plane;
/// - on the sheet of the same face of the solid a part was cut from, or
///   of another part of it (intent 021);
/// - the midpoint of two points in it; a point glued to, or an
///   intersection on, a line in it;
/// - an adapter of a point in it;
/// - a point of it reflected in, dilated from or moved between points of
///   it;
/// - the centre of a sphere drawn about a point in it, or on a diameter
///   between two;
/// - in the image of a plane: the image, under the same map, of a point
///   of that plane, and a point of that plane the map holds in place.
///
/// Lines:
/// - on the plane's sheet, with a value there;
/// - a defining line of the plane; the line it shares with another plane,
///   and its trace on another's sheet;
/// - through two points in it; the parallel through a point in it to a
///   line in it;
/// - an adapter of a line in it.
bool liesIn(GeoObject object, GeoPlane plane) =>
    _liesIn(object, plane, Set<GeoObject>.identity());

bool _liesIn(GeoObject object, GeoPlane plane, Set<GeoObject> visiting) {
  // The DAG has no cycles, but shared ancestors are common; a branch
  // already being asked about cannot prove itself.
  if (!visiting.add(object)) {
    return false;
  }
  try {
    final sheet = object.sheet;
    if (identical(sheet.plane, plane) || _isSameFace(sheet.plane, plane)) {
      return switch (object) {
        GeoPoint() => object.projPoint != null,
        GeoLine() => object.projLine != null,
        _ => false,
      };
    }
    bool within(GeoObject other) => _liesIn(other, plane, visiting);
    return switch (object) {
      GeoPoint() =>
        _definesAsPoint(plane, object) ||
            switch (object) {
              LinePlaneIntersectionPoint(plane: final host) => identical(
                host,
                plane,
              ),
              // A line's meet with a round solid is a point of the line.
              LineSphereIntersectionPoint(:final line) ||
              LineSolidIntersectionPoint(:final line) => within(line),
              Midpoint(:final point1, :final point2) =>
                within(point1) && within(point2),
              SphereCenter(:final sphere) => switch (sphere) {
                Sphere(:final centre) ||
                FixedRadiusSphere(:final centre) => within(centre),
                DiameterSphere(:final point1, :final point2) =>
                  within(point1) && within(point2),
                _ => false,
              },
              PointOnObject(:final curve) => curve is GeoLine && within(curve),
              IntersectionPoint(:final curve1, :final curve2) =>
                (curve1 is GeoLine && within(curve1)) ||
                    (curve2 is GeoLine && within(curve2)),
              ChartPoint(:final source) => within(source),
              SectionCorner(:final section, :final name) => _cornerInFace(
                section,
                name,
                plane,
              ),
              // A point dividing two points of the plane in a ratio is
              // on their line; a point of the plane moved by a vector
              // between two points of it has not left it.
              SegmentRatioPoint(:final point1, :final point2) =>
                within(point1) && within(point2),
              TranslatedPoint(
                point: final source,
                :final vectorFrom,
                :final vectorTo,
              ) =>
                within(source) && within(vectorFrom) && within(vectorTo),
              // Nor has a point of the plane reflected in, or dilated
              // from, a point of it (intent 026).
              CentralReflectionPoint(point: final source, :final center) ||
              HomotheticPoint(
                point: final source,
                :final center,
              ) => within(source) && within(center),
              _ => false,
            },
      GeoLine() =>
        _definesAsLine(plane, object) ||
            switch (object) {
              PlaneIntersectionLine(:final plane1, :final plane2) =>
                identical(plane1, plane) || identical(plane2, plane),
              Segment(:final point1, :final point2) =>
                within(point1) && within(point2),
              LineThroughTwoPoints(:final point1, :final point2) =>
                within(point1) && within(point2),
              Ray(:final origin, :final through) =>
                within(origin) && within(through),
              ParallelLine(:final through, :final reference) =>
                within(through) && within(reference),
              ChartLine(:final source) => within(source),
              PlaneTraceLine(plane: final host) => identical(host, plane),
              _ => false,
            },
      _ => false,
    };
  } finally {
    visiting.remove(object);
  }
}

/// Whether [point] is a corner of [plane]'s face by how the solid was
/// built: one of the solid's own parents at that corner, or — for the
/// far end of a prism — the translation of a base corner by the vector
/// from the first base corner to the prism's top, which is the point the
/// prism itself puts there.
bool _isFaceCorner(FacePlane plane, GeoPoint point) =>
    _isCornerOfFace(plane.solid, plane.face, point);

/// The solid a face of [solid] is first a face of: [solid] itself, or
/// for a part (intent 021) the solid it was cut from, and so on down,
/// for as long as that solid has the face. A part's cut face is its
/// own.
GeoSolid _faceOwner(GeoSolid solid, int face) {
  var owner = solid;
  while (owner is PolyhedronPart && face < owner.solid.faceCount) {
    owner = owner.solid;
  }
  if (owner is RoundPart && face < owner.solid.faceCount) {
    owner = owner.solid;
  }
  return owner;
}

/// Whether [a] and [b] are the plane of one face (intent 021): a part
/// keeps the numbers and the frames of the faces its solid has, so a
/// face of a part and that face of the solid are one plane with one
/// frame, and what is in either is in the other. Which of them has a
/// value just now is asked by whoever reads it.
bool _isSameFace(GeoPlane? a, GeoPlane b) =>
    a is FacePlane &&
    b is FacePlane &&
    a.face == b.face &&
    identical(_faceOwner(a.solid, a.face), _faceOwner(b.solid, b.face));

bool _isCornerOfFace(GeoSolid of, int face, GeoPoint point) {
  // A corner of a face of the solid is in that face of each part of it,
  // cut away or not: the plane is the same one.
  final solid = _faceOwner(of, face);
  // A round solid's face has no corners, but a cylinder's far end has a
  // centre, and that is the point the cylinder was built to.
  if (solid is Cylinder) {
    return face == Cylinder.farEnd && identical(solid.top, point);
  }
  if (solid is! GeoPolyhedron) {
    return false;
  }
  // Only a solid built over points has corners that are objects: the
  // corners of a part's cut face are found at each recompute, and its
  // loops are not its faces.
  if (solid is! Pyramid && solid is! Prism) {
    return false;
  }
  final corners = solid.faces[face];
  switch (solid) {
    case Pyramid(:final base, :final apex):
      final all = [...base, apex];
      return corners.any((i) => identical(all[i], point));
    case Prism(:final base, :final top):
      final n = base.length;
      for (final i in corners) {
        if (i < n) {
          if (identical(base[i], point)) {
            return true;
          }
        } else if (i == n) {
          if (identical(top, point)) {
            return true;
          }
        } else if (point
            case TranslatedPoint(
              point: final source,
              :final vectorFrom,
              :final vectorTo,
            )
            when identical(source, base[i - n]) &&
                identical(vectorFrom, base.first) &&
                identical(vectorTo, top)) {
          return true;
        }
      }
      return false;
    default:
      return false;
  }
}

/// Whether [point] is a corner of the whole solid [solid] by how that was
/// built. Not asked of a part: it may have lost the corner, and then its
/// sphere need not go there.
bool _isCornerOf(GeoPolyhedron solid, GeoPoint point) =>
    solid is! PolyhedronPart &&
    [for (var face = 0; face < solid.faceCount; face++) face]
        .any((face) => _isCornerOfFace(solid, face, point));

/// Whether the corner [name] of [section] is in [plane] by where it is
/// on the solid (intent 020): a face of the solid that holds the edge
/// the corner is on, or the side it ends; an end of a cone or a cylinder
/// whose rim it is on. Its own cutting plane is its sheet, and is
/// answered before this is asked.
bool _cornerInFace(GeoObject section, SectionCornerName name, GeoPlane plane) {
  switch (section) {
    case SectionPolygon(:final solid):
      return switch (name.place) {
        SectionCornerPlace.edge => _facesAtEdge(
          solid,
          name.a,
          name.b,
        ).any((face) => _isPlaneOfFace(plane, solid, face)),
        SectionCornerPlace.sideEnd => _isPlaneOfFace(plane, solid, name.a),
        SectionCornerPlace.rim => false,
      };
    case RoundSection(:final solid):
      final inFarEnd = switch (name.place) {
        SectionCornerPlace.rim => name.a == 1,
        SectionCornerPlace.sideEnd => name.a == CutChord.farChord,
        SectionCornerPlace.edge => null,
      };
      final inBase = switch (name.place) {
        SectionCornerPlace.rim => name.a == 0,
        SectionCornerPlace.sideEnd => name.a == CutChord.baseChord,
        SectionCornerPlace.edge => null,
      };
      if (inFarEnd ?? false) {
        return plane is FacePlane &&
            identical(plane.solid, solid) &&
            solid is Cylinder &&
            plane.face == Cylinder.farEnd;
      }
      if (inBase ?? false) {
        final base = switch (solid) {
          Cone(:final base) || Cylinder(:final base) => base,
          _ => null,
        };
        return base != null && identical(base.sheet.plane, plane);
      }
      return false;
    default:
      return false;
  }
}

/// The faces of [solid] that hold the edge between the vertices named
/// [a] and [b]: those with a loop both are corners of. Names, because a
/// part's vertices come and go (intent 021); none while the edge is not
/// there.
Iterable<int> _facesAtEdge(GeoPolyhedron solid, int a, int b) sync* {
  final loops = solid.faces;
  final count = solid.spaceVertices?.length ?? 0;
  for (var l = 0; l < loops.length; l++) {
    var hasA = false;
    var hasB = false;
    for (final i in loops[l]) {
      if (i >= count) {
        continue;
      }
      final name = solid.vertexName(i);
      hasA = hasA || name == a;
      hasB = hasB || name == b;
    }
    if (hasA && hasB) {
      yield solid.faceOfLoop(l);
    }
  }
}

/// Whether [plane] is the plane of face [face] of [solid]: the sheet
/// the solid says that face lies in, as a part's cut face lies in its
/// cutting plane, or the `FacePlane` of that face, on this solid or on
/// the one it was cut from.
bool _isPlaneOfFace(GeoPlane plane, GeoSolid solid, int face) {
  if (face < 0 || face >= solid.faceCount) {
    return false;
  }
  final sheet = solid.faceSheet(face);
  if (sheet != null) {
    return identical(sheet.plane, plane);
  }
  return plane is FacePlane &&
      plane.face == face &&
      identical(_faceOwner(plane.solid, face), _faceOwner(solid, face));
}

bool _definesAsPoint(GeoPlane plane, GeoPoint point) => switch (plane) {
  FacePlane() => _isFaceCorner(plane, point),
  ThreePointPlane(:final point1, :final point2, :final point3) =>
    identical(point1, point) ||
        identical(point2, point) ||
        identical(point3, point),
  LinePointPlane(point: final through) => identical(through, point),
  PerpendicularPlane(:final through) => identical(through, point),
  ParallelPlane(:final through) => identical(through, point),
  // Where it touches its sphere.
  SphereTangentPlane(point: final touch) => identical(touch, point),
  ImagePlane() => _isImageIn(plane, point),
  // The two ends of its arc. The centre is in it too, and is asked by
  // nothing: the plane is scaffolding and is never worked in.
  GreatCirclePlane(:final start, :final end) =>
    identical(start, point) || identical(end, point),
  _ => false,
};

/// Whether [point] is in the image plane [plane] by the one theorem an
/// image plane brings (intent 026): **the image of a point of a plane is
/// a point of the image of the plane.**
///
/// So [point] is the image, under the very map [plane] is the image by,
/// of a point that lies in the plane's source; or it lies in the source
/// and the map holds it in place. "The very map" is the signature: the
/// same kind, the same parent objects, the same number. Nothing is
/// measured, so nothing can be a hair off.
bool _isImageIn(ImagePlane plane, GeoPoint point) {
  final map = plane.transform;
  if (point is SpaceImage &&
      point.transformSignature == map &&
      inPlaneOrSheet(point.imageOf, plane.source)) {
    return true;
  }
  return map.holdsInPlace(point) && inPlaneOrSheet(point, plane.source);
}

bool _definesAsLine(GeoPlane plane, GeoLine line) => switch (plane) {
  LinePointPlane(line: final host) => identical(host, line),
  _ => false,
};

/// Whether [point] is on the curved side of [solid], a cone or a
/// cylinder, **by construction** (intent 030): what a line of the side
/// asks of the point it goes through. Parent ties only and never
/// positions, as [onSphere] is, and sound and incomplete as it is.
///
/// - a point glued to the side;
/// - an end of the line of the side through such a point, on a rim;
/// - a cone's apex, where every line of its side ends.
///
/// A point of the base circle is on the rim too, and a meet of a line
/// with the solid may be on the side or on an end: neither is asked yet.
bool onSide(GeoPoint point, GeoRoundSolid solid) => switch (point) {
  PointOnSide(solid: final host) => identical(host, solid),
  SideLineEnd(point: final glued) => identical(glued.solid, solid),
  _ => solid is Cone && identical(solid.apex, point),
};

/// Whether [point] is on [sphere] **by construction** (intent 019): what
/// a tangent plane asks of the point it touches at. Parent ties only and
/// never positions, as [liesIn] is, and sound and incomplete as it is.
///
/// - a point the sphere is drawn through; a corner of the pyramid or the
///   prism it is around;
/// - where a line meets the sphere; a point glued to it;
/// - on a circle of the sphere, a plane's cut of it or its meet with
///   another sphere: glued to it, or an intersection on it;
/// - an adapter of a point that is;
/// - on the image of a sphere: the image, under the same map, of a point
///   that is on that sphere by one of the ties above that names it, and
///   such a point the map holds in place (intent 033).
bool onSphere(GeoPoint point, GeoSphere sphere) =>
    _onSphereByTie(point, sphere) || _isImageOn(point, sphere);

bool _onSphereByTie(GeoPoint point, GeoSphere sphere) =>
    _pointsOf(sphere).any((p) => identical(p, point)) ||
    sphere is CircumscribedSphere && _isCornerOf(sphere.solid, point) ||
    switch (point) {
      LineSphereIntersectionPoint(sphere: final met) => identical(met, sphere),
      PointOnSphere(sphere: final host) => identical(host, sphere),
      PointOnObject(:final curve) => isCircleOf(curve, sphere),
      IntersectionPoint(:final curve1, :final curve2) =>
        isCircleOf(curve1, sphere) || isCircleOf(curve2, sphere),
      ChartPoint(:final source) => onSphere(source, sphere),
      _ => false,
    };

/// Whether [point] is on [sphere] by the one theorem an image brings
/// (intent 033): **the image of a point of a sphere is a point of the
/// image of the sphere**, under every map of space there is here, a
/// dilation among them.
///
/// So there is a map and a sphere that [sphere] is the image of under it
/// ([isSphereImage]), and [point] is the image under that same map of a
/// point on that sphere, or is on that sphere and held in place by the
/// map. "The same map" is the signature, as for an `ImagePlane`.
///
/// The source's sphere is found from the source, by the ties that name
/// one ([_spheresNamedBy]). A point a sphere is drawn through, and a
/// corner of the solid it is around, need no theorem: the image sphere is
/// drawn through the image point.
bool _isImageOn(GeoPoint point, GeoSphere sphere) {
  final maps = <TransformSignature>[
    if (point is SpaceImage) point.transformSignature,
    // A point the map holds in place carries no signature: the sphere's
    // own points say what it may be the image by.
    for (final built in _builtOver(sphere))
      if (built is SpaceImage) built.transformSignature,
  ];
  final tried = <TransformSignature>{};
  for (final map in maps) {
    if (!tried.add(map)) {
      continue;
    }
    final source = point is SpaceImage && point.transformSignature == map
        ? point.imageOf
        : map.holdsInPlace(point)
        ? point
        : null;
    if (source != null &&
        _spheresNamedBy(source)
            .any((named) => isSphereImage(sphere, of: named, by: map))) {
      return true;
    }
  }
  return false;
}

/// The spheres [point] is on by a tie that names the sphere: glued to
/// it, where a line meets it, on a circle of it, or an adapter of such a
/// point.
Iterable<GeoSphere> _spheresNamedBy(GeoPoint point) => switch (point) {
  LineSphereIntersectionPoint(:final sphere) => [sphere],
  PointOnSphere(:final sphere) => [sphere],
  PointOnObject(:final curve) => _spheresOfCircle(curve),
  IntersectionPoint(:final curve1, :final curve2) => [
    ..._spheresOfCircle(curve1),
    ..._spheresOfCircle(curve2),
  ],
  ChartPoint(:final source) => _spheresNamedBy(source),
  _ => const [],
};

/// The spheres [curve] is a circle of ([isCircleOf]).
List<GeoSphere> _spheresOfCircle(GeoObject curve) => switch (curve) {
  SphereSectionCircle(:final sphere) => [sphere],
  SphereMeetCircle(:final plane) => [plane.sphere1, plane.sphere2],
  GreatCircleArc(:final sphere) => [sphere],
  _ => const [],
};

/// Whether [image] is the image of the sphere [of] under the map [by],
/// **by construction** (intent 033): the same kind, built over the
/// images under that map of what [of] is built over, one for one and in
/// order. It is how `TransformImages` builds the image of a sphere, which
/// has no image kind of its own.
///
/// - a sphere about a centre through a point, on a diameter, or through
///   four points: each point the image of the other's;
/// - a sphere of a stated radius: the centre the image of the other's,
///   and the radius the other's times what the map multiplies lengths by.
///   The product is compared exactly, being the expression the image was
///   built by;
/// - a sphere around or inside a pyramid or a prism: the base and the
///   apex, or the top, each the image of the other solid's.
///
/// Parent ties only, and sound and incomplete as [onSphere] is.
bool isSphereImage(
  GeoSphere image, {
  required GeoSphere of,
  required TransformSignature by,
}) {
  bool all(List<GeoPoint> images, List<GeoPoint> sources) {
    if (images.length != sources.length) {
      return false;
    }
    for (var i = 0; i < images.length; i++) {
      if (!_isPointImage(images[i], sources[i], by)) {
        return false;
      }
    }
    return true;
  }

  bool solid(GeoPolyhedron images, GeoPolyhedron sources) =>
      switch ((images, sources)) {
        (
          Pyramid(:final base, :final apex),
          Pyramid(base: final sourceBase, apex: final sourceApex),
        ) =>
          all([...base, apex], [...sourceBase, sourceApex]),
        (
          Prism(:final base, :final top),
          Prism(base: final sourceBase, top: final sourceTop),
        ) =>
          all([...base, top], [...sourceBase, sourceTop]),
        _ => false,
      };

  return switch ((image, of)) {
    (Sphere(), Sphere()) ||
    (DiameterSphere(), DiameterSphere()) ||
    (
      FourPointSphere(),
      FourPointSphere(),
    ) => all(_builtOver(image), _builtOver(of)),
    (
      FixedRadiusSphere(:final centre, :final radius),
      FixedRadiusSphere(centre: final sourceCentre, radius: final sourceRadius),
    ) =>
      _isPointImage(centre, sourceCentre, by) &&
          radius == sourceRadius * _lengthScale(by),
    (
      CircumscribedSphere(solid: final images),
      CircumscribedSphere(solid: final sources),
    ) ||
    (
      InscribedSphere(solid: final images),
      InscribedSphere(solid: final sources),
    ) => solid(images, sources),
    _ => false,
  };
}

/// Whether [image] is the image of [of] under [map]: an image point of
/// that signature over it, or the point itself where the map holds it in
/// place by construction.
bool _isPointImage(GeoPoint image, GeoPoint of, TransformSignature map) =>
    (image is SpaceImage &&
        image.transformSignature == map &&
        identical(image.imageOf, of)) ||
    (identical(image, of) && map.holdsInPlace(of));

/// What [map] multiplies every length by.
double _lengthScale(TransformSignature map) =>
    map.kind == SpaceTransformKind.homothety ? map.number!.abs() : 1;

/// The points [sphere] is built over, in the order its kind names them:
/// the ones it is drawn through, its centre, the base and the apex or
/// top of the pyramid or prism it is around or inside.
List<GeoPoint> _builtOver(GeoSphere sphere) => switch (sphere) {
  Sphere(:final centre, :final through) => [centre, through],
  FixedRadiusSphere(:final centre) => [centre],
  DiameterSphere() || FourPointSphere() => _pointsOf(sphere),
  CircumscribedSphere(:final solid) ||
  InscribedSphere(:final solid) => switch (solid) {
    Pyramid(:final base, :final apex) => [...base, apex],
    Prism(:final base, :final top) => [...base, top],
    _ => const [],
  },
  _ => const [],
};

/// The points [sphere] is drawn through.
List<GeoPoint> _pointsOf(GeoSphere sphere) => switch (sphere) {
  Sphere(:final through) => [through],
  DiameterSphere(:final point1, :final point2) => [point1, point2],
  FourPointSphere(:final points) => points,
  _ => const [],
};

/// Whether [curve] is a circle drawn on [sphere] by what it is: a plane's
/// cut of it, where it meets another sphere, or an arc of a great circle
/// of it.
bool isCircleOf(GeoObject curve, GeoSphere sphere) => switch (curve) {
  SphereSectionCircle(sphere: final cut) => identical(cut, sphere),
  SphereMeetCircle(:final plane) =>
    identical(plane.sphere1, sphere) || identical(plane.sphere2, sphere),
  GreatCircleArc(sphere: final on) => identical(on, sphere),
  _ => false,
};

/// Whether [point] is in [plane] — null being the base plane — either
/// on its sheet with a value there, or by construction ([liesIn]). What
/// a solid asks of each vertex of a base that needs a plane (intent 004,
/// milestone 3): exact, and asked again at every recompute, because a
/// point placed in a plane and then lifted has left it.
bool inPlaneOrSheet(GeoPoint point, GeoPlane? plane) {
  final sheet = point.sheet;
  if (plane == null) {
    return sheet.isBase && point.projPoint != null;
  }
  return liesIn(point, plane);
}

/// The planes of [objects] in which every one of [things] lies by
/// construction, [preferred] first when it is among them.
List<GeoPlane> planesHolding(
  Iterable<GeoObject> objects,
  List<GeoObject> things, {
  GeoPlane? preferred,
}) {
  final holding = [
    for (final object in objects)
      if (object is GeoPlane && things.every((t) => liesIn(t, object))) object,
  ];
  if (preferred != null && holding.remove(preferred)) {
    holding.insert(0, preferred);
  }
  return holding;
}

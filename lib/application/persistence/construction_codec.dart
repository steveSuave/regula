import '../../domain/construction/construction.dart';
import '../../domain/construction/document_kernel.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/construction/object_attributes.dart';
import '../../domain/construction/objects/angle_bisector_line.dart';
import '../../domain/construction/objects/apollonius_circle.dart';
import '../../domain/construction/objects/arc.dart';
import '../../domain/construction/objects/arc_angle.dart';
import '../../domain/construction/objects/area_measurement.dart';
import '../../domain/construction/objects/axis_rotated_point.dart';
import '../../domain/construction/objects/bifocal_conic.dart';
import '../../domain/construction/objects/central_reflection_point.dart';
import '../../domain/construction/objects/centroid.dart';
import '../../domain/construction/objects/chart_line.dart';
import '../../domain/construction/objects/chart_point.dart';
import '../../domain/construction/objects/circle_center.dart';
import '../../domain/construction/objects/circle_center_point.dart';
import '../../domain/construction/objects/circle_segment.dart';
import '../../domain/construction/objects/circumcenter.dart';
import '../../domain/construction/objects/circumscribed_sphere.dart';
import '../../domain/construction/objects/compass_circle.dart';
import '../../domain/construction/objects/cone.dart';
import '../../domain/construction/objects/cylinder.dart';
import '../../domain/construction/objects/diameter_circle.dart';
import '../../domain/construction/objects/diameter_sphere.dart';
import '../../domain/construction/objects/dihedral_angle.dart';
import '../../domain/construction/objects/distance_measurement.dart';
import '../../domain/construction/objects/expression_text.dart';
import '../../domain/construction/objects/face_area_measurement.dart';
import '../../domain/construction/objects/face_plane.dart';
import '../../domain/construction/objects/five_point_conic.dart';
import '../../domain/construction/objects/fixed_angle_line.dart';
import '../../domain/construction/objects/fixed_radius_circle.dart';
import '../../domain/construction/objects/fixed_radius_sphere.dart';
import '../../domain/construction/objects/focal_conic.dart';
import '../../domain/construction/objects/four_point_sphere.dart';
import '../../domain/construction/objects/free_point.dart';
import '../../domain/construction/objects/geo_sphere.dart';
import '../../domain/construction/objects/great_circle_arc.dart';
import '../../domain/construction/objects/great_circle_plane.dart';
import '../../domain/construction/objects/harmonic_conjugate_point.dart';
import '../../domain/construction/objects/homothetic_point.dart';
import '../../domain/construction/objects/image_plane.dart';
import '../../domain/construction/objects/incenter.dart';
import '../../domain/construction/objects/inscribed_circle.dart';
import '../../domain/construction/objects/inscribed_sphere.dart';
import '../../domain/construction/objects/intersection_point.dart';
import '../../domain/construction/objects/length_measurement.dart';
import '../../domain/construction/objects/line_angle.dart';
import '../../domain/construction/objects/line_distance_measurement.dart';
import '../../domain/construction/objects/line_plane_angle.dart';
import '../../domain/construction/objects/line_plane_distance_measurement.dart';
import '../../domain/construction/objects/line_plane_intersection_point.dart';
import '../../domain/construction/objects/line_point_plane.dart';
import '../../domain/construction/objects/line_solid_intersection_point.dart';
import '../../domain/construction/objects/line_sphere_intersection_point.dart';
import '../../domain/construction/objects/line_through_two_points.dart';
import '../../domain/construction/objects/locus.dart';
import '../../domain/construction/objects/midpoint.dart';
import '../../domain/construction/objects/nine_point_circle.dart';
import '../../domain/construction/objects/orthocenter.dart';
import '../../domain/construction/objects/parallel_line.dart';
import '../../domain/construction/objects/parallel_plane.dart';
import '../../domain/construction/objects/perpendicular_bisector_line.dart';
import '../../domain/construction/objects/perpendicular_line.dart';
import '../../domain/construction/objects/perpendicular_plane.dart';
import '../../domain/construction/objects/perpendicular_to_plane_line.dart';
import '../../domain/construction/objects/plane_distance_measurement.dart';
import '../../domain/construction/objects/plane_intersection_line.dart';
import '../../domain/construction/objects/plane_reflected_point.dart';
import '../../domain/construction/objects/plane_trace_line.dart';
import '../../domain/construction/objects/point_line_distance_measurement.dart';
import '../../domain/construction/objects/point_on_object.dart';
import '../../domain/construction/objects/point_on_side.dart';
import '../../domain/construction/objects/point_on_sphere.dart';
import '../../domain/construction/objects/point_plane_distance_measurement.dart';
import '../../domain/construction/objects/polar_line.dart';
import '../../domain/construction/objects/polygon.dart';
import '../../domain/construction/objects/polyhedron_part.dart';
import '../../domain/construction/objects/prism.dart';
import '../../domain/construction/objects/projection_point.dart';
import '../../domain/construction/objects/proportional_raised_point.dart';
import '../../domain/construction/objects/pyramid.dart';
import '../../domain/construction/objects/radical_axis_line.dart';
import '../../domain/construction/objects/raised_point.dart';
import '../../domain/construction/objects/ratio_apollonius_circle.dart';
import '../../domain/construction/objects/ray.dart';
import '../../domain/construction/objects/reflected_point.dart';
import '../../domain/construction/objects/rotated_point.dart';
import '../../domain/construction/objects/round_part.dart';
import '../../domain/construction/objects/round_section.dart';
import '../../domain/construction/objects/scaled_compass_circle.dart';
import '../../domain/construction/objects/section_corner.dart';
import '../../domain/construction/objects/section_polygon.dart';
import '../../domain/construction/objects/sector.dart';
import '../../domain/construction/objects/segment.dart';
import '../../domain/construction/objects/segment_ratio_point.dart';
import '../../domain/construction/objects/side_line_end.dart';
import '../../domain/construction/objects/slope_measurement.dart';
import '../../domain/construction/objects/solid_end_circle.dart';
import '../../domain/construction/objects/space_line_angle.dart';
import '../../domain/construction/objects/sphere.dart';
import '../../domain/construction/objects/sphere_center.dart';
import '../../domain/construction/objects/sphere_meet_circle.dart';
import '../../domain/construction/objects/sphere_meet_plane.dart';
import '../../domain/construction/objects/sphere_section_circle.dart';
import '../../domain/construction/objects/sphere_tangent_plane.dart';
import '../../domain/construction/objects/spherical_triangle.dart';
import '../../domain/construction/objects/stated_radius_circle.dart';
import '../../domain/construction/objects/surface_area_measurement.dart';
import '../../domain/construction/objects/tangent_line.dart';
import '../../domain/construction/objects/three_point_circle.dart';
import '../../domain/construction/objects/three_point_plane.dart';
import '../../domain/construction/objects/translated_point.dart';
import '../../domain/construction/objects/two_line_bisector_line.dart';
import '../../domain/construction/objects/vertex_angle.dart';
import '../../domain/construction/objects/volume_measurement.dart';
import '../../domain/construction/space_image.dart';
import '../../domain/construction/space_incidence.dart';
import '../../domain/math/rational.dart';
import '../../domain/math/vec2.dart';
import '../../domain/projective/complex.dart';
import '../../domain/projective/proj_point.dart';
import '../../domain/projective/space/side_parameter.dart';
import '../../domain/projective/space/sphere_parameter.dart';
import '../providers/document_settings_provider.dart';
import '../providers/viewport_provider.dart';

/// The newest schema this build writes and reads. Bump on any breaking
/// schema change and add a migration in [decodeDocument].
const int constructionFormatVersion = 4;

/// The oldest schema still decodable.
///
/// Version 1 is **permanent**: it is the format every document in the wild
/// was saved in, and `test/fixtures/` holds the corpus that says so. There
/// is no plan under which dropping it is acceptable.
const int minimumConstructionFormatVersion = 1;

/// The result of decoding a saved document: a freshly built [Construction]
/// (no listeners, geometry recomputed) plus the viewport, document settings
/// and kernel snapshots the file carried (defaults when the file had none).
class DecodedDocument {
  const DecodedDocument({
    required this.construction,
    required this.viewport,
    this.settings = const DocumentSettings(),
    this.kernel = const DocumentKernel(),
    this.repairedIntersections = const [],
    this.unrepairedIntersections = const [],
  });

  final Construction construction;
  final ViewportState viewport;
  final DocumentSettings settings;
  final DocumentKernel kernel;

  /// Ids of [IntersectionPoint]s the reader had to re-point because the
  /// document gave two of them the same ordered curve pair *and*
  /// `branchIndex` — see `_separateDuplicateBranches`. Empty for every
  /// well-formed document; non-empty means the file was written by a
  /// build that could collapse branches, and has now been healed.
  final List<String> repairedIntersections;

  /// Ids of duplicates the reader could *not* heal: the curve pair has
  /// no crossing left for them, so they arrive stacked on one and stay
  /// there. Re-pointing cannot fix a document holding more intersection
  /// points than its curves have crossings — only deleting the surplus
  /// can, and that is the user's call, not the decoder's.
  ///
  /// This is the honest remainder of [repairedIntersections], and it is
  /// the half that matters more: a repair the user need not know about
  /// against a defect they have to act on. Same shape as
  /// `GeometryChange.unmatched`, for the same reason.
  final List<String> unrepairedIntersections;

  /// Whether the open left anything the user should be told about.
  bool get hasIntersectionReport =>
      repairedIntersections.isNotEmpty || unrepairedIntersections.isNotEmpty;
}

/// Encodes [construction] and the current [viewport] into a JSON-encodable
/// map (see DECISIONS's persistence schema).
///
/// Objects are written in the construction's insertion order, which is a
/// topological order — [decodeDocument] relies on parents appearing before
/// their children.
///
/// The `version` stamped is the *lowest* schema that can read the result
/// back correctly, not [constructionFormatVersion] unconditionally — see
/// [_requiredVersion]. A document using nothing from v2 is therefore
/// written byte-identically to what a v1 build wrote, and stays openable
/// by one.
Map<String, dynamic> encodeDocument(
  Construction construction, {
  required ViewportState viewport,
  DocumentSettings settings = const DocumentSettings(),
}) {
  // The kernel is read off the construction rather than passed in: it is
  // an input to every metric recompute, so a caller able to encode a
  // document under a different absolute from the one its objects were
  // computed in could write a file that no longer describes its own
  // geometry.
  final kernel = construction.kernel;
  final document = <String, dynamic>{
    // Overwritten below, once the objects are in and the version can be
    // worked out. Written first so it keeps its place at the head of the
    // file — overwriting a key does not move it.
    'version': minimumConstructionFormatVersion,
    'viewport': <String, dynamic>{
      'pan': [viewport.pan.x, viewport.pan.y],
      'scale': viewport.scale,
      'rotation': viewport.rotation,
    },
    // Additive keys (absent → false on decode), so pre-36/45 apps ignore
    // them and pre-36/45 files need no version bump.
    'showAxes': settings.showAxes,
    'showGrid': settings.showGrid,
    'snapToGrid': settings.snapToGrid,
    // v2 hook (M-CK). Omitted while the kernel is the default one, which
    // is what keeps ordinary documents at version 1.
    if (!kernel.isDefault)
      'kernel': <String, dynamic>{
        'metric': kernel.metric.name,
        // v3, and only when it is not the canonical 1 — a unit-radius
        // hyperbolic document is exactly the v2 file it always was.
        if (!kernel.isUnitRadius) 'radius': kernel.radius,
      },
    'objects': [
      for (final object in construction.objects)
        // An adapter nothing was built on is scaffolding with no building:
        // it is left out, so a long session's leftovers do not accumulate
        // in the file (intent 004, milestone 2).
        if (!(object.isInternal &&
            construction
                .transitiveDependentsOf(object.id)
                .every((id) => construction.byId(id)?.isInternal ?? true)))
          _encodeObject(object),
    ],
  };
  document['version'] = requiredFormatVersion(document);
  return document;
}

/// The lowest format version that reads an encoded [document] back
/// *correctly* — the only honest thing to stamp a file with.
///
/// Both v2 features are ones a v1 reader would not error on but would
/// silently misread: it ignores an unknown `kernel` block and draws
/// Euclidean geometry, and it ignores a homogeneous param and falls back
/// to a default. Refusing the file is the whole value of the stamp, so a
/// document using either is v2 and everything else stays v1. Additive keys
/// a v1 reader can *safely* ignore (viewport rotation, the display flags)
/// are deliberately not on this list — that is the distinction the version
/// field exists to draw, and why not every schema addition bumps it.
///
/// **v3 is the kernel's `radius`** (Phase 131), and it is on the list for
/// the same reason the block itself is. A v2 reader skips the key and
/// reads the document at radius 1 — the *geometry* it lands in is right,
/// since the radius is a chart scale rather than a geometry, but every
/// point of a figure drawn at radius 200 is then outside the plane and
/// the whole document computes undefined. A file that draws as nothing is
/// a misread, not a graceful degradation. A hyperbolic document at the
/// canonical radius is still exactly the v2 file it always was.
///
/// **v4 is space content** (intent 004, milestone 2): a plane, a line or
/// point that planes give, or a free point's height `h`. A v3 reader skips the key and reads the point in its
/// plane, so a pyramid's apex is drawn on its base and everything built
/// on the apex is drawn with it — a misread. A document with no lifted
/// point is the file it always was.
int requiredFormatVersion(Map<String, dynamic> document) {
  if (_hasSpaceContent(document)) {
    return 4;
  }
  final kernel = document['kernel'];
  if (kernel is Map<String, dynamic> && kernel.containsKey('radius')) {
    return 3;
  }
  if (document.containsKey('kernel')) {
    return 2;
  }
  final objects = document['objects'];
  if (objects is List) {
    for (final object in objects) {
      if (object is! Map<String, dynamic>) {
        continue;
      }
      final params = object['params'];
      if (params is Map<String, dynamic> && params.values.any(_isHomogeneous)) {
        return 2;
      }
    }
  }
  return minimumConstructionFormatVersion;
}

/// Decodes a document produced by [encodeDocument].
///
/// Throws [FormatException] — never [ArgumentError] or [TypeError] — for
/// anything wrong with the file: missing/newer version, malformed fields,
/// unknown object types, unknown or ill-typed parents, duplicate ids.
/// Callers (File > Open) can therefore show one dialog for any bad file.
DecodedDocument decodeDocument(Map<String, dynamic> json) {
  final version = json['version'];
  if (version is! int) {
    throw const FormatException('Missing or invalid "version" field');
  }
  if (version > constructionFormatVersion) {
    throw FormatException(
      'File format version $version is newer than this app understands '
      '(latest known: $constructionFormatVersion)',
    );
  }
  if (version < minimumConstructionFormatVersion) {
    throw FormatException('Invalid file format version $version');
  }
  // v1 → v2 → v3 needs no rewriting: each version only *adds* a key — the
  // kernel block and homogeneous params, then the kernel's radius — and
  // an older file has none of them, so the readers below land on the same
  // defaults that file meant. The migration such as it is lives in those
  // defaults, and `test/fixtures/` is its corpus.
  final viewport = _decodeViewport(json['viewport']);
  final settings = DocumentSettings(
    showAxes: _decodeSettingFlag(json, 'showAxes'),
    showGrid: _decodeSettingFlag(json, 'showGrid'),
    snapToGrid: _decodeSettingFlag(json, 'snapToGrid'),
  );
  final kernel = _decodeKernel(json['kernel']);
  final objectsJson = json['objects'];
  if (objectsJson is! List) {
    throw const FormatException('Missing or invalid "objects" list');
  }
  final construction = Construction(kernel: kernel);
  for (final entry in objectsJson) {
    if (entry is! Map<String, dynamic>) {
      throw const FormatException('Every object must be a JSON object');
    }
    try {
      final object = _decodeObject(entry, construction);
      // A planar kind computes in one sheet's coordinates. Parents on
      // different sheets would hand it numbers from two charts, and it
      // would compute with them: a document that says so is malformed.
      // The kinds that need no plane (and the kinds of space) carry
      // their own value and are exempt.
      if (!object.sheet.exists && !_needsNoSheet(object)) {
        throw FormatException(
          'Object "${object.id}": its parents are not in one plane',
        );
      }
      construction.add(object);
    } on ArgumentError catch (error) {
      // Constructor/graph validation (bad branch index, self-intersection,
      // duplicate id, …) — a malformed file, not a programming error.
      throw FormatException('Object "${entry['id']}": ${error.message}');
    }
  }
  // A loaded document is between gestures: its kernel origin goes near the
  // figure before anything reads a crossing (intent 025).
  construction.settleKernelOrigin();
  final separated = _separateDuplicateBranches(construction);
  return DecodedDocument(
    construction: construction,
    viewport: viewport,
    settings: settings,
    kernel: kernel,
    repairedIntersections: separated.repaired,
    unrepairedIntersections: separated.unrepaired,
  );
}

/// Re-points any [IntersectionPoint]s that arrive sharing an ordered
/// curve pair *and* a `branchIndex`, returning the ids it moved and the
/// ids it could not. Both empty for every well-formed document, which is
/// all of `test/fixtures/`.
///
/// Two such points are the **same intersection by construction**: they
/// resolve to the same candidate on every recompute, for ever, and no
/// drag can separate them. What the user sees is two points stacked on
/// one crossing while another crossing sits empty — and tapping the empty
/// one builds yet another point, so they accumulate. A pre-Phase-120c
/// build could write this (adoption collapsed indices, and the tool
/// deduped only within one parent order), and once written it is
/// permanent: the corruption is in the data, not in the engine that
/// reads it.
///
/// So the reader heals it. Each duplicate after the first takes the
/// lowest crossing of that pair nobody holds, which restores the user's
/// evident intent — one object per crossing, which is what they tapped.
/// When the pair has no free crossing left the extra point keeps its
/// index and stays a duplicate: a document holding *more* intersection
/// points than the two curves have crossings cannot be repaired by
/// re-pointing at all, only by deleting the surplus, and dropping an
/// object the user made is not the decoder's call.
///
/// **This is a repair, not a migration.** It is not a format change and
/// carries no version implications — a v1 reader and a v2 reader disagree
/// about nothing here, they simply both read a document that should never
/// have been written. Re-encoding after a repair writes the separated
/// indices, so opening and saving fixes the file for good.
/// Occupancy is judged per curve *pair*, and one index names one crossing
/// across every point on it: [IntersectionPoint] stores its pair in
/// canonical order whichever way round the file names it (Phase 120c), so
/// the two orderings' incompatible numberings — the reason the reported
/// document holds points on both orderings of one conic pair — are
/// reconciled before this runs. Canonicalizing an old file's reversed pair
/// can itself land two points on one crossing, which is the case this
/// repair then separates.
({List<String> repaired, List<String> unrepaired}) _separateDuplicateBranches(
  Construction construction,
) {
  final candidatesOf = <String, List<ProjPoint>>{};
  final taken = <String, Set<int>>{};
  final repaired = <String>[];
  final unrepaired = <String>[];

  // Pass 1: which crossing each point claims, and who claimed it first.
  // Two passes, because a one-pass repair can re-point a duplicate onto a
  // crossing that a *later* point legitimately holds — which is not a
  // repair, just a different collision.
  final claims = <IntersectionPoint, String>{};
  for (final object in construction.objects) {
    if (object is! IntersectionPoint) {
      continue;
    }
    final key = '${object.curve1.id} ${object.curve2.id}';
    final candidates = candidatesOf.putIfAbsent(
      key,
      () => intersectionCandidates(
        object.curve1,
        object.curve2,
        absolute: construction.kernel.absolute,
      ),
    );
    if (object.branchIndex >= candidates.length) {
      continue;
    }
    claims[object] = key;
    taken.putIfAbsent(key, () => <int>{}).add(object.branchIndex);
  }

  // Pass 2: the first claimant of each crossing keeps it; every later one
  // moves to a crossing of that pair nobody claimed at all.
  final settled = <String, Set<int>>{};
  for (final entry in claims.entries) {
    final object = entry.key;
    final key = entry.value;
    final held = settled.putIfAbsent(key, () => <int>{});
    if (held.add(object.branchIndex)) {
      continue;
    }
    var moved = false;
    for (var i = 0; i < candidatesOf[key]!.length; i++) {
      if (taken[key]!.contains(i) || !held.add(i)) {
        continue;
      }
      construction.setIntersectionBranch(object.id, i);
      repaired.add(object.id);
      moved = true;
      break;
    }
    // No free crossing on this pair. The point stays where the file put
    // it — stacked on a crossing another point already holds, which no
    // drag can separate — and is reported rather than hidden, because
    // the only remaining fix is one the user has to choose.
    if (!moved) {
      unrepaired.add(object.id);
    }
  }
  return (repaired: repaired, unrepaired: unrepaired);
}

/// The document's kernel block (DECISIONS §M-CK): absent → Euclidean, which is
/// what every v1 document is.
///
/// **The second guard is gone as of Phase 126** — hyperbolic and elliptic
/// documents load, which is what the milestone was for. The first stays
/// and always will: an *unknown* metric name is refused rather than
/// approximated, because drawing a document in a geometry other than its
/// own is precisely the failure the version stamp was bought to prevent,
/// and it would be no less wrong for happening inside the build that
/// understands the key.
///
/// Lifting the refusal was gated on the tool layer taking the document's
/// absolute (`ToolInput.absolute`), not on the kernels being finished:
/// while the tools were on the Euclidean default, loading such a document
/// meant every crossing the user tapped wrote an address into the file
/// that named a different crossing on reload.
DocumentKernel _decodeKernel(Object? json) {
  if (json == null) {
    return const DocumentKernel();
  }
  if (json is! Map<String, dynamic>) {
    throw const FormatException('Invalid "kernel"');
  }
  final metricName = json['metric'];
  if (metricName == null) {
    return const DocumentKernel();
  }
  if (metricName is! String) {
    throw const FormatException('Invalid "kernel" metric');
  }
  final metric = FundamentalConic.byName(metricName);
  if (metric == null) {
    throw FormatException('Unknown "kernel" metric "$metricName"');
  }
  return DocumentKernel(metric: metric, radius: _decodeRadius(json['radius']));
}

/// The kernel block's `radius` (Phase 131): absent → 1, the canonical
/// normalization every document before v3 is in.
///
/// Refused rather than clamped when it is not a positive finite number,
/// for `_decodeKernel`'s reason: a document drawn in a plane other than
/// its own is the failure the version stamp was bought to prevent, and a
/// silently corrected radius is exactly that failure with a smaller
/// number attached.
double _decodeRadius(Object? json) {
  if (json == null) {
    return 1;
  }
  if (json is! num) {
    throw const FormatException('Invalid "kernel" radius');
  }
  final radius = json.toDouble();
  if (!radius.isFinite || radius <= 0) {
    throw FormatException('Invalid "kernel" radius $radius (must be > 0)');
  }
  return radius;
}

/// A document-settings flag that pre-36/45 files legitimately lack: false
/// when absent, [FormatException] when present but not a boolean.
bool _decodeSettingFlag(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return false;
  }
  if (value is! bool) {
    throw FormatException('Invalid "$key" (expected a boolean)');
  }
  return value;
}

/// The circle of a cylinder's far end, or a format error when [plane]
/// is not one: the constructor's own check, said as a bad file.
SolidEndCircle _solidEndCircle(
  String id,
  FacePlane plane,
  ObjectAttributes attributes,
) {
  if (plane.solid is! Cylinder || plane.face != Cylinder.farEnd) {
    throw FormatException(
      'Object "$id": an end circle needs the far end of a cylinder',
    );
  }
  return SolidEndCircle(id: id, plane: plane, attributes: attributes);
}

/// The plane of a great-circle arc, whose ends must be points of its
/// sphere by construction (intent 031): the arc's radius is the sphere's,
/// so an end that is anywhere else would be off the arc drawn to it.
GreatCirclePlane _greatCirclePlane(
  String id,
  GeoSphere sphere,
  GeoPoint start,
  GeoPoint end, {
  required bool long,
}) {
  if (!onSphere(start, sphere) || !onSphere(end, sphere)) {
    throw FormatException(
      'Object "$id": the ends of a great-circle arc must be points of '
      'its sphere',
    );
  }
  return GreatCirclePlane(
    id: id,
    sphere: sphere,
    start: start,
    end: end,
    long: long,
  );
}

/// A triangle on a sphere from a file: its three arcs must close.
SphericalTriangle _sphericalTriangle(
  String id,
  List<GreatCircleArc> sides,
  ObjectAttributes attributes,
) {
  if (SphericalTriangle.cornersOf(sides) == null) {
    throw FormatException(
      'Object "$id": a triangle on a sphere needs three arcs of one '
      'sphere that close',
    );
  }
  return SphericalTriangle(id: id, sides: sides, attributes: attributes);
}

/// An angle between two arcs from a file: the second must share the end
/// of the first the angle is at.
ArcAngle _arcAngle(
  String id,
  GreatCircleArc arc1,
  GreatCircleArc arc2, {
  required bool atEnd,
  required ObjectAttributes attributes,
}) {
  if (identical(arc1, arc2) || !arc2.hasEnd(atEnd ? arc1.end : arc1.start)) {
    throw FormatException(
      'Object "$id": an angle between two arcs needs two arcs that share '
      'the end it is at',
    );
  }
  return ArcAngle(
    id: id,
    arc1: arc1,
    arc2: arc2,
    atEnd: atEnd,
    attributes: attributes,
  );
}

/// Whether [object] has a value with no sheet: the kinds of space, and
/// the five planar kinds that follow their parents there.
bool _needsNoSheet(GeoObject object) =>
    // A text computes nothing across its references by itself: each
    // accessor reads its own arguments in their sheet when they share
    // one and in space when they do not (intent 017, `GeoObjectEnv`).
    // Before that the app could make a text that named a solid or a
    // raised point and this check then refused the file it had saved.
    object is GeoText ||
    object is GeoPlane ||
    object is GeoSolid ||
    object is PerpendicularToPlaneLine ||
    object is LinePlaneIntersectionPoint ||
    object is LineSphereIntersectionPoint ||
    object is PointOnSphere ||
    object is PointOnSide ||
    object is SideLineEnd ||
    object is LineSolidIntersectionPoint ||
    object is SphereCenter ||
    object is RaisedPoint ||
    object is ProportionalRaisedPoint ||
    object is PlaneIntersectionLine ||
    object is Segment ||
    object is Ray ||
    object is LineThroughTwoPoints ||
    object is Midpoint ||
    object is ParallelLine ||
    // Milestone 3: a loop and a translation need no plane, and a glued
    // point lives on its host line wherever that is.
    object is Polygon ||
    object is TranslatedPoint ||
    // Intent 026: the image of a point under a map of space is read
    // from its parents' places in space when they share no sheet.
    object is SpaceImage ||
    (object is PointOnObject && object.curve is GeoLine) ||
    // Milestone 4: an angle at a vertex is read from three points
    // wherever they are, and the angles of space have no sheet.
    object is VertexAngle ||
    object is DistanceMeasurement ||
    object is PointPlaneDistanceMeasurement ||
    object is LineDistanceMeasurement ||
    // Intent 017: a point's distance to a line is read in their sheet
    // when they share one and in space when they do not, and the two
    // distances to a plane have no sheet.
    object is PointLineDistanceMeasurement ||
    object is PlaneDistanceMeasurement ||
    object is LinePlaneDistanceMeasurement ||
    object is AreaMeasurement ||
    object is FaceAreaMeasurement ||
    object is VolumeMeasurement ||
    object is SurfaceAreaMeasurement ||
    object is SpaceLineAngle ||
    object is ArcAngle ||
    object is SphericalTriangle ||
    object is LinePlaneAngle ||
    object is DihedralAngle;

/// The object types that exist only in space. A v3 reader refuses an
/// unknown type outright, so these would be safe at any stamp — but a
/// document holding one is a space document, and saying so in the
/// version is what lets a reader decide before it starts.
const Set<String> _spaceTypes = {
  'ThreePointPlane',
  'LinePointPlane',
  'PerpendicularPlane',
  'ParallelPlane',
  'PerpendicularToPlaneLine',
  'LinePlaneIntersectionPoint',
  'PlaneIntersectionLine',
  'RaisedPoint',
  'Pyramid',
  'SectionPolygon',
  'FacePlane',
  'Prism',
  'ProportionalRaisedPoint',
  'ChartPoint',
  'ChartLine',
  'PlaneTraceLine',
  'SpaceLineAngle',
  'LinePlaneAngle',
  'DihedralAngle',
  'PointPlaneDistanceMeasurement',
  'LineDistanceMeasurement',
  'PlaneDistanceMeasurement',
  'LinePlaneDistanceMeasurement',
  'FaceAreaMeasurement',
  'VolumeMeasurement',
  'SurfaceAreaMeasurement',
  'Sphere',
  'FourPointSphere',
  'DiameterSphere',
  'FixedRadiusSphere',
  'CircumscribedSphere',
  'InscribedSphere',
  'SphereCenter',
  'SphereTangentPlane',
  'SphereMeetPlane',
  'SphereMeetCircle',
  'LineSphereIntersectionPoint',
  'PointOnSphere',
  'PointOnSide',
  'SideLineEnd',
  'SphereSectionCircle',
  'GreatCirclePlane',
  'GreatCircleArc',
  'SphericalTriangle',
  'ArcAngle',
  'Cone',
  'Cylinder',
  'SolidEndCircle',
  'RoundSection',
  'LineSolidIntersectionPoint',
  'SectionCorner',
  'ImagePlane',
  'PlaneReflectedPoint',
  'AxisRotatedPoint',
  'PolyhedronPart',
  'RoundPart',
};

/// Whether an encoded [document] holds anything a planar reader would
/// misread: see [requiredFormatVersion].
bool _hasSpaceContent(Map<String, dynamic> document) {
  final objects = document['objects'];
  if (objects is! List) {
    return false;
  }
  for (final object in objects) {
    if (object is! Map<String, dynamic>) {
      continue;
    }
    final params = object['params'];
    if (object['type'] == 'FreePoint' &&
        params is Map<String, dynamic> &&
        params.containsKey('h')) {
      return true;
    }
    if (_spaceTypes.contains(object['type'])) {
      return true;
    }
  }
  return false;
}

Map<String, dynamic> _encodeObject(GeoObject object) {
  final (String type, Map<String, Object?> params) = switch (object) {
    FreePoint(:final chartPosition, :final height) => (
      'FreePoint',
      {
        'x': chartPosition.x,
        'y': chartPosition.y,
        // Written only when the point is lifted, so a planar document's
        // bytes do not change (requirement 13 of milestone 2).
        if (height != 0) 'h': height,
      },
    ),
    // A raised point's height is the number the lift handle sets; the
    // plane it is measured over, when it is not the base plane, is its
    // last parent (intent 004, milestone 3).
    RaisedPoint(:final height) => ('RaisedPoint', {'h': height}),
    ProportionalRaisedPoint(:final factor) => (
      'ProportionalRaisedPoint',
      {'factor': factor},
    ),
    Midpoint() => ('Midpoint', const {}),
    SegmentRatioPoint(:final ratio) => ('SegmentRatioPoint', {'ratio': ratio}),
    PointOnObject(:final parameter) => (
      'PointOnObject',
      {'parameter': parameter},
    ),
    // `branchIndex` is a **seed**, not an identity: it addresses the
    // canonical candidate order at load time, and from Phase 116 on a
    // drag re-derives it at every pass end (adoption), so what is saved
    // is the canonical address of whatever root tracing was holding. It
    // means the same thing in v1 and v2 files — v1 documents were written
    // by a build that only ever had canonical order — which is why v1
    // needs no rewriting here.
    IntersectionPoint(:final branchIndex) => (
      'IntersectionPoint',
      {'branchIndex': branchIndex},
    ),
    ReflectedPoint() => ('ReflectedPoint', const {}),
    ProjectionPoint() => ('ProjectionPoint', const {}),
    HomotheticPoint(:final ratio) => ('HomotheticPoint', {'ratio': ratio}),
    HarmonicConjugatePoint() => ('HarmonicConjugatePoint', const {}),
    CentralReflectionPoint() => ('CentralReflectionPoint', const {}),
    PlaneReflectedPoint() => ('PlaneReflectedPoint', const {}),
    AxisRotatedPoint(:final angle) => ('AxisRotatedPoint', {'angle': angle}),
    RotatedPoint(:final angle) => ('RotatedPoint', {'angle': angle}),
    TranslatedPoint() => ('TranslatedPoint', const {}),
    Centroid() => ('Centroid', const {}),
    Orthocenter() => ('Orthocenter', const {}),
    Incenter() => ('Incenter', const {}),
    Circumcenter() => ('Circumcenter', const {}),
    CircleCenter() => ('CircleCenter', const {}),
    LineThroughTwoPoints() => ('LineThroughTwoPoints', const {}),
    Segment() => ('Segment', const {}),
    Ray() => ('Ray', const {}),
    PerpendicularLine() => ('PerpendicularLine', const {}),
    ParallelLine() => ('ParallelLine', const {}),
    ThreePointPlane() => ('ThreePointPlane', const {}),
    LinePointPlane() => ('LinePointPlane', const {}),
    PerpendicularPlane() => ('PerpendicularPlane', const {}),
    ParallelPlane() => ('ParallelPlane', const {}),
    // The image of a plane (intent 026). Its parents are the plane, when
    // it is not the base plane, and then what the map is read from; the
    // kind of map says how many those are, so no key says whether the
    // first parent is the source. An additive kind: an older reader
    // refuses the unknown type.
    ImagePlane(:final transform) => (
      'ImagePlane',
      {'transform': transform.kind.name, 'number': ?transform.number},
    ),
    PerpendicularToPlaneLine() => ('PerpendicularToPlaneLine', const {}),
    LinePlaneIntersectionPoint() => ('LinePlaneIntersectionPoint', const {}),
    PlaneIntersectionLine() => ('PlaneIntersectionLine', const {}),
    ChartPoint() => ('ChartPoint', const {}),
    ChartLine() => ('ChartLine', const {}),
    PlaneTraceLine() => ('PlaneTraceLine', const {}),
    AngleBisectorLine() => ('AngleBisectorLine', const {}),
    PerpendicularBisectorLine() => ('PerpendicularBisectorLine', const {}),
    TwoLineBisectorLine(:final branch) => (
      'TwoLineBisectorLine',
      {'branch': branch},
    ),
    TangentLine(:final branch) => ('TangentLine', {'branch': branch}),
    PolarLine() => ('PolarLine', const {}),
    RadicalAxisLine() => ('RadicalAxisLine', const {}),
    CircleCenterPoint() => ('CircleCenterPoint', const {}),
    DiameterCircle() => ('DiameterCircle', const {}),
    ThreePointCircle() => ('ThreePointCircle', const {}),
    NinePointCircle() => ('NinePointCircle', const {}),
    InscribedCircle() => ('InscribedCircle', const {}),
    ApolloniusCircle() => ('ApolloniusCircle', const {}),
    // The five parents determine the conic, so it stores no params — and
    // therefore needs no version bump (DECISIONS §"The version field is a
    // requirement, not a build number"): a v1 reader refuses the unknown
    // type outright rather than misreading it, which is exactly what the
    // stamp would have bought.
    FivePointConic() => ('FivePointConic', const {}),
    // Both metric conics carry the one number that is not in their
    // parents. Ordinary params, so still a v1 document: see the note on
    // `FivePointConic` above.
    FocalConic(:final eccentricity) => (
      'FocalConic',
      {'eccentricity': eccentricity},
    ),
    BifocalConic(:final difference) => (
      'BifocalConic',
      {'difference': difference},
    ),
    CompassCircle() => ('CompassCircle', const {}),
    FixedRadiusCircle(:final radius) => (
      'FixedRadiusCircle',
      {'radius': radius},
    ),
    // The constant-stating carriers (Phase 182). Their exact rational
    // params ride as canonical `n` / `n/d` strings — a double would
    // betray the statement the kind exists to make. Additive kinds, so
    // still a v1 document: a v1 reader refuses an unknown type outright
    // rather than misreading it — see the note on `FivePointConic`.
    FixedAngleLine(:final turn) => ('FixedAngleLine', {'turn': '$turn'}),
    StatedRadiusCircle(:final radius) => (
      'StatedRadiusCircle',
      {'radius': '$radius'},
    ),
    ScaledCompassCircle(:final factor) => (
      'ScaledCompassCircle',
      {'factor': '$factor'},
    ),
    RatioApolloniusCircle(:final ratio) => (
      'RatioApolloniusCircle',
      {'ratio': '$ratio'},
    ),
    // Before Arc, which it is.
    CircleSegment() => ('CircleSegment', const {}),
    Arc() => ('Arc', const {}),
    Sector() => ('Sector', const {}),
    Polygon() => ('Polygon', const {}),
    // A solid stores nothing: its parents are the base in order, then
    // the apex or top, then the base's plane when that is not the base
    // plane (intent 004, milestone 3).
    Pyramid() => ('Pyramid', const {}),
    // The round solids (milestone 5). A sphere's parents are its centre
    // and the point on it; a line's meet with one stores which of the
    // two it is; a plane's cut of one has the plane first, and no plane
    // when it is the base plane.
    Sphere() => ('Sphere', const {}),
    // The other ways to a sphere (intent 019), told apart by type: their
    // parents are what each was given, and only a radius is stored.
    FourPointSphere() => ('FourPointSphere', const {}),
    CircumscribedSphere() => ('CircumscribedSphere', const {}),
    InscribedSphere() => ('InscribedSphere', const {}),
    DiameterSphere() => ('DiameterSphere', const {}),
    FixedRadiusSphere(:final radius) => (
      'FixedRadiusSphere',
      {'radius': radius},
    ),
    SphereCenter() => ('SphereCenter', const {}),
    SphereTangentPlane() => ('SphereTangentPlane', const {}),
    // Two spheres' plane, and their circle, whose parent is the plane.
    SphereMeetPlane() => ('SphereMeetPlane', const {}),
    SphereMeetCircle() => ('SphereMeetCircle', const {}),
    LineSphereIntersectionPoint(:final branch) => (
      'LineSphereIntersectionPoint',
      {'branch': branch},
    ),
    // One complex number and the pole it is read from (intent 022).
    PointOnSphere(:final parameter) => (
      'PointOnSphere',
      {'re': parameter.u.re, 'im': parameter.u.im, 'pole': parameter.pole},
    ),
    // An angle round the axis and a share of the height (intent 030).
    PointOnSide(:final parameter) => (
      'PointOnSide',
      {'angle': parameter.angle, 'along': parameter.along},
    ),
    SideLineEnd(:final far) => ('SideLineEnd', {'far': far}),
    LineSolidIntersectionPoint(:final branch) => (
      'LineSolidIntersectionPoint',
      {'branch': branch},
    ),
    SphereSectionCircle() => ('SphereSectionCircle', const {}),
    // An arc of a great circle is its plane's one child; the plane has
    // the sphere and the two ends, and whether the arc at rest is the
    // longer one (intent 031).
    GreatCirclePlane(:final long) => ('GreatCirclePlane', {'long': long}),
    GreatCircleArc() => ('GreatCircleArc', const {}),
    // A triangle on a sphere is its three arcs; an angle between two
    // arcs says which end of the first it is at, since two arcs can
    // share both (intent 031, stage B).
    SphericalTriangle() => ('SphericalTriangle', const {}),
    ArcAngle(:final atEnd) => ('ArcAngle', {'atEnd': atEnd}),
    // A cone's parents are its base circle and its apex, a cylinder's
    // its base circle and the centre of its far end; the far end's
    // circle has the face plane it is drawn in.
    Cone() => ('Cone', const {}),
    Cylinder() => ('Cylinder', const {}),
    SolidEndCircle() => ('SolidEndCircle', const {}),
    RoundSection() => ('RoundSection', const {}),
    // A corner of a section stores where on the solid it is (intent
    // 020): the kind of place, and its two numbers.
    SectionCorner(:final name) => (
      'SectionCorner',
      {
        'place': name.place.name,
        'at': [name.a, name.b],
      },
    ),
    SectionPolygon() => ('SectionPolygon', const {}),
    FacePlane(:final face) => ('FacePlane', {'face': face}),
    // A part of a solid stores which side of its plane it is (intent
    // 021). An additive kind: an older reader refuses the unknown type.
    PolyhedronPart(:final side) => ('PolyhedronPart', {'side': side}),
    RoundPart(:final side) => ('RoundPart', {'side': side}),
    Prism() => ('Prism', const {}),
    DistanceMeasurement() => ('DistanceMeasurement', const {}),
    PointPlaneDistanceMeasurement() => (
      'PointPlaneDistanceMeasurement',
      const {},
    ),
    LineDistanceMeasurement() => ('LineDistanceMeasurement', const {}),
    PointLineDistanceMeasurement() => (
      'PointLineDistanceMeasurement',
      const {},
    ),
    PlaneDistanceMeasurement() => ('PlaneDistanceMeasurement', const {}),
    LinePlaneDistanceMeasurement() => (
      'LinePlaneDistanceMeasurement',
      const {},
    ),
    // Parents carry the expression references; decode re-binds them by
    // zipping the content's referenceNames (unique, first-occurrence
    // order — the TextTemplate contract) with the parents list.
    ExpressionText(:final content, :final anchor) => (
      'ExpressionText',
      {'content': content, 'x': anchor.x, 'y': anchor.y},
    ),
    AreaMeasurement() => ('AreaMeasurement', const {}),
    FaceAreaMeasurement(:final face) => ('FaceAreaMeasurement', {'face': face}),
    VolumeMeasurement() => ('VolumeMeasurement', const {}),
    SurfaceAreaMeasurement(:final lateral) => (
      'SurfaceAreaMeasurement',
      {'lateral': lateral},
    ),
    LengthMeasurement() => ('LengthMeasurement', const {}),
    SlopeMeasurement() => ('SlopeMeasurement', const {}),
    Locus(:final sampleCount, :final center, :final halfSpan) => (
      'Locus',
      {'sampleCount': sampleCount, 'center': center, 'halfSpan': halfSpan},
    ),
    VertexAngle() => ('VertexAngle', const {}),
    // The angles of space (intent 004, milestone 4). Only a dihedral
    // stores anything: which of the four wedges it is.
    SpaceLineAngle() => ('SpaceLineAngle', const {}),
    LinePlaneAngle() => ('LinePlaneAngle', const {}),
    DihedralAngle(:final side1, :final side2) => (
      'DihedralAngle',
      {'side1': side1, 'side2': side2},
    ),
    // Absent sign params = legacy always-acute mode, so pre-31 saves
    // round-trip byte-identically.
    LineAngle(:final sign1, :final sign2) => (
      'LineAngle',
      {'sign1': ?sign1, 'sign2': ?sign2},
    ),
    // The round-trip codec test instantiates every concrete kind, so a new
    // object type missing here fails in CI, not in a user's save.
    _ => throw UnsupportedError(
      'No codec for object type ${object.runtimeType}',
    ),
  };
  return <String, dynamic>{
    'id': object.id,
    'type': type,
    'parents': [for (final parent in object.parents) parent.id],
    'params': params,
    'attributes': object.attributes.toJson(),
  };
}

GeoObject _decodeObject(Map<String, dynamic> json, Construction construction) {
  final id = json['id'];
  if (id is! String || id.isEmpty) {
    throw const FormatException('Object with missing or invalid "id"');
  }
  final type = json['type'];
  if (type is! String) {
    throw FormatException('Object "$id": missing "type"');
  }
  final parentsJson = json['parents'];
  if (parentsJson is! List) {
    throw FormatException('Object "$id": missing "parents" list');
  }
  final parents = <GeoObject>[
    for (final parentId in parentsJson)
      _resolveParent(id, parentId, construction),
  ];
  final rawParams = json['params'];
  final params = rawParams is Map<String, dynamic>
      ? rawParams
      : const <String, dynamic>{};
  final attributes = _decodeAttributes(id, json['attributes']);

  GeoPoint point(int index) => _typedParent<GeoPoint>(id, parents, index);
  GeoLine line(int index) => _typedParent<GeoLine>(id, parents, index);
  GeoCircle circle(int index) => _typedParent<GeoCircle>(id, parents, index);
  GeoObject any(int index) => _typedParent<GeoObject>(id, parents, index);
  GeoPlane plane(int index) => _typedParent<GeoPlane>(id, parents, index);

  // A solid's parents: the base loop, the apex or top, and last a plane
  // when the base is not in the base plane.
  ({List<GeoPoint> base, GeoPoint over, GeoPlane? plane}) solidParents() {
    final hasPlane = parents.isNotEmpty && parents.last is GeoPlane;
    final count = parents.length - (hasPlane ? 1 : 0);
    if (count < 4) {
      throw FormatException(
        'Object "$id": a solid needs a base of 3 points and one more',
      );
    }
    return (
      base: [for (var i = 0; i < count - 1; i++) point(i)],
      over: point(count - 1),
      plane: hasPlane ? plane(parents.length - 1) : null,
    );
  }

  return switch (type) {
    'FacePlane' => FacePlane(
      id: id,
      solid: _typedParent<GeoSolid>(id, parents, 0),
      face: _intParam(id, params, 'face'),
    ),
    'Sphere' => Sphere(
      id: id,
      centre: point(0),
      through: point(1),
      attributes: attributes,
    ),
    'FourPointSphere' => FourPointSphere(
      id: id,
      point1: point(0),
      point2: point(1),
      point3: point(2),
      point4: point(3),
      attributes: attributes,
    ),
    'CircumscribedSphere' => CircumscribedSphere(
      id: id,
      solid: _typedParent<GeoPolyhedron>(id, parents, 0),
      attributes: attributes,
    ),
    'InscribedSphere' => InscribedSphere(
      id: id,
      solid: _typedParent<GeoPolyhedron>(id, parents, 0),
      attributes: attributes,
    ),
    'DiameterSphere' => DiameterSphere(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    'FixedRadiusSphere' => FixedRadiusSphere(
      id: id,
      centre: point(0),
      radius: _doubleParam(id, params, 'radius'),
      attributes: attributes,
    ),
    'SphereCenter' => SphereCenter(
      id: id,
      sphere: _typedParent<GeoSphere>(id, parents, 0),
      attributes: attributes,
    ),
    'SphereTangentPlane' => SphereTangentPlane(
      id: id,
      sphere: _typedParent<GeoSphere>(id, parents, 0),
      point: point(1),
      attributes: attributes,
    ),
    'SphereMeetPlane' => SphereMeetPlane(
      id: id,
      sphere1: _typedParent<GeoSphere>(id, parents, 0),
      sphere2: _typedParent<GeoSphere>(id, parents, 1),
      attributes: attributes,
    ),
    'SphereMeetCircle' => SphereMeetCircle(
      id: id,
      plane: _typedParent<SphereMeetPlane>(id, parents, 0),
      attributes: attributes,
    ),
    'LineSphereIntersectionPoint' => LineSphereIntersectionPoint(
      id: id,
      line: line(0),
      sphere: _typedParent<GeoSphere>(id, parents, 1),
      branch: _intParam(id, params, 'branch'),
      attributes: attributes,
    ),
    'PointOnSphere' => PointOnSphere(
      id: id,
      sphere: _typedParent<GeoSphere>(id, parents, 0),
      parameter: _sphereParameter(id, params),
      attributes: attributes,
    ),
    'PointOnSide' => PointOnSide(
      id: id,
      solid: _typedParent<GeoRoundSolid>(id, parents, 0),
      parameter: _sideParameter(id, params),
      attributes: attributes,
    ),
    'SideLineEnd' => SideLineEnd(
      id: id,
      point: _typedParent<PointOnSide>(id, parents, 0),
      far: _boolParam(id, params, 'far'),
      attributes: attributes,
    ),
    'LineSolidIntersectionPoint' => LineSolidIntersectionPoint(
      id: id,
      line: line(0),
      solid: _typedParent<GeoRoundSolid>(id, parents, 1),
      branch: _intParam(id, params, 'branch'),
      attributes: attributes,
    ),
    'Cone' => Cone(
      id: id,
      base: circle(0),
      apex: point(1),
      attributes: attributes,
    ),
    'Cylinder' => Cylinder(
      id: id,
      base: circle(0),
      top: point(1),
      attributes: attributes,
    ),
    'SolidEndCircle' => _solidEndCircle(
      id,
      _typedParent<FacePlane>(id, parents, 0),
      attributes,
    ),
    'SphereSectionCircle' => SphereSectionCircle(
      id: id,
      plane: parents.length > 1 ? plane(0) : null,
      sphere: _typedParent<GeoSphere>(id, parents, parents.length > 1 ? 1 : 0),
      attributes: attributes,
    ),
    'GreatCirclePlane' => _greatCirclePlane(
      id,
      _typedParent<GeoSphere>(id, parents, 0),
      point(1),
      point(2),
      long: _boolParam(id, params, 'long'),
    ),
    'GreatCircleArc' => GreatCircleArc(
      id: id,
      plane: _typedParent<GreatCirclePlane>(id, parents, 0),
      attributes: attributes,
    ),
    'SphericalTriangle' => _sphericalTriangle(id, [
      for (var i = 0; i < parents.length; i++)
        _typedParent<GreatCircleArc>(id, parents, i),
    ], attributes),
    'ArcAngle' => _arcAngle(
      id,
      _typedParent<GreatCircleArc>(id, parents, 0),
      _typedParent<GreatCircleArc>(id, parents, 1),
      atEnd: _boolParam(id, params, 'atEnd'),
      attributes: attributes,
    ),
    'SectionCorner' => SectionCorner(
      id: id,
      section: parents.isEmpty
          ? throw FormatException('Object "$id": a corner needs its section')
          : parents[0],
      name: _sectionCornerName(id, params),
      attributes: attributes,
    ),
    // One parent is a cut by the base plane, which is no object.
    'RoundSection' => RoundSection(
      id: id,
      plane: parents.length > 1 ? plane(0) : null,
      solid: _typedParent<GeoRoundSolid>(
        id,
        parents,
        parents.length > 1 ? 1 : 0,
      ),
      attributes: attributes,
    ),
    'SectionPolygon' => SectionPolygon(
      id: id,
      plane: plane(0),
      solid: _typedParent<GeoPolyhedron>(id, parents, 1),
      attributes: attributes,
    ),
    'PolyhedronPart' => PolyhedronPart(
      id: id,
      plane: plane(0),
      solid: _typedParent<GeoPolyhedron>(id, parents, 1),
      side: _sideParam(id, params),
      attributes: attributes,
    ),
    'RoundPart' => RoundPart(
      id: id,
      plane: parents.length > 1 ? plane(0) : null,
      solid: _roundPartSolid(
        id,
        _typedParent<GeoRoundSolid>(id, parents, parents.length > 1 ? 1 : 0),
      ),
      side: _sideParam(id, params),
      attributes: attributes,
    ),
    'Pyramid' => switch (solidParents()) {
      (:final base, :final over, :final plane) => Pyramid(
        id: id,
        base: base,
        apex: over,
        plane: plane,
        attributes: attributes,
      ),
    },
    'Prism' => switch (solidParents()) {
      (:final base, :final over, :final plane) => Prism(
        id: id,
        base: base,
        top: over,
        plane: plane,
        attributes: attributes,
      ),
    },
    'FreePoint' => FreePoint(
      id: id,
      position: Vec2(
        _doubleParam(id, params, 'x'),
        _doubleParam(id, params, 'y'),
      ),
      height: _optionalDoubleParam(id, params, 'h') ?? 0,
      // A free point placed in a plane has that plane as its one parent
      // (intent 004); in the base plane it has none, as it always did.
      plane: parents.isEmpty ? null : plane(0),
      attributes: attributes,
    ),
    'RaisedPoint' => RaisedPoint(
      id: id,
      foot: point(0),
      plane: parents.length > 1 ? plane(1) : null,
      height: _doubleParam(id, params, 'h'),
      attributes: attributes,
    ),
    'ProportionalRaisedPoint' => ProportionalRaisedPoint(
      id: id,
      foot: point(0),
      from: point(1),
      to: point(2),
      plane: parents.length > 3 ? plane(3) : null,
      factor: _doubleParam(id, params, 'factor'),
      attributes: attributes,
    ),
    'Midpoint' => Midpoint(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    'SegmentRatioPoint' => SegmentRatioPoint(
      id: id,
      point1: point(0),
      point2: point(1),
      ratio: _doubleParam(id, params, 'ratio'),
      attributes: attributes,
    ),
    'PointOnObject' => PointOnObject(
      id: id,
      curve: any(0),
      parameter: _doubleParam(id, params, 'parameter'),
      attributes: attributes,
    ),
    'IntersectionPoint' => IntersectionPoint(
      id: id,
      curve1: any(0),
      curve2: any(1),
      branchIndex: _intParam(id, params, 'branchIndex'),
      attributes: attributes,
      // The document's geometry, for the constructor's canonical remap:
      // a pre-120c file can name its pair the other way round, and the
      // translation between the two numberings is only meaningful in the
      // absolute the rest of the document is read in (Phase 126).
      absolute: construction.kernel.absolute,
    ),
    'ReflectedPoint' => ReflectedPoint(
      id: id,
      point: point(0),
      mirror: line(1),
      attributes: attributes,
    ),
    'ProjectionPoint' => ProjectionPoint(
      id: id,
      point: point(0),
      line: line(1),
      attributes: attributes,
    ),
    'HomotheticPoint' => HomotheticPoint(
      id: id,
      point: point(0),
      center: point(1),
      ratio: _doubleParam(id, params, 'ratio'),
      attributes: attributes,
    ),
    'HarmonicConjugatePoint' => HarmonicConjugatePoint(
      id: id,
      point1: point(0),
      point2: point(1),
      point3: point(2),
      attributes: attributes,
    ),
    'AxisRotatedPoint' => AxisRotatedPoint(
      id: id,
      point: point(0),
      axis: line(1),
      angle: _doubleParam(id, params, 'angle'),
      attributes: attributes,
    ),
    'PlaneReflectedPoint' => PlaneReflectedPoint(
      id: id,
      point: point(0),
      mirror: plane(1),
      attributes: attributes,
    ),
    'CentralReflectionPoint' => CentralReflectionPoint(
      id: id,
      point: point(0),
      center: point(1),
      attributes: attributes,
    ),
    'RotatedPoint' => RotatedPoint(
      id: id,
      point: point(0),
      center: point(1),
      angle: _doubleParam(id, params, 'angle'),
      attributes: attributes,
    ),
    'TranslatedPoint' => TranslatedPoint(
      id: id,
      point: point(0),
      vectorFrom: point(1),
      vectorTo: point(2),
      attributes: attributes,
    ),
    'Centroid' => Centroid(
      id: id,
      vertex1: point(0),
      vertex2: point(1),
      vertex3: point(2),
      attributes: attributes,
    ),
    'Orthocenter' => Orthocenter(
      id: id,
      vertex1: point(0),
      vertex2: point(1),
      vertex3: point(2),
      attributes: attributes,
    ),
    'Incenter' => Incenter(
      id: id,
      vertex1: point(0),
      vertex2: point(1),
      vertex3: point(2),
      attributes: attributes,
    ),
    'Circumcenter' => Circumcenter(
      id: id,
      vertex1: point(0),
      vertex2: point(1),
      vertex3: point(2),
      attributes: attributes,
    ),
    'CircleCenter' => CircleCenter(
      id: id,
      circle: circle(0),
      attributes: attributes,
    ),
    'LineThroughTwoPoints' => LineThroughTwoPoints(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    'Segment' => Segment(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    'Ray' => Ray(
      id: id,
      origin: point(0),
      through: point(1),
      attributes: attributes,
    ),
    'PerpendicularLine' => PerpendicularLine(
      id: id,
      through: point(0),
      reference: line(1),
      attributes: attributes,
    ),
    'ParallelLine' => ParallelLine(
      id: id,
      through: point(0),
      reference: line(1),
      attributes: attributes,
    ),
    'ThreePointPlane' => ThreePointPlane(
      id: id,
      point1: point(0),
      point2: point(1),
      point3: point(2),
      attributes: attributes,
    ),
    'LinePointPlane' => LinePointPlane(
      id: id,
      line: line(0),
      point: point(1),
      attributes: attributes,
    ),
    'PerpendicularPlane' => PerpendicularPlane(
      id: id,
      through: point(0),
      line: line(1),
      attributes: attributes,
    ),
    'ParallelPlane' => ParallelPlane(
      id: id,
      through: point(0),
      reference: plane(1),
      attributes: attributes,
    ),
    'ImagePlane' => _imagePlane(id, parents, params, attributes),
    'PerpendicularToPlaneLine' => PerpendicularToPlaneLine(
      id: id,
      through: point(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'LinePlaneIntersectionPoint' => LinePlaneIntersectionPoint(
      id: id,
      line: line(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'PlaneIntersectionLine' => PlaneIntersectionLine(
      id: id,
      plane1: plane(0),
      plane2: plane(1),
      attributes: attributes,
    ),
    'ChartPoint' => ChartPoint(
      id: id,
      source: point(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'ChartLine' => ChartLine(
      id: id,
      source: line(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'PlaneTraceLine' => PlaneTraceLine(
      id: id,
      plane: plane(0),
      onto: parents.length > 1 ? plane(1) : null,
      attributes: attributes,
    ),
    'AngleBisectorLine' => AngleBisectorLine(
      id: id,
      arm1: point(0),
      vertex: point(1),
      arm2: point(2),
      attributes: attributes,
    ),
    'PerpendicularBisectorLine' => PerpendicularBisectorLine(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    'TwoLineBisectorLine' => TwoLineBisectorLine(
      id: id,
      line1: line(0),
      line2: line(1),
      branch: _intParam(id, params, 'branch'),
      attributes: attributes,
    ),
    'TangentLine' => TangentLine(
      id: id,
      point: point(0),
      circle: circle(1),
      branch: _intParam(id, params, 'branch'),
      attributes: attributes,
    ),
    'PolarLine' => PolarLine(
      id: id,
      point: point(0),
      circle: circle(1),
      attributes: attributes,
    ),
    'RadicalAxisLine' => RadicalAxisLine(
      id: id,
      circle1: circle(0),
      circle2: circle(1),
      attributes: attributes,
    ),
    'CircleCenterPoint' => CircleCenterPoint(
      id: id,
      center: point(0),
      onCircle: point(1),
      attributes: attributes,
    ),
    'DiameterCircle' => DiameterCircle(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    'ThreePointCircle' => ThreePointCircle(
      id: id,
      point1: point(0),
      point2: point(1),
      point3: point(2),
      attributes: attributes,
    ),
    'NinePointCircle' => NinePointCircle(
      id: id,
      vertex1: point(0),
      vertex2: point(1),
      vertex3: point(2),
      attributes: attributes,
    ),
    'InscribedCircle' => InscribedCircle(
      id: id,
      vertex1: point(0),
      vertex2: point(1),
      vertex3: point(2),
      attributes: attributes,
    ),
    'ApolloniusCircle' => ApolloniusCircle(
      id: id,
      point1: point(0),
      point2: point(1),
      point3: point(2),
      attributes: attributes,
    ),
    // Parent count is the constructor's ArgumentError, normalized to
    // FormatException by the decode loop — the Polygon convention.
    'FocalConic' => FocalConic(
      id: id,
      focus: point(0),
      directrix: line(1),
      eccentricity: _doubleParam(id, params, 'eccentricity'),
      attributes: attributes,
    ),
    'BifocalConic' => BifocalConic(
      id: id,
      focus1: point(0),
      focus2: point(1),
      point: point(2),
      difference: _boolParam(id, params, 'difference'),
      attributes: attributes,
    ),
    'FivePointConic' => FivePointConic(
      id: id,
      points: [for (var i = 0; i < parents.length; i++) point(i)],
      attributes: attributes,
    ),
    'CompassCircle' => CompassCircle(
      id: id,
      radiusPoint1: point(0),
      radiusPoint2: point(1),
      center: point(2),
      attributes: attributes,
    ),
    'FixedAngleLine' => FixedAngleLine(
      id: id,
      through: point(0),
      reference: line(1),
      turn: _rationalParam(id, params, 'turn'),
      attributes: attributes,
    ),
    'StatedRadiusCircle' => StatedRadiusCircle(
      id: id,
      center: point(0),
      radius: _rationalParam(id, params, 'radius'),
      attributes: attributes,
    ),
    'ScaledCompassCircle' => ScaledCompassCircle(
      id: id,
      center: point(0),
      radiusPoint1: point(1),
      radiusPoint2: point(2),
      factor: _rationalParam(id, params, 'factor'),
      attributes: attributes,
    ),
    'RatioApolloniusCircle' => RatioApolloniusCircle(
      id: id,
      point1: point(0),
      point2: point(1),
      ratio: _rationalParam(id, params, 'ratio'),
      attributes: attributes,
    ),
    'FixedRadiusCircle' => FixedRadiusCircle(
      id: id,
      center: point(0),
      radius: _doubleParam(id, params, 'radius'),
      attributes: attributes,
    ),
    'Arc' => Arc(
      id: id,
      start: point(0),
      via: point(1),
      end: point(2),
      attributes: attributes,
    ),
    'CircleSegment' => CircleSegment(
      id: id,
      start: point(0),
      via: point(1),
      end: point(2),
      attributes: attributes,
    ),
    'Sector' => Sector(
      id: id,
      center: point(0),
      start: point(1),
      end: point(2),
      attributes: attributes,
    ),
    // Variable arity: every parent is a vertex, in loop order. Fewer than
    // 3 fails the Polygon constructor's ArgumentError, which the decode
    // loop normalizes to FormatException.
    'Polygon' => Polygon(
      id: id,
      vertices: [for (var i = 0; i < parents.length; i++) point(i)],
      attributes: attributes,
    ),
    // A tampered file (parents not matching the content's references, or
    // a text parent) is the constructor's ArgumentError, normalized to
    // FormatException by the decode loop.
    'ExpressionText' => ExpressionText(
      id: id,
      content: _stringParam(id, params, 'content'),
      anchor: Vec2(
        _doubleParam(id, params, 'x'),
        _doubleParam(id, params, 'y'),
      ),
      references: parents,
      attributes: attributes,
    ),
    'DistanceMeasurement' => DistanceMeasurement(
      id: id,
      point1: point(0),
      point2: point(1),
      attributes: attributes,
    ),
    // The subject's kind (polygon or circle) is the constructor's
    // business — its ArgumentError normalizes to FormatException in the
    // decode loop, the PointOnObject precedent.
    'AreaMeasurement' => AreaMeasurement(
      id: id,
      subject: any(0),
      attributes: attributes,
    ),
    // Same normalization: a non-circular subject is the constructor's
    // ArgumentError, surfaced as FormatException by the decode loop.
    'LengthMeasurement' => LengthMeasurement(
      id: id,
      subject: any(0),
      attributes: attributes,
    ),
    // Same normalization: a non-line subject is the constructor's
    // ArgumentError, surfaced as FormatException by the decode loop.
    'SlopeMeasurement' => SlopeMeasurement(
      id: id,
      subject: any(0),
      attributes: attributes,
    ),
    // The driver must be a PointOnObject and the traced point must
    // depend on it — both the constructor's business; its ArgumentError
    // normalizes to FormatException in the decode loop. Absent params
    // fall back to the constructor defaults (additive, no version bump).
    'Locus' => Locus(
      id: id,
      driver: _typedParent<PointOnObject>(id, parents, 0),
      traced: point(1),
      sampleCount: _optionalIntParam(id, params, 'sampleCount') ?? 128,
      center: _optionalDoubleParam(id, params, 'center') ?? 0,
      halfSpan: _optionalDoubleParam(id, params, 'halfSpan') ?? 100,
      attributes: attributes,
    ),
    'VertexAngle' => VertexAngle(
      id: id,
      arm1: point(0),
      vertex: point(1),
      arm2: point(2),
      attributes: attributes,
    ),
    'PointPlaneDistanceMeasurement' => PointPlaneDistanceMeasurement(
      id: id,
      point: point(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'LineDistanceMeasurement' => LineDistanceMeasurement(
      id: id,
      line1: line(0),
      line2: line(1),
      attributes: attributes,
    ),
    'PointLineDistanceMeasurement' => PointLineDistanceMeasurement(
      id: id,
      point: point(0),
      line: line(1),
      attributes: attributes,
    ),
    'PlaneDistanceMeasurement' => PlaneDistanceMeasurement(
      id: id,
      plane1: plane(0),
      plane2: plane(1),
      attributes: attributes,
    ),
    'LinePlaneDistanceMeasurement' => LinePlaneDistanceMeasurement(
      id: id,
      line: line(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'FaceAreaMeasurement' => FaceAreaMeasurement(
      id: id,
      solid: _typedParent<GeoPolyhedron>(id, parents, 0),
      face: _intParam(id, params, 'face'),
      attributes: attributes,
    ),
    'VolumeMeasurement' => VolumeMeasurement(
      id: id,
      solid: _typedParent<GeoSolid>(id, parents, 0),
      attributes: attributes,
    ),
    'SurfaceAreaMeasurement' => SurfaceAreaMeasurement(
      id: id,
      solid: _typedParent<GeoSolid>(id, parents, 0),
      lateral: _boolParam(id, params, 'lateral'),
      attributes: attributes,
    ),
    'SpaceLineAngle' => SpaceLineAngle(
      id: id,
      line1: line(0),
      line2: line(1),
      attributes: attributes,
    ),
    'LinePlaneAngle' => LinePlaneAngle(
      id: id,
      line: line(0),
      plane: plane(1),
      attributes: attributes,
    ),
    'DihedralAngle' => DihedralAngle(
      id: id,
      plane1: plane(0),
      plane2: plane(1),
      side1: _intParam(id, params, 'side1'),
      side2: _intParam(id, params, 'side2'),
      attributes: attributes,
    ),
    'LineAngle' => LineAngle(
      id: id,
      line1: line(0),
      line2: line(1),
      sign1: _optionalIntParam(id, params, 'sign1'),
      sign2: _optionalIntParam(id, params, 'sign2'),
      attributes: attributes,
    ),
    _ => throw FormatException('Object "$id": unknown type "$type"'),
  };
}

GeoObject _resolveParent(
  String id,
  Object? parentId,
  Construction construction,
) {
  if (parentId is! String) {
    throw FormatException('Object "$id": parent ids must be strings');
  }
  final parent = construction.byId(parentId);
  if (parent == null) {
    // Also hit by forward references — the file must be topologically
    // ordered, parents before children.
    throw FormatException('Object "$id": unknown parent "$parentId"');
  }
  return parent;
}

T _typedParent<T extends GeoObject>(
  String id,
  List<GeoObject> parents,
  int index,
) {
  if (index >= parents.length) {
    throw FormatException(
      'Object "$id": expected at least ${index + 1} parents, '
      'got ${parents.length}',
    );
  }
  final parent = parents[index];
  if (parent is! T) {
    throw FormatException(
      'Object "$id": parent "${parent.id}" has the wrong kind',
    );
  }
  return parent;
}

/// An `ImagePlane` from its parents and params: the source plane first
/// when there is one more parent than the map takes. A malformed map
/// (the wrong parents for its kind, a number missing or not finite) is
/// the constructor's `ArgumentError`, which the decode loop surfaces as
/// a `FormatException`.
ImagePlane _imagePlane(
  String id,
  List<GeoObject> parents,
  Map<String, dynamic> params,
  ObjectAttributes attributes,
) {
  final name = _stringParam(id, params, 'transform');
  final kind = SpaceTransformKind.values.asNameMap()[name];
  if (kind == null) {
    throw FormatException('Object "$id": unknown transform "$name"');
  }
  final count = TransformSignature.parentCountOf(kind);
  if (parents.length != count && parents.length != count + 1) {
    throw FormatException(
      'Object "$id": this transform takes $count parents, or one more '
      'for the plane it is the image of',
    );
  }
  final hasSource = parents.length == count + 1;
  return ImagePlane(
    id: id,
    source: hasSource ? _typedParent<GeoPlane>(id, parents, 0) : null,
    transform: TransformSignature(
      kind,
      parents.sublist(hasSource ? 1 : 0),
      params.containsKey('number') ? _doubleParam(id, params, 'number') : null,
    ),
    attributes: attributes,
  );
}

double _doubleParam(String id, Map<String, dynamic> params, String key) {
  final value = params[key];
  if (value is! num) {
    throw FormatException('Object "$id": missing numeric param "$key"');
  }
  return value.toDouble();
}

/// An exact rational param, written as the canonical `n` or `n/d`
/// string [Rational.toString] prints — never a JSON number, which would
/// round the value the kind exists to state exactly.
Rational _rationalParam(String id, Map<String, dynamic> params, String key) {
  final value = params[key];
  if (value is String) {
    final parts = value.split('/');
    try {
      if (parts.length == 1) {
        return Rational(BigInt.parse(parts[0]), BigInt.one);
      }
      if (parts.length == 2) {
        return Rational(BigInt.parse(parts[0]), BigInt.parse(parts[1]));
      }
    } on FormatException {
      // Falls through to the shared throw below.
    } on ArgumentError {
      // A zero denominator — same answer.
    }
  }
  throw FormatException(
    'Object "$id": invalid rational param "$key" (expected "n" or "n/d")',
  );
}

String _stringParam(String id, Map<String, dynamic> params, String key) {
  final value = params[key];
  if (value is! String) {
    throw FormatException('Object "$id": missing string param "$key"');
  }
  return value;
}

bool _boolParam(String id, Map<String, dynamic> params, String key) {
  final value = params[key];
  if (value is! bool) {
    throw FormatException('Object "$id": missing boolean param "$key"');
  }
  return value;
}

/// Where a section's corner is on its solid: see [SectionCornerName].
SectionCornerName _sectionCornerName(String id, Map<String, dynamic> params) {
  final at = params['at'];
  if (at is! List || at.length != 2 || at[0] is! int || at[1] is! int) {
    throw FormatException('Object "$id": missing integer pair param "at"');
  }
  final a = at[0] as int;
  final b = at[1] as int;
  return switch (params['place']) {
    'edge' when a != b => SectionCornerName.edge(a, b),
    'rim' => SectionCornerName.rim(a, b),
    'sideEnd' => SectionCornerName.sideEnd(a, b),
    final other => throw FormatException(
      'Object "$id": unknown corner place "$other"',
    ),
  };
}

/// The side of its plane a part of a solid is on: +1 or −1.
/// A round part's solid: whole, for a part is not cut again.
GeoRoundSolid _roundPartSolid(String id, GeoRoundSolid solid) {
  if (solid is RoundPart) {
    throw FormatException('Object "$id": a round part cannot be cut again');
  }
  return solid;
}

int _sideParam(String id, Map<String, dynamic> params) {
  final side = _intParam(id, params, 'side');
  if (side != 1 && side != -1) {
    throw FormatException('Object $id: "side" must be 1 or -1');
  }
  return side;
}

/// Where a point is on its sphere (intent 022): `re`, `im` and `pole`.
/// A number that is not finite, which JSON can spell as `1e999`, and a
/// pole that is neither 0 nor 1 name no point and are refused here.
SphereParameter _sphereParameter(String id, Map<String, dynamic> params) {
  final u = Complex(
    _doubleParam(id, params, 're'),
    _doubleParam(id, params, 'im'),
  );
  final pole = _intParam(id, params, 'pole');
  if ((pole != 0 && pole != 1) || !u.re.isFinite || !u.im.isFinite) {
    throw FormatException('Object "$id": not a place on a sphere');
  }
  return SphereParameter(u, pole);
}

SideParameter _sideParameter(String id, Map<String, dynamic> params) {
  final angle = _doubleParam(id, params, 'angle');
  final along = _doubleParam(id, params, 'along');
  if (!angle.isFinite || !along.isFinite) {
    throw FormatException('Object "$id": not a place on a side');
  }
  return SideParameter(angle, along);
}

int _intParam(String id, Map<String, dynamic> params, String key) {
  final value = params[key];
  if (value is! int) {
    throw FormatException('Object "$id": missing integer param "$key"');
  }
  return value;
}

/// An integer param that older files legitimately lack: null when absent,
/// [FormatException] when present but not an integer.
int? _optionalIntParam(String id, Map<String, dynamic> params, String key) =>
    params.containsKey(key) ? _intParam(id, params, key) : null;

/// The [_optionalIntParam] of numeric params: null when absent,
/// [FormatException] when present but not a number.
double? _optionalDoubleParam(
  String id,
  Map<String, dynamic> params,
  String key,
) => params.containsKey(key) ? _doubleParam(id, params, key) : null;

/// The key a homogeneous param's components live under. Wrapping the list
/// in a one-key map rather than writing it bare is what makes such a param
/// self-identifying — to [_requiredVersion], and to a human reading the
/// file.
const String _homogeneousKey = 'h';

bool _isHomogeneous(Object? value) =>
    value is Map<String, dynamic> && value.containsKey(_homogeneousKey);

/// Encodes a homogeneous value — the components of a `ProjPoint`,
/// `ProjLine` or the six independent entries of a `ConicMatrix` — as a
/// **v2 param** (v2 hook, needed from Phase 120 on).
///
/// One shape for all of them, deliberately: each component is written as
/// its `[re, im]` pair even when the value is real, so the first kind that
/// stores homogeneous state inherits a settled, tested encoding instead of
/// also having to decide a schema. Length is the caller's contract —
/// [homogeneousParam] checks it on the way back in.
///
/// Any param encoded this way lifts the whole document to version 2, since
/// a v1 reader would skip it and silently substitute a default.
Map<String, dynamic> encodeHomogeneousParam(List<Complex> components) =>
    <String, dynamic>{
      _homogeneousKey: [
        for (final c in components) [c.re, c.im],
      ],
    };

/// Reads back a param written by [encodeHomogeneousParam], insisting on
/// exactly [length] components. Throws [FormatException] like every other
/// param reader, so a malformed file stays one dialog.
List<Complex> homogeneousParam(
  String id,
  Map<String, dynamic> params,
  String key, {
  required int length,
}) {
  final value = params[key];
  if (!_isHomogeneous(value)) {
    throw FormatException('Object "$id": missing homogeneous param "$key"');
  }
  final components = (value! as Map<String, dynamic>)[_homogeneousKey];
  if (components is! List || components.length != length) {
    throw FormatException(
      'Object "$id": param "$key" needs $length homogeneous components',
    );
  }
  final out = <Complex>[];
  for (final component in components) {
    if (component is! List ||
        component.length != 2 ||
        component.any((part) => part is! num)) {
      throw FormatException(
        'Object "$id": param "$key" has a malformed component',
      );
    }
    out.add(
      Complex(
        (component[0] as num).toDouble(),
        (component[1] as num).toDouble(),
      ),
    );
  }
  return out;
}

ObjectAttributes _decodeAttributes(String id, Object? json) {
  if (json == null) {
    return const ObjectAttributes();
  }
  if (json is! Map<String, dynamic>) {
    throw FormatException('Object "$id": invalid "attributes"');
  }
  try {
    return ObjectAttributes.fromJson(json);
  } on Object {
    // json_serializable throws TypeError on ill-typed fields; normalize to
    // the codec's single failure type.
    throw FormatException('Object "$id": invalid "attributes"');
  }
}

ViewportState _decodeViewport(Object? json) {
  if (json == null) {
    return const ViewportState();
  }
  if (json is! Map<String, dynamic>) {
    throw const FormatException('Invalid "viewport"');
  }
  final pan = json['pan'];
  final scale = json['scale'];
  if (pan is! List || pan.length != 2 || pan.any((c) => c is! num)) {
    throw const FormatException('Invalid "viewport" pan');
  }
  if (scale is! num || scale <= 0 || !scale.isFinite) {
    throw const FormatException('Invalid "viewport" scale');
  }
  // Additive Phase 43 key: files saved before view rotation existed have
  // no "rotation" and read as level — no version bump.
  final rotation = json['rotation'];
  if (rotation is! num?) {
    throw const FormatException('Invalid "viewport" rotation');
  }
  if (rotation != null && !rotation.isFinite) {
    throw const FormatException('Invalid "viewport" rotation');
  }
  return ViewportState(
    pan: Vec2((pan[0] as num).toDouble(), (pan[1] as num).toDouble()),
    scale: scale.toDouble(),
    rotation: rotation?.toDouble() ?? 0,
  );
}

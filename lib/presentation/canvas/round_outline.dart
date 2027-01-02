import 'dart:math' as math;
import 'dart:ui';

import '../../domain/math/round_shape.dart';
import '../../domain/math/vec2.dart';
import '../../domain/math/vec3.dart';
import '../../domain/projective/space/plane_frame.dart';
import '../../domain/projective/space/round_part_measure.dart';
import '../../domain/projective/space/round_section.dart';
import 'canvas_viewport.dart';
import 'hidden_line.dart';
import 'large_radius_arc.dart';

/// The outline of a round solid as the camera sees it (intent 004,
/// milestone 5): what a textbook draws for a sphere, a cone, a cylinder.
///
/// An outline belongs to the view and not to the figure. It is where the
/// view grazes the surface, it moves over the solid as the camera turns,
/// and nothing can be glued to it or built on it: it is drawn in the
/// solid's stroke and is otherwise chrome, as a measurement's witness is.

/// A sphere's outline: the great circle square to the view. Under a
/// parallel projection that is a circle on the screen about the centre's
/// image, of the sphere's own radius at the camera's scale, at every
/// tilt.
({Offset centre, double radius, double depth}) sphereOutline(
  CanvasViewport camera,
  SphereShape sphere,
) => (
  centre: camera.spaceToScreen(sphere.centre),
  radius: camera.worldToScreenLength(sphere.radius),
  // The whole great circle is at the centre's depth.
  depth: camera.depthOf(sphere.centre),
);

/// The least gap on screen, in pixels, between a sphere's equator and
/// its outline, at its widest, for the equator to be drawn. Under it
/// the two read as one line, or as an outline drawn twice: looking
/// straight down is the case, and the views near it.
const double equatorGapPx = 4;

/// The equator a sphere is drawn with (intent 035): the great circle in
/// the plane through its centre parallel to the base plane, as points of
/// space by a parameter in `[0, 1]`, with its length on the screen at
/// most [lengthPx]. Of a part of a sphere, the stretch of it on the
/// kept side. DECISIONS §"A sphere is drawn with its equator".
///
/// A sphere's outline is a circle from every direction and says nothing
/// of depth; the equator is an ellipse that opens and closes as the
/// camera tilts, and its far half is on the far surface. Like the
/// outline it is the picture's and not the figure's: nothing is glued
/// to it or built on it. Unlike the outline it is the same circle of
/// space in every view.
///
/// It is a point of the sphere at every parameter, and is asked there
/// whether it is hidden: a chord of it sags inside the sphere.
///
/// Null for a shape that is no sphere nor part of one; when the camera
/// is not tilted; when the equator would lie within [equatorGapPx] of
/// the outline; for a sphere too large on screen to be walked whole;
/// and for a part the equator does not reach.
({Vec3 Function(double u) at, bool closed, double lengthPx})? roundEquator(
  CanvasViewport camera,
  RoundShape shape,
) {
  final sphere = switch (shape) {
    SphereShape() => shape,
    CutRoundShape(whole: final SphereShape whole) => whole,
    _ => null,
  };
  if (sphere == null || !camera.isTilted) {
    return null;
  }
  final radiusPx = camera.worldToScreenLength(sphere.radius);
  // The equator's short half-axis is the radius times the cosine of
  // the tilt: the gap to the outline is what is left of the radius.
  final gap = radiusPx * (1 - camera.towardsViewer.z.abs());
  if (radiusPx > largeRadiusThreshold || !(gap >= equatorGapPx)) {
    return null;
  }
  final centre = sphere.centre;
  final radius = sphere.radius;
  var kept = (from: 0.0, sweep: 2 * math.pi);
  if (shape is CutRoundShape) {
    final part = CutRoundShape.keptTurn(
      shape.heightOf(centre),
      shape.normal.x * radius,
      shape.normal.y * radius,
    );
    if (part == null) {
      return null;
    }
    kept = part;
  }
  final closed = kept.sweep >= 2 * math.pi;
  return (
    at: (u) {
      final turn = kept.from + kept.sweep * u;
      return centre + Vec3(math.cos(turn), math.sin(turn), 0) * radius;
    },
    closed: closed,
    lengthPx: radiusPx * kept.sweep,
  );
}

/// The camera depth of the sphere's near surface under [pointer]: the
/// centre's depth plus the height of the cap there, and the centre's
/// own depth outside the outline.
double sphereDepthUnder(
  CanvasViewport camera,
  SphereShape sphere,
  Offset pointer,
) {
  final outline = sphereOutline(camera, sphere);
  final across = camera.screenToWorldLength(
    (pointer - outline.centre).distance,
  );
  final cap = sphere.radius * sphere.radius - across * across;
  return outline.depth + (cap > 0 ? math.sqrt(cap) : 0);
}

/// A screen circle as a closed chain of points, a chord every few
/// pixels: the ink a hit test and a label layout measure against. The
/// first point is not repeated.
List<Offset> circleChain(Offset centre, double radius) {
  final n = (2 * math.pi * radius / _chordPx).ceil().clamp(24, 240);
  return [
    for (var i = 0; i < n; i++)
      centre +
          Offset(
            radius * math.cos(2 * math.pi * i / n),
            radius * math.sin(2 * math.pi * i / n),
          ),
  ];
}

const double _chordPx = 6;

/// The two angles of the base's rim at which the view grazes a cone or
/// a cylinder, or null when it grazes nowhere.
///
/// The surface through the rim point at θ is spanned there by the rim's
/// tangent `e′(θ)` and the generator, and the view grazes it where
/// [view] lies in that plane.
///
/// - **Cylinder**, every generator along the rise: `e′(θ) · (rise ×
///   view) = 0`, two opposite angles. None when the view runs along the
///   rise: the cylinder is then seen end on and its outline is its two
///   ends.
/// - **Cone**, the generator from the rim to the apex: `α cos θ + β sin
///   θ = γ`, with `(α, β)` the components of `rise × view` across the
///   base and `γ = −r · (n · view)`. Two angles, or none when the apex
///   is seen inside the base: the outline is then the base alone.
///
/// Only exact degeneracy gives none. A cylinder seen a hair off its
/// axis has two generators a hair long, and they are drawn.
(double, double)? grazingAngles(DiscSolidShape shape, Vec3 view) {
  final across = shape.rise.cross(view);
  final alpha = shape.v.dot(across);
  final beta = -shape.u.dot(across);
  final reach = math.sqrt(alpha * alpha + beta * beta);
  if (reach == 0) {
    return null;
  }
  final middle = math.atan2(beta, alpha);
  switch (shape) {
    case CylinderShape():
      return (middle + math.pi / 2, middle - math.pi / 2);
    case ConeShape():
      final gamma = -shape.radius * shape.normal.dot(view);
      if (gamma.abs() >= reach) {
        return null;
      }
      final half = math.acos(gamma / reach);
      return (middle + half, middle - half);
  }
}

/// The straight part of a cone's or a cylinder's outline: its two
/// grazing generators, each from the base's rim to the far end, or
/// none. With the two ends' rims this is all a textbook draws of one.
List<(Vec3, Vec3)> outlineGenerators(DiscSolidShape shape, Vec3 view) {
  final angles = grazingAngles(shape, view);
  if (angles == null) {
    return const [];
  }
  return [
    for (final angle in [angles.$1, angles.$2])
      switch (shape) {
        ConeShape() => (shape.rim(angle), shape.far),
        CylinderShape() => (shape.rim(angle), shape.rim(angle) + shape.rise),
      },
  ];
}

/// The outline of a section of a cone or a cylinder (intent 015) as a
/// closed loop of points of its plane, the first not repeated: what is
/// stroked, filled, measured against and laid out around. [flat] is the
/// planar frame it is drawn in, and no part of the loop strays from the
/// true outline by more than a tenth of a pixel there.
List<Vec2> roundSectionOutline(RoundCut cut, CanvasViewport flat) =>
    cut.outline(flat.screenToWorldLength(roundSectionFlatnessPx));

const double roundSectionFlatnessPx = 0.1;

/// Points round the rim of the base, or of a cylinder's far end with
/// [far], evenly spaced from the frame's first axis.
List<Vec3> rimPoints(
  DiscSolidShape shape, {
  bool far = false,
  int samples = discRimSamples,
}) => [
  for (var i = 0; i < samples; i++)
    shape.rim(2 * math.pi * i / samples) + (far ? shape.rise : Vec3.zero),
];

/// How many points of a rim stand for it where a polygon is needed: a
/// region to fill and to tap, a box to fit. On a rim 200 px across the
/// polygon is inside the ellipse by a twentieth of a pixel.
const int discRimSamples = 96;

/// The region of the screen a cone or a cylinder covers: the convex
/// hull of its base's rim and its far end, which for a convex solid is
/// exactly its picture. In order round it, no point repeated.
List<Offset> discSolidRegion(CanvasViewport camera, DiscSolidShape shape) =>
    convexHull([
      for (final p in rimPoints(shape)) camera.spaceToScreen(p),
      ...switch (shape) {
        ConeShape() => [camera.spaceToScreen(shape.far)],
        CylinderShape() => [
          for (final p in rimPoints(shape, far: true)) camera.spaceToScreen(p),
        ],
      },
    ]);

/// The convex hull of [points] (Andrew's chain), with no point
/// repeated; the points themselves when there are fewer than three.
List<Offset> convexHull(List<Offset> points) {
  if (points.length < 3) {
    return points;
  }
  final sorted = [
    ...points,
  ]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double turn(Offset o, Offset a, Offset b) =>
      (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final hull = <Offset>[];
  for (final p in sorted) {
    while (hull.length >= 2 && turn(hull[hull.length - 2], hull.last, p) <= 0) {
      hull.removeLast();
    }
    hull.add(p);
  }
  final lower = hull.length + 1;
  for (final p in sorted.reversed.skip(1)) {
    while (hull.length >= lower &&
        turn(hull[hull.length - 2], hull.last, p) <= 0) {
      hull.removeLast();
    }
    hull.add(p);
  }
  return hull..removeLast();
}

/// The camera depths at which the view ray through [pointer] enters and
/// leaves a round solid, far then near, or null when it misses.
({double far, double near})? roundSpanUnder(
  CanvasViewport camera,
  RoundShape shape,
  Offset pointer,
) {
  final origin = camera.spaceUnder(pointer);
  final span = shape.span(origin, camera.towardsViewer);
  if (span == null) {
    return null;
  }
  final depth = camera.depthOf(origin);
  return (far: depth + span.$1, near: depth + span.$2);
}

/// A cone or a cylinder as a [Hider], whole, as a sphere is one.
///
/// What it puts in front of a point is the length of the view ray from
/// the point towards the viewer that runs inside it, which
/// `RoundShape.span` gives in closed form. So ink on its curved side is
/// seen on the near side and hidden on the far side, and a base's rim
/// is hidden over its far half from above and not at all from below.
/// Ink inside it is not hidden by it (intent 034): a point deeper in
/// than the margin, from where the view ray enters, is left to the
/// other hiders.
class RoundHider implements Hider {
  RoundHider(this.camera, this.shape, this.region)
    : _view = camera.towardsViewer;

  final CanvasViewport camera;
  final RoundShape shape;

  /// The solid's picture as a convex polygon ([discSolidRegion]).
  final List<Offset> region;

  final Vec3 _view;

  @override
  late final Rect bounds = () {
    var box = Rect.fromPoints(region.first, region.first);
    for (final p in region.skip(1)) {
      box = box.expandToInclude(Rect.fromPoints(p, p));
    }
    return box;
  }();

  /// The length of the solid along the view in front of a point.
  double inFrontOf(Offset point, double depth) {
    final span = roundSpanUnder(camera, shape, point);
    if (span == null) {
      return 0;
    }
    return math.max(0, span.near - math.max(depth, span.far));
  }

  @override
  bool hides(Offset point, double depth, double margin) {
    final span = roundSpanUnder(camera, shape, point);
    return span != null &&
        span.near - math.max(depth, span.far) > margin &&
        depth - span.far <= margin;
  }

  Vec3 _spaceAt(Offset point, double depth) {
    final under = camera.spaceUnder(point);
    return under + _view * (depth - camera.depthOf(under));
  }

  @override
  bool cutsAlong(
    Offset a,
    Offset b,
    double depthA,
    double depthB,
    double margin,
    List<double> cuts,
  ) {
    final before = cuts.length;
    // Where the stroke crosses the outline on the screen: the edges of
    // the picture's polygon, which is inside the true outline by less
    // than the antialiasing.
    final along = b - a;
    for (var i = 0; i < region.length; i++) {
      final p = region[i];
      final edge = region[(i + 1) % region.length] - p;
      final denominator = along.dx * edge.dy - along.dy * edge.dx;
      if (denominator == 0) {
        continue;
      }
      final from = p - a;
      final t = (from.dx * edge.dy - from.dy * edge.dx) / denominator;
      final s = (from.dx * along.dy - from.dy * along.dx) / denominator;
      if (t > 0 && t < 1 && s >= 0 && s <= 1) {
        cuts.add(t);
      }
    }
    // And where it passes through the surface, taken the margin
    // deeper for the near side and the margin nearer for the far side:
    // the stroke is a segment of space, and a convex solid holds one
    // stretch of it.
    for (final shift in [margin, -margin]) {
      final start = _spaceAt(a, depthA + shift);
      final end = _spaceAt(b, depthB + shift);
      final inside = shape.span(start, end - start);
      if (inside != null) {
        for (final t in [inside.$1, inside.$2]) {
          if (t > 0 && t < 1) {
            cuts.add(t);
          }
        }
      }
    }
    return cuts.length > before || hides(a, depthA, margin);
  }
}

/// What the part of a round solid on one side of a plane is to a view
/// (intent 021): its strokes, the region it covers, and its flat faces.
///
/// **The strokes** are what a textbook draws of a frustum, a wedge or
/// a cap: the kept part of each rim, the kept part of each grazing
/// generator or of a sphere's outline, and the edge of the face the
/// plane made. Each is a chain of points of space; a closed one ends on
/// its first point.
///
/// **The region** is the convex hull of the strokes' points and of a
/// cone's apex when it is kept. A part of a convex solid is convex, and
/// every point of its outline is on one of those: the side between two
/// of them is straight lines of the side, or the sphere's own outline.
///
/// **The faces** are the kept part of each flat end, numbered as the
/// solid numbers them, and the cut face after them.
class RoundPartPicture {
  const RoundPartPicture(this.curves, this.region, this.faces);

  /// The strokes, each with what the hidden pass needs to decide it at
  /// its own points.
  final List<RoundPartStroke> curves;

  final List<Offset> region;
  final List<({int face, List<Vec3> loop})> faces;

  /// The strokes as chains of points of space.
  List<List<Vec3>> get strokes => [for (final curve in curves) curve.points];
}

/// One stroke of a part of a round solid: its [points], which are
/// points of it and what is drawn, and how to find any other.
///
/// A rim and a sphere's circles lie on a round surface, and so does the
/// curved edge of a cut: a chord between two of their points sags
/// inside the solid, where the solid itself is in front of it. So each
/// says where it is exactly, [at] every parameter or by the [pieces] of
/// the conic it is in the cut's [frame], and whether it is hidden is
/// asked there (`hiddenAlongCurve`). A straight stroke, a line of the
/// side or a chord of the cut, has neither: it is its two ends.
class RoundPartStroke {
  const RoundPartStroke(this.points, {this.at, this.pieces, this.frame});

  final List<Vec3> points;
  final Vec3 Function(double u)? at;
  final List<ConicPiece>? pieces;
  final PlaneFrame? frame;

  bool get closed => points.length > 2 && points.first == points.last;
}

/// The picture of [shape] as [camera] sees it.
RoundPartPicture roundPartPicture(CanvasViewport camera, CutRoundShape shape) {
  final curves = <RoundPartStroke>[];
  final faces = <({int face, List<Vec3> loop})>[];
  final extra = <Vec3>[];
  void face(int index, List<Vec3> chain) {
    final loop = chain.length > 1 && chain.first == chain.last
        ? chain.sublist(0, chain.length - 1)
        : chain;
    if (loop.length >= 3) {
      faces.add((face: index, loop: loop));
    }
  }

  /// A stretch of a turn as a stroke, and its points.
  List<Vec3> turn(
    Vec3 Function(double angle) at,
    ({double from, double sweep}) kept,
  ) {
    final points = _turn(at, kept);
    curves.add(
      RoundPartStroke(points, at: (u) => at(kept.from + kept.sweep * u)),
    );
    return points;
  }

  final view = camera.towardsViewer;
  switch (shape.whole) {
    case SphereShape(:final centre, :final radius):
      // The outline is the great circle square to the view; the plane
      // keeps a stretch of it.
      final (e1, e2) = _across(view);
      final over = shape.heightOf(centre);
      final outline = CutRoundShape.keptTurn(
        over,
        shape.normal.dot(e1) * radius,
        shape.normal.dot(e2) * radius,
      );
      if (outline != null) {
        turn(
          (t) => centre + (e1 * math.cos(t) + e2 * math.sin(t)) * radius,
          outline,
        );
      }
      if (over.abs() < radius) {
        final (p, q) = _across(shape.normal);
        final middle = centre - shape.normal * over;
        final across = math.sqrt(radius * radius - over * over);
        face(
          0,
          turn((t) => middle + (p * math.cos(t) + q * math.sin(t)) * across, (
            from: 0,
            sweep: 2 * math.pi,
          )),
        );
      }
    case final DiscSolidShape solid:
      final base = shape.keptRim();
      if (base != null) {
        face(0, turn(solid.rim, base));
      }
      final far = shape.keptRim(far: true);
      if (far != null) {
        face(1, turn((t) => solid.rim(t) + solid.rise, far));
      }
      for (final (from, to) in outlineGenerators(solid, view)) {
        final a = shape.heightOf(from);
        final b = shape.heightOf(to);
        if (a < 0 && b < 0) {
          continue;
        }
        final crossing = a == b ? from : from + (to - from) * (a / (a - b));
        curves.add(
          RoundPartStroke([a < 0 ? crossing : from, b < 0 ? crossing : to]),
        );
      }
      if (solid is ConeShape && shape.heightOf(solid.far) >= 0) {
        extra.add(solid.far);
      }
      final cut = roundPartCut(shape);
      if (cut != null) {
        final frame = cutFrameOf(shape);
        final flatness = camera.screenToWorldLength(roundSectionFlatnessPx);
        // Edge by edge: a chord of an end, a line of the side, or a
        // stretch of the conic.
        for (final edge in cut.edges) {
          switch (edge) {
            case CutChord():
              curves.add(
                RoundPartStroke([frame.lift(edge.start), frame.lift(edge.end)]),
              );
            case CutArc(:final pieces):
              final points = [
                for (final p in edge.polyline(flatness)) frame.lift(p),
              ];
              if (points.length < 2) {
                continue;
              }
              if (cut.edges.length == 1) {
                // A whole curve ends on the point it starts on.
                points[points.length - 1] = points.first;
              }
              curves.add(RoundPartStroke(points, pieces: pieces, frame: frame));
          }
        }
        face(solid is ConeShape ? 1 : 2, [
          for (final p in cut.outline(flatness)) frame.lift(p),
        ]);
      }
  }
  return RoundPartPicture(
    curves,
    convexHull([
      for (final curve in curves)
        for (final p in curve.points) camera.spaceToScreen(p),
      for (final p in extra) camera.spaceToScreen(p),
    ]),
    faces,
  );
}

/// Points of space that bound the part [shape], whatever the view: for
/// a box to fit. Round each kept rim and the cut, a cone's apex, and
/// over a sphere's cap.
List<Vec3> roundPartExtents(CutRoundShape shape) {
  switch (shape.whole) {
    case SphereShape(:final centre, :final radius):
      final (p, q) = _across(shape.normal);
      return [
        // Rings of the sphere level with the plane, from the pole down
        // to the cut or to the far pole.
        for (var ring = 0; ring <= 8; ring++)
          for (var k = 0; k < 16; k++)
            if (math.cos(math.pi * ring / 8) * radius >=
                -shape.heightOf(centre))
              centre +
                  shape.normal * (math.cos(math.pi * ring / 8) * radius) +
                  (p * math.cos(math.pi * k / 8) +
                          q * math.sin(math.pi * k / 8)) *
                      (math.sin(math.pi * ring / 8) * radius),
        if (shape.heightOf(centre).abs() < radius)
          for (var k = 0; k < 32; k++)
            centre -
                shape.normal * shape.heightOf(centre) +
                (p * math.cos(math.pi * k / 16) +
                        q * math.sin(math.pi * k / 16)) *
                    math.sqrt(
                      radius * radius -
                          shape.heightOf(centre) * shape.heightOf(centre),
                    ),
      ];
    case final DiscSolidShape solid:
      final cut = roundPartCut(shape);
      final frame = cutFrameOf(shape);
      return [
        if (shape.keptRim() case final kept?)
          ..._turn(solid.rim, kept, perTurn: 32),
        if (shape.keptRim(far: true) case final kept?)
          ..._turn((t) => solid.rim(t) + solid.rise, kept, perTurn: 32),
        if (solid is ConeShape && shape.heightOf(solid.far) >= 0) solid.far,
        if (cut != null)
          for (final p in cut.outline(solid.radius * 1e-2)) frame.lift(p),
      ];
  }
}

/// Two unit vectors square to [normal] and to each other.
(Vec3, Vec3) _across(Vec3 normal) {
  final n = normal / normal.norm;
  final along = n.x.abs() <= n.y.abs() && n.x.abs() <= n.z.abs()
      ? Vec3.unitX
      : n.y.abs() <= n.z.abs()
      ? Vec3.unitY
      : Vec3.unitZ;
  final first = along - n * along.dot(n);
  final e1 = first / first.norm;
  return (e1, n.cross(e1));
}

/// Points along a stretch of a turn, both ends included; a whole turn
/// ends on its first point exactly.
List<Vec3> _turn(
  Vec3 Function(double angle) at,
  ({double from, double sweep}) kept, {
  int perTurn = discRimSamples,
}) {
  final whole = kept.sweep >= 2 * math.pi;
  final n = math.max(2, (perTurn * kept.sweep / (2 * math.pi)).ceil());
  final first = at(kept.from);
  return [
    first,
    for (var i = 1; i < n; i++) at(kept.from + kept.sweep * i / n),
    if (whole) first else at(kept.from + kept.sweep),
  ];
}

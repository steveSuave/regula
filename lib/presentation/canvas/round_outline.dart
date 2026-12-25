import 'dart:math' as math;
import 'dart:ui';

import '../../domain/math/round_shape.dart';
import '../../domain/math/vec2.dart';
import '../../domain/math/vec3.dart';
import '../../domain/projective/space/round_section.dart';
import 'canvas_viewport.dart';
import 'hidden_line.dart';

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
/// seen on the near side and hidden on the far side, a base's rim is
/// hidden over its far half from above and not at all from below, and
/// ink inside it is hidden by the part in front.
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
  bool hides(Offset point, double depth, double margin) =>
      inFrontOf(point, depth) > margin;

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
    // deeper: the stroke is a segment of space, and a convex solid
    // holds one stretch of it.
    final start = _spaceAt(a, depthA + margin);
    final end = _spaceAt(b, depthB + margin);
    final inside = shape.span(start, end - start);
    if (inside != null) {
      for (final t in [inside.$1, inside.$2]) {
        if (t > 0 && t < 1) {
          cuts.add(t);
        }
      }
    }
    return cuts.length > before || hides(a, depthA, margin);
  }
}

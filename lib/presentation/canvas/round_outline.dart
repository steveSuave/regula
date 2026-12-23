import 'dart:math' as math;
import 'dart:ui';

import '../../domain/math/round_shape.dart';
import 'canvas_viewport.dart';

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

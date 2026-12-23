import 'dart:math' as math;
import 'dart:ui';

import '../../domain/construction/construction.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/construction/style_traits.dart';
import '../../domain/math/vec2.dart';
import 'canvas_viewport.dart';

/// The handle that resizes a selected angle's marker on the figure
/// (intent 008): a round [grip] on the marker's rim, where it meets the
/// angle's second arm. The bisector is where the label sits.
///
/// Dragging the grip changes the marker's radius by the pointer's travel
/// along the arm as the screen shows it, so the grip stays under the
/// finger at any tilt.
class MarkerHandle {
  const MarkerHandle({
    required this.angleId,
    required this.vertex,
    required this.perRadius,
    required this.radius,
  });

  /// The grip's drawn radius: small, for it sits on the figure.
  static const double gripRadius = 7;

  /// The grip's grab radius: a 48 px target, the phone minimum.
  static const double grabRadius = 24;

  /// An arm seen at less than this fraction of its length runs too nearly
  /// along the line of sight for a screen drag to name a radius.
  static const double minForeshortening = 0.2;

  final String angleId;

  /// The angle's vertex on screen.
  final Offset vertex;

  /// How far the grip moves on screen for each pixel of marker radius.
  final Offset perRadius;

  /// The marker's radius now.
  final double radius;

  Offset get grip => vertex + perRadius * radius;

  /// Whether a pointer at [pointer] takes the grip. One nearer the vertex
  /// does not: under a small marker the vertex must stay reachable.
  bool grabs(Offset pointer) {
    final distance = (pointer - grip).distance;
    return distance <= grabRadius && distance <= (pointer - vertex).distance;
  }

  /// The marker's radius when a drag that took this handle at [start] has
  /// reached [pointer].
  double radiusAt(Offset pointer, {required Offset start}) {
    final travel = pointer - start;
    final moved =
        radius +
        (travel.dx * perRadius.dx + travel.dy * perRadius.dy) /
            perRadius.distanceSquared;
    return ((moved / markerRadiusStep).round() * markerRadiusStep).clamp(
      minMarkerRadius,
      maxMarkerRadius,
    );
  }

  /// The handle of [angle] under [camera], or null when it has no value,
  /// or when both its arms are seen nearly end-on.
  static MarkerHandle? of(GeoAngle angle, CanvasViewport camera) {
    final viewport = camera.forObject(angle);
    final Offset vertex;
    final List<Offset> arms;
    final double measure;
    if (angle.angle case final planar?) {
      final flat = viewport.flat.worldToScreen(planar.vertex);
      vertex = viewport.sheetToScreen(flat);
      measure = planar.sweep;
      arms = [
        for (final direction in [
          planar.startDirection.rotated(planar.sweep),
          planar.startDirection,
        ])
          viewport.sheetToScreen(
                flat + viewport.flat.worldToScreenDirection(direction),
              ) -
              vertex,
      ];
    } else if (angle.spaceAngle case final spatial?) {
      vertex = viewport.spaceToScreen(spatial.vertex);
      measure = spatial.measure;
      final pixel = viewport.screenToWorldLength(1);
      arms = [
        for (final direction in [spatial.arm2, spatial.arm1])
          viewport.spaceToScreen(spatial.vertex + direction * pixel) - vertex,
      ];
    } else {
      return null;
    }
    // A right angle's marker is a square, whose corner on the arm is at
    // 0.7 of the radius (`GeometryPainter._rightAngleSquarePath`).
    final reach = (measure - math.pi / 2).abs() <= defaultEpsilon ? 0.7 : 1.0;
    for (final arm in arms) {
      if (arm.distance >= minForeshortening) {
        return MarkerHandle(
          angleId: angle.id,
          vertex: vertex,
          perRadius: arm * reach,
          radius: angle.attributes.angleMarkerRadius,
        );
      }
    }
    return null;
  }

  /// The handle the selection calls for: exactly one object selected, and
  /// it a visible angle. Null otherwise.
  static MarkerHandle? forSelection(
    Construction construction,
    Set<String> selectedIds,
    CanvasViewport viewport,
  ) {
    if (selectedIds.length != 1) {
      return null;
    }
    final object = construction.byId(selectedIds.single);
    return object is GeoAngle && object.attributes.visible
        ? of(object, viewport)
        : null;
  }
}

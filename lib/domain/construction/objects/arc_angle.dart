import '../../math/space_angle_geometry.dart';
import '../../projective/absolute.dart';
import '../geo_object.dart';
import 'great_circle_arc.dart';

/// The angle between two arcs of great circles at an end they share
/// (intent 031, stage B): an angle of a triangle on a sphere.
///
/// It is an angle of space. Its vertex is the shared end and its arms
/// are the directions in which the two arcs leave it, so the marker is
/// drawn in the plane that touches the sphere there and is hidden like
/// every angle of space. Between 0 and a half turn.
///
/// [atEnd] says which end of [arc1] the angle is at, its end and not its
/// start: two arcs can share both.
class ArcAngle extends GeoAngle {
  ArcAngle({
    required super.id,
    required this.arc1,
    required this.arc2,
    required this.atEnd,
    super.attributes,
  }) {
    if (identical(arc1, arc2) || !arc2.hasEnd(vertex)) {
      throw ArgumentError('ArcAngle: two arcs that share the end');
    }
    recompute();
  }

  /// The angle between [arc1] and [arc2] at [vertex], or null when it is
  /// not an end of both or the arcs are one.
  static ArcAngle? at({
    required String id,
    required GreatCircleArc arc1,
    required GreatCircleArc arc2,
    required GeoPoint vertex,
  }) {
    if (identical(arc1, arc2) || !arc1.hasEnd(vertex) || !arc2.hasEnd(vertex)) {
      return null;
    }
    return ArcAngle(
      id: id,
      arc1: arc1,
      arc2: arc2,
      atEnd: !identical(arc1.start, vertex),
    );
  }

  final GreatCircleArc arc1;
  final GreatCircleArc arc2;
  final bool atEnd;

  /// The end the angle is at.
  GeoPoint get vertex => atEnd ? arc1.end : arc1.start;

  SpaceAngleGeometry? _space;

  @override
  Null get angle => null;

  @override
  SpaceAngleGeometry? get spaceAngle => _space;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [arc1, arc2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _space = null;
    final at = vertex.spacePosition;
    final t1 = arc1.tangentAt(vertex);
    final t2 = arc2.tangentAt(vertex);
    if (!absolute.isEuclidean || at == null || t1 == null || t2 == null) {
      return;
    }
    _space = SpaceAngleGeometry.betweenDirections(at, t1, t2);
  }
}

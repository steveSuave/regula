import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/section.dart';
import '../geo_object.dart';

/// The part of [solid] on one side of [plane] (intent 021): a solid
/// again, with a volume, a surface and faces to work in.
///
/// It stores nothing but which solid, which plane and which [side]: +1
/// for the side the plane's normal points to, −1 for the other. Its
/// vertices, loops and edges are found again at every recompute
/// (`cutPolyhedron`), from the same classing and the same cut points as
/// the section of that plane, so the part ends on its section and not
/// beside it, and the two parts of one cut add up to the solid.
///
/// **Faces keep their numbers.** A face the solid has is the same face
/// of the part, with the same coordinates, for as long as any of it is
/// on this side; the cut face comes after them ([cutFace]) and is the
/// plane's own sheet. So what is built in a face stays in that face,
/// and is undefined while the plane has cut the face away whole.
///
/// **It strokes its own edges.** They come and go with the plane, so
/// they cannot be segments beside it as a prism's are.
///
/// Undefined while the plane or the solid is, and while nothing of the
/// solid is on this side. A plane that misses the solid leaves the part
/// on the solid's side the whole of it.
class PolyhedronPart extends GeoPolyhedron {
  PolyhedronPart({
    required super.id,
    required this.solid,
    required this.plane,
    required this.side,
    super.attributes,
  }) {
    if (side != 1 && side != -1) {
      throw ArgumentError.value(side, 'side', 'A side is +1 or -1');
    }
    recompute();
  }

  final GeoPolyhedron solid;
  final GeoPlane plane;

  /// +1 for the side the plane's normal points to, −1 for the other.
  final int side;

  PolyhedronCut? _cut;
  double? _volume;

  /// The number of the cut face: after every face the solid has.
  int get cutFace => solid.faceCount;

  @override
  List<Vec3>? get spaceVertices => _cut?.vertices;

  @override
  List<List<int>> get faces => _cut?.loops ?? const [];

  @override
  List<(int, int)> get edges => _cut?.edges ?? const [];

  @override
  int get faceCount => solid.faceCount + 1;

  @override
  int faceOfLoop(int loop) => _cut!.loopFaces[loop];

  @override
  int vertexName(int index) => _cut!.names[index];

  @override
  int get rootVertexCount => solid.rootVertexCount;

  @override
  bool get strokesOwnEdges => true;

  /// The solid's own ends and the cut face: a frustum's lateral area is
  /// its sides.
  @override
  List<int> get endFaces => [...solid.endFaces, cutFace];

  @override
  double? get volume => _volume;

  /// The solid's frame for a face it has, the plane's for the cut face;
  /// null while no loop of that face is on this side.
  @override
  PlaneFrame? faceFrame(int index) {
    if (faceLoops(index).isEmpty) {
      return null;
    }
    return index == cutFace ? plane.frame : solid.faceFrame(index);
  }

  /// The mean of the face's corners on this side.
  @override
  Vec3? faceAnchor(int index) {
    var sum = Vec3.zero;
    var count = 0;
    for (final loop in faceLoops(index)) {
      for (final corner in loop) {
        sum += corner;
        count++;
      }
    }
    return count == 0 ? null : sum / count.toDouble();
  }

  /// The cut face lies in the plane's sheet, which is there already.
  @override
  Sheet? faceSheet(int index) =>
      index == cutFace ? Sheet.of(plane) : solid.faceSheet(index);

  @override
  List<GeoObject> get parents => [plane, solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _cut = null;
    _volume = null;
    final frame = plane.frame;
    final vertices = solid.spaceVertices;
    if (frame == null || vertices == null) {
      return;
    }
    final loops = solid.faces;
    final cut = cutPolyhedron(
      vertices,
      loops,
      frame.origin,
      frame.normal,
      side: side,
      faceCount: solid.faceCount,
      nameBase: solid.rootVertexCount,
      faceOfLoop: [for (var l = 0; l < loops.length; l++) solid.faceOfLoop(l)],
      names: [for (var i = 0; i < vertices.length; i++) solid.vertexName(i)],
    );
    if (cut == null) {
      return;
    }
    _cut = cut;
    _volume = meshVolume(cut.vertices, cut.loops);
  }
}

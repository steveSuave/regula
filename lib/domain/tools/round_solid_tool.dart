import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/chart_point.dart';
import '../construction/objects/circle_center.dart';
import '../construction/objects/circle_center_point.dart';
import '../construction/objects/cone.dart';
import '../construction/objects/cylinder.dart';
import '../construction/objects/face_plane.dart';
import '../construction/objects/raised_point.dart';
import '../construction/objects/solid_end_circle.dart';
import '../construction/space_incidence.dart';
import '../math/vec2.dart';
import 'plane_scope.dart';
import 'point_resolution.dart';
import 'tool.dart';

/// A centre or a rim point as the tool holds it: [tapped], the point the
/// user sees, [isNew] when the tap made it; and [inPlane], what the base
/// circle is drawn through. The two are one object on the active plane's
/// own sheet, and otherwise [inPlane] is an adapter of [tapped], with
/// [adapterIsNew] when the solid's command has to add it.
typedef _BasePoint = ({
  GeoPoint tapped,
  bool isNew,
  GeoPoint inPlane,
  bool adapterIsNew,
});

/// A solid that stands on a circle: tap the base, then the point it
/// rises to (intent 004, milestone 5). The shared shape of [ConeTool]
/// and [CylinderTool], on the pyramid's and the prism's pattern.
///
/// **The base.** A circle that exists, wherever it is drawn, or a
/// centre and a rim point, which make one in the active plane. Those two
/// may be any points that lie in that plane by construction: one from
/// another sheet, such as a pyramid's apex, comes in through an adapter,
/// as it would for a planar tool (intent 018). The tool makes the adapter
/// itself, because `PlaneScope` hands a tool of space what was tapped,
/// and this one is of space for its last tap. The base must
/// be a whole circle lying in a sheet: an arc, a sector and a conic
/// that is no circle are refused, with the reason.
///
/// **The last tap.** On an existing point, the solid goes to it, and is
/// oblique unless that point is over the centre. Anywhere else it goes
/// to a new point raised over the centre by the radius, on the viewer's
/// side, and that point is handed to the selection ([takeSelection]) so
/// that its lift handle is the next thing under the finger. A solid
/// pulled up this way is right and stays right: its far point is a
/// `RaisedPoint` over the centre, along the base sheet's own normal.
///
/// A circle that was not built on a centre point gets one for the
/// raised point to stand on, hidden: the centre the circle already has,
/// as an object.
///
/// One command for everything the solid needed.
abstract class RoundSolidTool
    implements ToolInputPreview, ScopedTool, HandsOverSelection {
  RoundSolidTool({required this.newId});

  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  GeoCircle? _base;
  _BasePoint? _centre;
  _BasePoint? _rim;
  String? _handOver;

  /// The solid over [base] to [far], and whatever it brings with it,
  /// in the order to add them. Null when that solid is there already.
  List<GeoObject>? build(
    GeoCircle base,
    GeoPoint far,
    Iterable<GeoObject> objects,
  );

  @override
  bool get hasPartialInput => _base != null || _centre != null;

  @override
  List<Vec2> get previewPositions => [
    for (final v in [_centre, _rim])
      if (v != null && v.isNew) ?v.inPlane.position,
  ];

  @override
  List<String> get previewObjectIds => [
    for (final v in [_centre, _rim])
      if (v != null && !v.isNew) v.tapped.id,
    if (_base != null && _rim == null) _base!.id,
  ];

  @override
  String? takeSelection() {
    final id = _handOver;
    _handOver = null;
    return id;
  }

  @override
  ToolResult onInput(ToolInput input) {
    if (!input.absolute.isEuclidean) {
      return const ToolIgnored();
    }
    if (_base != null) {
      return _rise(input);
    }
    return _centre == null ? _first(input) : _close(input);
  }

  /// [resolved] as a point the base circle can be drawn through in the
  /// active plane, or null when it is not in that plane by construction.
  _BasePoint? _inActivePlane(ResolvedPoint resolved, ToolInput input) {
    final (:point, :isNew) = resolved;
    final plane = input.plane;
    final sheet = plane == null ? Sheet.base : Sheet.of(plane);
    // On the sheet is not enough: a point lifted off it has no value there.
    if (point.sheet == sheet && point.projPoint != null) {
      return (tapped: point, isNew: isNew, inPlane: point, adapterIsNew: false);
    }
    if (plane == null || !liesIn(point, plane)) {
      return null;
    }
    final existing = adapterOf(point, plane, input.objects);
    return (
      tapped: point,
      isNew: isNew,
      inPlane: existing is ChartPoint
          ? existing
          : ChartPoint(id: newId(), source: point, plane: plane),
      adapterIsNew: existing is! ChartPoint,
    );
  }

  ToolResult _first(ToolInput input) {
    final hit = input.hit;
    if (hit is! GeoPoint) {
      // A circle under the tap, with no point on top of it: the base.
      final circle = input.hits.whereType<GeoCircle>().firstOrNull;
      if (circle != null) {
        if (baseDiscOf(circle) == null) {
          return const ToolRefused(ScopeRefusal.notAWholeCircle);
        }
        _base = circle;
        return const ToolAccepted();
      }
    }
    final resolved = tryResolvePoint(input, newId);
    if (resolved == null) {
      return const ToolIgnored();
    }
    final centre = _inActivePlane(resolved, input);
    if (centre == null) {
      return const ToolRefused(ScopeRefusal.notInPlane);
    }
    _centre = centre;
    return const ToolAccepted();
  }

  ToolResult _close(ToolInput input) {
    final resolved = tryResolvePoint(input, newId);
    final centre = _centre!;
    if (resolved == null || identical(resolved.point, centre.tapped)) {
      return const ToolIgnored();
    }
    final rim = _inActivePlane(resolved, input);
    if (rim == null) {
      return const ToolRefused(ScopeRefusal.notInPlane);
    }
    final circle = CircleCenterPoint(
      id: newId(),
      center: centre.inPlane,
      onCircle: rim.inPlane,
    );
    if (baseDiscOf(circle) == null) {
      // Two points in one place: no radius.
      return const ToolIgnored();
    }
    _rim = rim;
    _base = circle;
    return const ToolAccepted();
  }

  ToolResult _rise(ToolInput input) {
    final base = _base!;
    final disc = baseDiscOf(base);
    if (disc == null) {
      // It stopped being a circle while the tool held it.
      reset();
      return const ToolIgnored();
    }
    final baseIsNew = _rim != null;
    final hit = input.hit;
    final created = <GeoObject>[
      for (final v in [_centre, _rim])
        if (v != null) ...[
          if (v.isNew) v.tapped,
          if (v.adapterIsNew) v.inPlane,
        ],
      if (baseIsNew) base,
    ];
    final GeoPoint far;
    final bool farIsNew;
    if (hit is GeoPoint) {
      if (identical(hit, _centre?.tapped) || identical(hit, _rim?.tapped)) {
        return const ToolIgnored();
      }
      far = hit;
      farIsNew = false;
    } else {
      final foot = _centreOf(base, input.objects, created);
      far = RaisedPoint(
        id: newId(),
        foot: foot,
        height: input.viewerSide * disc.radius,
        plane: base.sheet.plane,
      );
      created.add(far);
      farIsNew = true;
    }
    final built = build(base, far, input.objects);
    if (built == null) {
      reset();
      return const ToolIgnored();
    }
    created.addAll(built);
    reset();
    _handOver = farIsNew ? far.id : null;
    return ToolCommitted(
      MacroCommand([for (final object in created) AddObjectCommand(object)]),
    );
  }

  /// The centre of [base] as a point of the construction: the point the
  /// circle was drawn about, the centre object it already has, or a new
  /// one, hidden, added to [created].
  GeoPoint _centreOf(
    GeoCircle base,
    Iterable<GeoObject> objects,
    List<GeoObject> created,
  ) {
    if (base is CircleCenterPoint) {
      return base.center;
    }
    for (final object in objects) {
      if (object is CircleCenter && identical(object.circle, base)) {
        return object;
      }
    }
    final centre = CircleCenter(
      id: newId(),
      circle: base,
      attributes: const ObjectAttributes(visible: false),
    );
    created.add(centre);
    return centre;
  }

  @override
  void reset() {
    _base = null;
    _centre = null;
    _rim = null;
    _handOver = null;
  }
}

/// Cone: a circle and an apex.
class ConeTool extends RoundSolidTool {
  ConeTool({required super.newId});

  @override
  List<GeoObject>? build(
    GeoCircle base,
    GeoPoint far,
    Iterable<GeoObject> objects,
  ) {
    if (objects.any(
      (o) => o is Cone && identical(o.base, base) && identical(o.apex, far),
    )) {
      return null;
    }
    return [Cone(id: newId(), base: base, apex: far)];
  }
}

/// Cylinder: a circle and the centre of the far end. The far end comes
/// with it as a plane and the circle drawn there, so that the far
/// circle is a circle like the base: something to put a point on.
class CylinderTool extends RoundSolidTool {
  CylinderTool({required super.newId});

  @override
  List<GeoObject>? build(
    GeoCircle base,
    GeoPoint far,
    Iterable<GeoObject> objects,
  ) {
    if (objects.any(
      (o) => o is Cylinder && identical(o.base, base) && identical(o.top, far),
    )) {
      return null;
    }
    final solid = Cylinder(id: newId(), base: base, top: far);
    final end = FacePlane(id: newId(), solid: solid, face: Cylinder.farEnd);
    return [solid, end, SolidEndCircle(id: newId(), plane: end)];
  }
}

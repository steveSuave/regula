import '../commands/add_object_command.dart';
import '../commands/command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../math/vec2.dart';
import 'plane_target.dart';
import 'point_resolution.dart';
import 'tool.dart';
import 'transform_equivalence.dart';
import 'transform_images.dart';

export 'transform_images.dart' show ObjectTransform;

/// The Phase 24 transform tool: applies one of the isometries — or, since
/// Phase 68, a dilation — to a point *or* a whole curve, replacing the
/// four Phase 15 point-only wirings.
///
/// The transformee is always the **first** input. A first tap whose
/// best-ranked in-threshold curve is a supported source picks that curve —
/// consulted *before* the point-resolution ladder, which would otherwise
/// glue a `PointOnObject` to the very curve being transformed. A first
/// tap on a point (or empty canvas) enters point mode, which behaves
/// exactly like the Phase 15 tools, including reflect's point + line in
/// either order and the shared resolution ladder for the later parameter
/// taps (center, vector tail and tip).
///
/// Curve mode builds the **same kind again over transform-point images
/// of what the curve rests on**, all in one `MacroCommand` and with no
/// new object kinds: see [TransformImages], which says which kinds have
/// an image, how orientation is kept, and that a point the transform
/// holds in place is its own image. A polygon is taken by a tap like any
/// curve (intent 027). Image points are committed visible (usable
/// geometry). A curve with no image is ignored as a transformee, though
/// any `GeoLine` still serves as reflect's mirror.
///
/// Images are reused across gestures (Phase 40): an image point or a
/// rebuilt curve that is in the construction already
/// ([equivalentExisting]) is used and not made again, so transforming a
/// figure side by side images each shared vertex once. A commit that
/// would add nothing refuses the tap instead ([ToolIgnored]), keeping the
/// collected state.
///
/// **In space** (intent 026). A translation, a reflection in a point and
/// a dilation are maps of space, and the tool is then a tool of space
/// ([scope]): it is handed whatever is tapped, a point lifted off its
/// plane, a solid, a sphere, a plane, and the centre or the vector may
/// be any point. The active plane has no say, so the tool keeps its two
/// rules itself: the plane being worked in is ground and not an object
/// ([isGroundUnder]), and no tap makes a point behind a solid. A
/// reflection in a line and a rotation about a point stay tools of the
/// active plane.
class TransformObjectTool
    implements ToolInputPreview, TakesSelection, ScopedTool {
  TransformObjectTool.reflectAboutLine({required this.newId})
    : transform = ObjectTransform.reflectAboutLine,
      angle = null,
      ratio = null;

  TransformObjectTool.reflectAboutPoint({required this.newId})
    : transform = ObjectTransform.reflectAboutPoint,
      angle = null,
      ratio = null;

  TransformObjectTool.rotate({required this.newId, required double this.angle})
    : transform = ObjectTransform.rotate,
      ratio = null;

  TransformObjectTool.translate({required this.newId})
    : transform = ObjectTransform.translate,
      angle = null,
      ratio = null;

  /// The mirror image in a plane (intent 026): the object, then the
  /// plane, which may be a face of a solid.
  TransformObjectTool.reflectInPlane({required this.newId})
    : transform = ObjectTransform.reflectInPlane,
      angle = null,
      ratio = null;

  /// A turn about a line (intent 026): the object, then the line. A
  /// positive [angle] turns anticlockwise as the viewer sees it when the
  /// line is tapped.
  TransformObjectTool.rotateAboutLine({
    required this.newId,
    required double this.angle,
  }) : transform = ObjectTransform.rotateAboutLine,
       ratio = null;

  TransformObjectTool.dilate({required this.newId, required double this.ratio})
    : transform = ObjectTransform.dilate,
      angle = null {
    if (!ratio!.isFinite) {
      throw ArgumentError.value(ratio, 'ratio', 'must be finite');
    }
  }

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  ToolScope get scope => transform.inSpace ? ToolScope.space : ToolScope.plane;

  final ObjectTransform transform;

  /// Rotation angle in radians, counter-clockwise; non-null exactly for
  /// [ObjectTransform.rotate] (chosen in a dialog before activation, like
  /// the segment-ratio tool's ratio).
  final double? angle;

  /// Dilation scale factor about the center tap; non-null exactly for
  /// [ObjectTransform.dilate] (dialog-chosen like [angle]). Finite,
  /// negative allowed (far side of the center); the dialog additionally
  /// refuses 0, which would collapse every image onto the center.
  final double? ratio;

  /// Point-mode transformee (tapped existing point, or a new free point
  /// from an empty-canvas tap).
  GeoPoint? _point;
  bool _pointIsNew = false;

  /// Curve-mode transformee (a supported source, see class doc).
  GeoObject? _source;

  /// Reflect's axis when a non-transformable line was tapped *first*
  /// (Phase 15's either-order); a supported line tapped first sits in
  /// [_source] instead and only becomes the mirror if a point follows.
  GeoLine? _mirror;

  /// Parameter points after the transformee: reflect-about-point's and
  /// rotate's center, translate's vector tail and tip.
  final List<({GeoPoint point, bool isNew})> _params = [];

  /// The figure to transform as a whole (intent 027): what the selection
  /// held that has an image, when the tool was picked. Empty when the
  /// tool works by taps. With a figure, every tap is a parameter: the
  /// mirror, the centre, the vector.
  List<GeoObject> _figure = const [];
  int _leftOut = 0;
  Set<String>? _figureResult;

  @override
  void offerSelection(List<GeoObject> selected, {int elsewhere = 0}) {
    final all = Set<GeoObject>.identity()..addAll(selected);
    final figure = [
      for (final object in selected)
        if (TransformImages.hasImage(transform, object, figure: all)) object,
    ];
    _figure = figure;
    _leftOut = figure.isEmpty ? 0 : selected.length - figure.length + elsewhere;
  }

  @override
  int get figureSize => _figure.length;

  @override
  int get leftOut => _leftOut;

  @override
  Set<String>? takeFigureResult() {
    final result = _figureResult;
    _figureResult = null;
    return result;
  }

  int get _paramCount => switch (transform) {
    ObjectTransform.reflectAboutLine ||
    ObjectTransform.reflectInPlane ||
    ObjectTransform.rotateAboutLine => 0,
    ObjectTransform.reflectAboutPoint ||
    ObjectTransform.rotate ||
    ObjectTransform.dilate => 1,
    ObjectTransform.translate => 2,
  };

  /// The line a point-mode commit would reflect across: a mirror-first
  /// line, or a line collected as [_source] awaiting the either-order
  /// resolution.
  GeoLine? get _pendingMirror {
    if (_mirror case final mirror?) {
      return mirror;
    }
    if (_source case final GeoLine line) {
      return line;
    }
    return null;
  }

  /// Only *new* points get markers (they aren't in the construction yet
  /// — a free transformee, or a param tap's glued/crossing snap); every
  /// consumed existing object is haloed via [previewObjectIds].
  @override
  bool get hasPartialInput =>
      _figure.isNotEmpty ||
      _point != null ||
      _source != null ||
      _mirror != null ||
      _params.isNotEmpty;

  @override
  List<Vec2> get previewPositions => [
    if (_pointIsNew) ?_point?.position,
    for (final p in _params)
      if (p.isNew) ?p.point.position,
  ];

  @override
  List<String> get previewObjectIds => [
    for (final object in _figure) object.id,
    if (!_pointIsNew) ?_point?.id,
    ?_source?.id,
    ?_mirror?.id,
    for (final p in _params)
      if (!p.isNew) p.point.id,
  ];

  @override
  ToolResult onInput(ToolInput tap) {
    _figureResult = null;
    // A tool of space is handed the ground with everything else: it is
    // where the tap falls, not what it is on.
    final input = transform.inSpace
        ? tap.withHits([
            for (final hit in tap.hits)
              if (!isGroundUnder(hit, tap)) hit,
          ])
        : tap;
    // The tap was on a solid, a sphere or a plane, and found nothing the
    // tool is handed: every path from here would make a point of the
    // active plane behind it, which looks as if the object was taken
    // (intent 026). Refused, with the reason.
    if (input.hits.isEmpty && input.seenThrough != null) {
      return ToolRefused(
        transform == ObjectTransform.rotate
            ? ScopeRefusal.rotateInPlane
            : ScopeRefusal.transformInPlane,
      );
    }
    if (_figure.isNotEmpty) {
      return switch (transform) {
        ObjectTransform.reflectAboutLine => _collectFigureMirror(input),
        // The mirror may be the active plane: the tap as it came.
        ObjectTransform.reflectInPlane => _collectMirrorPlane(tap),
        ObjectTransform.rotateAboutLine => _collectAxis(tap),
        _ => _collectParam(input),
      };
    }
    if (_point == null && _source == null && _mirror == null) {
      return _collectTransformee(input);
    }
    return switch (transform) {
      ObjectTransform.reflectAboutLine => _collectMirrorOrPoint(input),
      ObjectTransform.reflectInPlane => _collectMirrorPlane(tap),
      ObjectTransform.rotateAboutLine => _collectAxis(tap),
      _ => _collectParam(input),
    };
  }

  /// A figure's reflection needs only its mirror: the best-ranked line
  /// under the tap, a point of it tapped or not.
  ToolResult _collectFigureMirror(ToolInput input) {
    for (final object in input.hits) {
      if (object is GeoLine) {
        return _commitFigure(input.objects, mirror: object);
      }
    }
    return const ToolIgnored();
  }

  /// The mirror of a reflection in a plane: a plane's patch or a face
  /// of a solid under the tap, the active plane included, since the tool
  /// has said a plane is next. A face that has no plane yet gets one,
  /// added by the same command. An object mirrored in itself is itself.
  ToolResult _collectMirrorPlane(ToolInput tap) {
    final target = planeTargetOf(tap, newId, takeActive: true);
    if (target == null) {
      return const ToolRefused(ScopeRefusal.wantsPlane);
    }
    final mirror = target.plane;
    if (identical(mirror, _source)) {
      return const ToolIgnored();
    }
    return _commit(
      tap.objects,
      null,
      _held(tap.objects),
      newPoint: _pointIsNew,
      figure: _figure.isNotEmpty,
      mirrorPlane: mirror,
      newPlane: target.isNew,
    );
  }

  /// What the tool holds to transform: the figure, as far as it is still
  /// in the construction, or the one object tapped.
  List<GeoObject> _held(Iterable<GeoObject> objects) {
    if (_figure.isEmpty) {
      return [_point ?? _source!];
    }
    final present = Set<GeoObject>.identity()..addAll(objects);
    return [
      for (final object in _figure)
        if (present.contains(object)) object,
    ];
  }

  /// The axis of a turn about a line: the nearest line, segment or ray
  /// under the tap, an edge of a solid among them. A line turned about
  /// itself is itself.
  ///
  /// **The turn's sense is read here, once.** The angle was asked for as
  /// a turn on the screen, anticlockwise when positive, and is stored
  /// about the line's own direction: with the same sign when that
  /// direction points at the viewer, the opposite when it points away.
  /// Turning the camera afterwards changes nothing. A line seen exactly
  /// side-on has no sense on the screen, and its own direction decides.
  ToolResult _collectAxis(ToolInput tap) {
    final axis = tap.hits.whereType<GeoLine>().firstOrNull;
    if (axis == null) {
      return const ToolRefused(ScopeRefusal.wantsLine);
    }
    if (identical(axis, _source)) {
      return const ToolIgnored();
    }
    final along = axis.spaceLine?.direction;
    final view = tap.viewDirection;
    final away = along == null || view == null ? 0.0 : along.dot(view);
    return _commit(
      tap.objects,
      null,
      _held(tap.objects),
      newPoint: _pointIsNew,
      figure: _figure.isNotEmpty,
      axis: axis,
      angle: away > 0 ? -angle! : angle!,
    );
  }

  /// Slot 1. A tapped point wins (matching the ladder's first rung); else
  /// the best-ranked in-threshold curve decides: supported → curve-mode
  /// transformee, a line under reflect → mirror-first, anything else →
  /// ignored. Only a tap with no usable hit at all falls through to a new
  /// free point — never the gluing/crossing rungs of the ladder (see
  /// class doc).
  ToolResult _collectTransformee(ToolInput input) {
    if (input.hit case final GeoPoint hit) {
      _point = hit;
      _pointIsNew = false;
      return const ToolAccepted();
    }
    for (final object in input.hits) {
      if (object is GeoPoint) {
        continue;
      }
      // No mirror keeps it in its plane, so it is said at once and not
      // after a plane has been tapped for nothing.
      if ((transform == ObjectTransform.reflectInPlane ||
              transform == ObjectTransform.rotateAboutLine) &&
          TransformImages.needsSheet(object)) {
        return const ToolRefused(ScopeRefusal.noImageInMirror);
      }
      if (_isSupportedSource(object)) {
        _source = object;
        return const ToolAccepted();
      }
      if (transform == ObjectTransform.reflectAboutLine && object is GeoLine) {
        _mirror = object;
        return const ToolAccepted();
      }
      return const ToolIgnored();
    }
    // A tap that names no point of the active plane makes none.
    if (!input.placed) {
      return const ToolIgnored();
    }
    _point = input.freePoint(id: newId());
    _pointIsNew = true;
    return const ToolAccepted();
  }

  bool _isSupportedSource(GeoObject object) =>
      TransformImages.hasImage(transform, object);

  /// Reflect's slot 2, preserving `PointAndLineTool`'s behavior exactly:
  /// with the point slot filled only a line commits; with a line pending,
  /// a point (or an empty-canvas tap creating one) commits the point
  /// reflection — either order — while a *second* line commits the
  /// curve-mode image of the first. Circles, angles and polygons are
  /// ignored, as is the source line itself (a line reflected across
  /// itself is itself).
  ToolResult _collectMirrorOrPoint(ToolInput input) {
    switch (input.hit) {
      case final GeoPoint hit:
        final mirror = _pendingMirror;
        if (_point != null || mirror == null) {
          return const ToolIgnored();
        }
        _point = hit;
        _pointIsNew = false;
        final result = _commitPoint(input.objects, mirror: mirror);
        if (result is! ToolCommitted) {
          // Duplicate image refused: unwind the tap, keep the mirror.
          _point = null;
        }
        return result;
      case final GeoLine hit:
        if (_point != null) {
          return _commitPoint(input.objects, mirror: hit);
        }
        if (_source != null) {
          if (identical(hit, _source)) {
            return const ToolIgnored();
          }
          return _commitSource(input.objects, mirror: hit);
        }
        return const ToolIgnored();
      case GeoCircle() ||
          GeoAngle() ||
          GeoPolygon() ||
          GeoMeasurement() ||
          GeoLocus() ||
          GeoPlane() ||
          GeoSolid() ||
          GeoText():
        return const ToolIgnored();
      case null:
        final mirror = _pendingMirror;
        if (_point != null || mirror == null) {
          return const ToolIgnored();
        }
        _point = input.freePoint(id: newId());
        _pointIsNew = true;
        return _commitPoint(input.objects, mirror: mirror);
    }
  }

  /// Slots 2+ for the point-parameterized transforms: the full resolution
  /// ladder, exactly like `MultiPointTool.collectVertex` — parameter taps
  /// may reuse points, glue to curves or snap to crossings. An existing
  /// point already collected (as transformee or earlier parameter) is
  /// refused, matching `MultiPointTool`'s distinctness rule.
  ToolResult _collectParam(ToolInput tap) {
    final input = transform.inSpace ? _pointTap(tap) : tap;
    if (input == null) {
      return const ToolRefused(ScopeRefusal.wantsPoint);
    }
    final resolved = tryResolvePoint(input, newId);
    if (resolved == null) {
      return const ToolIgnored();
    }
    if (!resolved.isNew &&
        (identical(resolved.point, _point) ||
            _params.any((p) => identical(p.point, resolved.point)))) {
      return const ToolIgnored();
    }
    _params.add(resolved);
    if (_params.length < _paramCount) {
      return const ToolAccepted();
    }
    final result = _figure.isNotEmpty
        ? _commitFigure(input.objects)
        : _point != null
        ? _commitPoint(input.objects)
        : _commitSource(input.objects);
    if (result is! ToolCommitted) {
      // Duplicate image refused: unwind the tap, keep the earlier slots.
      _params.removeLast();
    }
    return result;
  }

  /// [tap] as a tap for a point, for a tool of space: an existing point
  /// wherever it is, else only what a point can be glued to from where
  /// the tap fell in the active plane, a curve of that plane's sheet or
  /// a line of space. Null when the tap was on a solid, a sphere or a
  /// plane and found none of those: a point behind it is not what was
  /// meant.
  ToolInput? _pointTap(ToolInput tap) {
    if (tap.hit is GeoPoint) {
      return tap;
    }
    final plane = tap.plane;
    final sheet = plane == null ? Sheet.base : Sheet.of(plane);
    bool gluable(GeoObject hit) => switch (hit) {
      GeoLine() =>
        (hit.sheet == sheet && hit.projLine != null) ||
            (hit.line == null && hit.hasSpaceExtent) ||
            (hit.line != null && hit.sheet != sheet),
      GeoCircle() => hit.sheet == sheet,
      _ => false,
    };
    final usable = [
      for (final hit in tap.hits)
        if (hit is GeoPoint || gluable(hit)) hit,
    ];
    if (usable.isEmpty && tap.hits.any(_isSolidGround)) {
      return null;
    }
    return tap.withHits(usable);
  }

  /// What a planar tool sees through and a tap for a point must not: a
  /// solid, a plane's patch, a region over points of space.
  static bool _isSolidGround(GeoObject hit) =>
      hit is GeoSolid ||
      hit is GeoPlane ||
      (hit is GeoPolygon && hit.polygonLoops.isEmpty);

  /// The builder of this gesture's images; reads [_params], so it must be
  /// made before [reset].
  TransformImages _images(
    Iterable<GeoObject> objects,
    GeoLine? mirror, {
    GeoPlane? mirrorPlane,
    GeoLine? axis,
    double? angle,
  }) => TransformImages(
    transform: transform,
    newId: newId,
    objects: objects,
    mirror: mirror,
    mirrorPlane: mirrorPlane,
    axis: axis,
    params: [for (final p in _params) p.point],
    angle: angle ?? this.angle,
    ratio: ratio,
  );

  /// Point-mode commit: new points in tap order, then the image — a bare
  /// `AddObjectCommand` when every input was an existing object, matching
  /// the Phase 15 tools.
  ///
  /// An image that already exists (same transformee instance, same mirror
  /// / center / vector, equal angle — see [equivalentExisting]) would make
  /// the whole commit a no-op, so the tap is refused instead: the caller
  /// unwinds its tentative slot and the collected state stays (Phase 40).
  ToolResult _commitPoint(Iterable<GeoObject> objects, {GeoLine? mirror}) {
    final point = _point!;
    return _commit(objects, mirror, [point], newPoint: _pointIsNew);
  }

  /// Curve-mode commit: new parameter points, then one image per distinct
  /// defining point, then the rebuilt curve — dependency order, one
  /// command, everything visible ([TransformImages]).
  ///
  /// A rebuilt curve that already exists means every image point was
  /// reused too (its parents are those images), the commit would add
  /// nothing, and the tap is refused like [_commitPoint]'s duplicate.
  ToolResult _commitSource(Iterable<GeoObject> objects, {GeoLine? mirror}) =>
      _commit(objects, mirror, [_source!]);

  /// Figure commit: the image of everything in the figure that is still
  /// in the construction, in one command. The image is what the tool
  /// leaves for the selection ([takeFigureResult]). A figure whose whole
  /// image is there already adds nothing: the tap is refused, with the
  /// reason, and the figure kept.
  ToolResult _commitFigure(Iterable<GeoObject> objects, {GeoLine? mirror}) {
    final present = Set<GeoObject>.identity()..addAll(objects);
    return _commit(objects, mirror, [
      for (final object in _figure)
        if (present.contains(object)) object,
    ], figure: true);
  }

  ToolResult _commit(
    Iterable<GeoObject> objects,
    GeoLine? mirror,
    List<GeoObject> sources, {
    bool newPoint = false,
    bool figure = false,
    GeoPlane? mirrorPlane,
    bool newPlane = false,
    GeoLine? axis,
    double? angle,
  }) {
    final built = _images(
      objects,
      mirror,
      mirrorPlane: mirrorPlane,
      axis: axis,
      angle: angle,
    ).build(sources);
    // Nothing could be built because the transform would carry it out
    // of the plane it is drawn in: said, whatever the view.
    if (built.images.isEmpty && built.leftInPlane > 0) {
      return ToolRefused(
        mirrorPlane != null || axis != null
            ? ScopeRefusal.noImageInMirror
            : ScopeRefusal.staysInPlane,
      );
    }
    if (built.added.isEmpty) {
      // One tapped object: silent, as a duplicate always was (and said in
      // the 3D view). A figure: said everywhere, because a selection, a
      // menu and a tap that end in nothing look like a broken tool.
      return figure
          ? const ToolRefused(ScopeRefusal.alreadyThere)
          : const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final params = List.of(_params);
    reset();
    if (figure) {
      _figureResult = {for (final image in built.images) image.id};
    }
    final commands = <Command>[
      // A face's plane made for this mirror, ahead of what reads it.
      if (newPlane) AddObjectCommand(mirrorPlane!),
      if (newPoint) AddObjectCommand(sources.single),
      for (final p in params)
        if (p.isNew) AddObjectCommand(p.point),
      for (final object in built.added) AddObjectCommand(object),
    ];
    return ToolCommitted(
      commands.length == 1 ? commands.single : MacroCommand(commands),
    );
  }

  @override
  void reset() {
    _figure = const [];
    _leftOut = 0;
    _point = null;
    _pointIsNew = false;
    _source = null;
    _mirror = null;
    _params.clear();
  }
}

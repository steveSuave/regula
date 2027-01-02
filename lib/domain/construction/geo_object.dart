import '../math/angle_geometry.dart';
import '../math/circle_eq.dart';
import '../math/line_eq.dart';
import '../math/round_shape.dart';
import '../math/space_angle_geometry.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import '../projective/absolute.dart';
import '../projective/conic_matrix.dart';
import '../projective/conic_shape.dart';
import '../projective/curve_parameter.dart';
import '../projective/kernel_origin.dart';
import '../projective/proj_line.dart';
import '../projective/proj_point.dart';
import '../projective/space/line3.dart';
import '../projective/space/plane3.dart';
import '../projective/space/plane_frame.dart';
import '../projective/space/point3.dart';
import '../projective/space/space_metric.dart';
import '../projective/tolerances.dart';
import 'kernel_frame.dart';
import 'object_attributes.dart';

/// The plane an object's planar values are written in: the base plane, a
/// plane of the construction, or none (see [GeoObject.sheet]).
///
/// Two sheets are the same exactly when they are the same plane *object*:
/// a `ThreePointPlane` through three base points coincides with the base
/// plane and is still another sheet, because whether two objects share
/// coordinates is a matter of how they were built, not of where they
/// are.
final class Sheet {
  const Sheet._(this.plane, this.exists);

  /// The sheet that is the plane [plane].
  const Sheet.of(GeoPlane this.plane) : exists = true;

  /// The base plane, `z = 0`: where every planar document lives.
  static const Sheet base = Sheet._(null, true);

  /// No sheet: an object of space with no planar value.
  static const Sheet none = Sheet._(null, false);

  /// The plane, or null for [base] and [none].
  final GeoPlane? plane;

  /// False only for [none].
  final bool exists;

  bool get isBase => exists && plane == null;

  /// The sheet's coordinates: the base frame, the plane's own frame
  /// (null while the plane is undefined), or null for [none].
  PlaneFrame? get frame => !exists
      ? null
      : switch (plane) {
          null => PlaneFrame.base,
          final plane => plane.frame,
        };

  @override
  bool operator ==(Object other) =>
      other is Sheet && other.exists == exists && identical(other.plane, plane);

  @override
  int get hashCode => Object.hash(exists, identityHashCode(plane));

  @override
  String toString() => !exists
      ? 'Sheet.none'
      : plane == null
      ? 'Sheet.base'
      : 'Sheet.of(${plane!.id})';
}

/// Base of every object in the construction graph.
///
/// The hierarchy is sealed at the *kind* level: every object is a
/// [GeoPoint], a [GeoLine], a [GeoCircle], a [GeoAngle], a [GeoPolygon],
/// a [GeoMeasurement], a [GeoLocus], a [GeoText], a [GeoPlane] or a
/// [GeoSolid], so kind-switches are exhaustive.
/// The kinds themselves are open — concrete objects
/// (`FreePoint`, `Midpoint`, …) live one-per-file under `objects/`,
/// which Dart's `sealed` would forbid on the root class directly.
///
/// Derived objects are pure functions of their [parents]: [recompute]
/// re-reads the parents' current state and updates this object's cached
/// geometry. The `Construction` DAG guarantees parents are recomputed
/// first (insertion order is a topological order).
///
/// An object can be *undefined* ([isDefined] is false) when its parents
/// are in a degenerate configuration — coincident points defining a line,
/// circles that stopped intersecting mid-drag. Undefined objects stay in
/// the graph and come back to life when the degeneracy passes; consumers
/// (painter, hit tester) must skip them while undefined.
///
/// **The one degeneracy convention (Phase 121): the projective value is
/// total, the projection is nullable.** A degeneracy is a *value*, not an
/// absence — two coincident points join to the zero triple, three
/// collinear points circumscribe the line pair of their line with the
/// line at infinity, two parallels meet at a point at infinity. So a
/// kind's [GeoPoint.projPoint] / [GeoLine.projLine] / [GeoCircle.conic]
/// answers null in exactly two situations and no others: a parent's own
/// projective value is null, or the computed homogeneous value is the
/// **zero triple**, which is not a projective object at all. Everything
/// else — "is it real", "is it finite", "is it a circle rather than some
/// other conic" — is the *projection's* question, which is why
/// [isDefined] means "real and finite after projection" and nothing
/// weaker. The epsilon bands V1 used to null things out with (a tangency
/// window, a parallel gate, a concentricity guard) are gone: near-degenerate
/// input now yields genuine faraway geometry, and only exact degeneracy
/// degenerates.
///
/// Four sanctioned exceptions, each argued where it lives rather than
/// here: a `FreePoint` lifted off its sheet has no value in it (intent
/// 004 — the test is `height != 0`, exact, so there is no band); the realness gate shared by `IntersectionPoint` and
/// `TangentLine` (a *complex* carrier or pole yields nothing rather than
/// a mined real point — Phase 110, and named for both kinds since the
/// Phase 136c audit), `PointOnObject` on a carrier with no chart
/// (§Parameterization keeps carrier parameters real), and the Phase 112
/// consumer kinds, whose outputs are chart quantities by definition.
///
/// Everything *else* that nulls a projective value off a chart reading is
/// a defect, and one the suite cannot see: `Segment` and `Ray` (Phase
/// 136b) and `Sector` (Phase 136c) each read as correct under every
/// static test and each meant the object could not be continued through.
/// Phase 136c swept all 52 kinds for the shape; its result is in
/// `docs/archive/TODO-completed-phases.md`.
sealed class GeoObject {
  GeoObject({required this.id, ObjectAttributes? attributes})
    : attributes = attributes ?? const ObjectAttributes();

  /// Stable unique id; referenced by the save format and dependents lookup.
  final String id;

  /// Display attributes. Mutable, but only via `ChangeAttributesCommand`.
  ObjectAttributes attributes;

  /// The objects this one is derived from, in construction order.
  /// Empty for free points. Fixed for the object's lifetime.
  List<GeoObject> get parents;

  /// Whether the object currently has valid geometry (see class doc).
  bool get isDefined;

  /// This object's **sheet**: the plane its planar values (`projPoint`,
  /// `projLine`, `conic`, and their projections) are written in — the
  /// base plane, a [GeoPlane], or none.
  ///
  /// The planar kernel is the space kernel's chart (DECISIONS §"Sheets: a
  /// plane is a chart of one space"): a planar kind computes exactly as
  /// it always did, and its sheet says where in space that computation
  /// sits. The sheet is structure, fixed for the object's lifetime like
  /// its [parents], and derived from them: an object with no parents is
  /// on the base plane; one whose parents share a sheet is on it; one
  /// whose parents do not has none, and so has no planar value. The few
  /// kinds that choose their sheet (a free point placed in a plane, an
  /// adapter into one) or have none by nature (a plane, a line two
  /// planes share) override this.
  Sheet get sheet => _sheet ??= _commonSheet();
  Sheet? _sheet;

  Sheet _commonSheet() {
    final all = parents;
    if (all.isEmpty) {
      return Sheet.base;
    }
    final first = all.first.sheet;
    for (final parent in all.skip(1)) {
      if (parent.sheet != first) {
        return Sheet.none;
      }
    }
    return first;
  }

  /// The coordinates of the [sheet], or null: when there is no sheet, or
  /// while the plane it is has no frame (it is undefined).
  PlaneFrame? get sheetFrame => sheet.frame;

  /// The frame of the construction this object is in, or null while it is
  /// in none: a tool's preview, or a figure a test builds by hand.
  KernelFrame? _kernelFrame;

  /// The frame this object is written in: its construction's, or outside
  /// one the frame its parents were made for. Null for a figure built by
  /// hand, which is written from the world's origin.
  KernelFrame? get kernelFrame =>
      _kernelFrame ?? parents.firstOrNull?.kernelFrame;

  /// Puts this object in [frame]. `Construction.add` calls it and then
  /// recomputes the object; a free point made for a construction takes
  /// the frame when it is made, so what a tool previews from it before
  /// adding either is written beside the same origin.
  void attachTo(KernelFrame frame) => _kernelFrame = frame;

  /// The origin of the base plane of this object's construction (intent
  /// 025). Outside a construction it is the parents', which must agree:
  /// values written relative to two origins must never meet. With no
  /// parents it is zero.
  KernelOrigin get baseOrigin {
    final frame = _kernelFrame;
    if (frame != null) return frame.origin;
    final all = parents;
    if (all.isEmpty) return KernelOrigin.zero;
    final first = all.first.baseOrigin;
    assert(
      all.every((parent) => parent.baseOrigin == first),
      '$runtimeType $id is built from parents with different kernel origins',
    );
    return first;
  }

  /// What this object's planar values (`projPoint`, `projLine`, `conic`)
  /// are written relative to: [baseOrigin] on the base plane, and zero on
  /// any other sheet, whose coordinates are already the plane's own.
  ///
  /// The projections (`position`, `line`, `circle`) are in the sheet's
  /// own coordinates, the world's on the base plane: a kind adds the
  /// origin back through [worldPoint], [worldLine] and [worldCircle].
  KernelOrigin get kernelOrigin =>
      sheet.isBase ? baseOrigin : KernelOrigin.zero;

  /// The projection of this object's kernel point [p] to its sheet.
  Vec2? worldPoint(ProjPoint? p) => p?.toVec2(projectiveEpsilon, kernelOrigin);

  /// The projection of this object's kernel line [l] to its sheet, with
  /// the orientation its representative carries.
  LineEq? worldLine(ProjLine? l) =>
      l?.toOrientedLineEq(projectiveEpsilon, kernelOrigin);

  /// An angle measured in the kernel's coordinates, in the sheet's: only
  /// its vertex is a position.
  AngleGeometry? worldAngle(AngleGeometry? relative) =>
      relative == null || kernelOrigin.isZero
      ? relative
      : AngleGeometry(
          kernelOrigin.toWorld(relative.vertex),
          relative.startDirection,
          relative.sweep,
        );

  /// The projection of this object's kernel conic [k] to its sheet, when
  /// it is a circle.
  CircleEq? worldCircle(ConicMatrix? k) =>
      k?.toCircleEq(projectiveEpsilon, kernelOrigin);

  /// Whether this object is scaffolding rather than part of the figure:
  /// in the graph so that undo, deletion and saving treat it like any
  /// object, and never drawn, picked, named or listed. The adapters that
  /// carry an object into another plane's coordinates are the only ones.
  bool get isInternal => false;

  /// Recomputes this object's geometry from its parents' current state,
  /// in the geometry [absolute] names.
  ///
  /// Must be cheap, must not throw on degenerate input — degeneracy makes
  /// the object undefined instead.
  ///
  /// **Why the absolute is a parameter** (DECISIONS §"The threading decision").
  /// 38 of the 50 kinds depend on it — incidence does not, but every
  /// metric and affine construction and every measurement does — and a
  /// near-universal dependency belongs in the signature rather than in a
  /// back-reference or an ambient value. It keeps a kind a pure function
  /// of (parents, params, ambient), which is what lets a test ask one kind
  /// the same question under two geometries with no global to set and
  /// unset.
  ///
  /// **The default is migration scaffolding, and is scheduled for
  /// removal** at the end of Phase 125, when every kind that needs the
  /// absolute takes it. It exists so the ~140 test call sites that mean
  /// "Euclidean" keep saying so without being rewritten mid-migration —
  /// the same trade Phases 106–121 made with the lift-from-affine
  /// defaults on the projective accessors, and it inverts the same way
  /// once the migration is over: after it, a metric kind that forgot to
  /// read the absolute would silently compute Euclidean instead of
  /// failing to compile. [Construction] passes `kernel.absolute` at every
  /// call site from the start, so the default is never a live fallback in
  /// shipped code — only a convenience at the declarations.
  void recompute([Absolute absolute = Absolute.euclidean]);
}

/// A point-valued object. [position] is null while undefined, which
/// means "not real and finite": the projective value exists, but
/// projects outside the affine chart (see [projPoint]).
abstract class GeoPoint extends GeoObject {
  GeoPoint({required super.id, super.attributes});

  Vec2? get position;

  /// The point in homogeneous coordinates — the canonical V2 view (DECISIONS
  /// §Architecture). New domain code reads this, never [position].
  ///
  /// Abstract since Phase 121. Through the migration this carried a
  /// default that lifted [position] to `[x, y, 1]`, which was right for a
  /// kind whose affine kernel could only produce real finite values —
  /// and is now a trap: every kind stores homogeneous state, so a new
  /// one that forgot to would silently inherit a fallback instead of
  /// failing to compile. A kind implements this and reimplements
  /// [position] as its projection ([ProjPoint.toVec2]), which is what
  /// makes [isDefined] the rendering question "real and finite?".
  ProjPoint? get projPoint;

  /// The point as a point of space: the sheet's lift of [projPoint].
  /// Null when that is null or not real — space is real, so a complex
  /// planar value has no image in it — and when there is no sheet.
  ///
  /// The few kinds whose value needs no plane (a lifted free point, the
  /// midpoint of two points of space) override this and
  /// [spacePosition], and answer where [projPoint] cannot.
  Point3? get spacePoint {
    final p = projPoint;
    // The sheet's frame lifts its own coordinates, so the origin goes back
    // on first.
    return p == null
        ? null
        : sheetFrame?.liftPoint(kernelOrigin.projPointToWorld(p));
  }

  /// The real finite position in space, or null: the projection of
  /// [spacePoint], as [position] is of [projPoint].
  Vec3? get spacePosition {
    final p = position;
    return p == null ? null : sheetFrame?.lift(p);
  }

  /// Defined when the point has a real finite position, in its sheet or
  /// in space. The first arm is the planar question and short-circuits.
  @override
  bool get isDefined => position != null || spacePosition != null;
}

/// A line-valued object (infinite lines, rays, segments share the carrier
/// [line] for intersection math). [line] is null while undefined, which
/// means "not real, or the line at infinity": the projective carrier
/// exists but has no affine implicit form (see [projLine]).
abstract class GeoLine extends GeoObject {
  GeoLine({required super.id, super.attributes});

  LineEq? get line;

  /// The carrier in homogeneous coefficients — the canonical V2 view
  /// (DECISIONS §Architecture). New domain code reads this, never [line].
  ///
  /// Abstract since Phase 121 — see [GeoPoint.projPoint] for why the
  /// lift-from-affine default went. A kind stores homogeneous state,
  /// implements this, and reimplements [line] as its projection
  /// ([ProjLine.toLineEq]); real-extent metadata ([parameterExtent])
  /// stays affine either way.
  ProjLine? get projLine;

  /// The carrier as a line of space: the sheet's lift of [projLine],
  /// null when that is null or not real. Kinds whose carrier needs no
  /// plane (the line through two points of space) override this.
  Line3? get spaceLine {
    final l = projLine;
    return l == null
        ? null
        : sheetFrame?.liftLine(kernelOrigin.projLineToWorld(l));
  }

  /// Whether the line has something to draw in space while it has no
  /// [line] in its sheet. False for every plane-bound kind; the kinds
  /// that override [spaceLine] answer it.
  bool get hasSpaceExtent => false;

  /// Where a glued point's parameter is measured from **in space**, and
  /// along which unit direction: the space sibling of
  /// `LineEq.pointOnLine` and `LineEq.direction` (intent 004, milestone
  /// 3). Null when the line has no finite space carrier.
  ///
  /// While the line has a value in its sheet this is that value's own
  /// parameterization, lifted, so the parameter of a point of space is
  /// the number `LineEq.parameterAt` answers for it. When it has none —
  /// an end was lifted off the sheet — the origin is the foot of the
  /// sheet's origin on the space carrier and the direction the carrier's
  /// own, which is what the planar pair tends to as the lifted end comes
  /// back: a glued point does not jump when its host leaves the plane by
  /// a hair. A line with no sheet measures from the foot of the world
  /// origin unless its kind says otherwise.
  ({Vec3 origin, Vec3 direction})? get spaceParameterFrame {
    final frame = sheetFrame;
    final planar = line;
    if (planar != null && frame != null) {
      final origin = frame.lift(planar.pointOnLine);
      return (
        origin: origin,
        direction: frame.lift(planar.pointOnLine + planar.direction) - origin,
      );
    }
    final carrier = spaceLine;
    final on = carrier?.anchor;
    final direction = carrier?.direction.normalizedOrNull;
    if (on == null || direction == null) {
      return null;
    }
    final from = frame?.origin ?? Vec3.zero;
    return (
      origin: on + direction * (from - on).dot(direction),
      direction: direction,
    );
  }

  /// The parameter, in [spaceParameterFrame], of the point of the
  /// carrier nearest [p]; null when there is no such frame.
  double? spaceParameterOf(Vec3 p) {
    final frame = spaceParameterFrame;
    return frame == null ? null : (p - frame.origin).dot(frame.direction);
  }

  /// The span of the carrier this object occupies in
  /// [spaceParameterFrame], as [parameterExtent] is in the sheet: a
  /// segment's two ends, a ray's origin. Null for the whole carrier.
  (double?, double?)? get spaceParameterExtent => null;

  /// Clamps a space parameter into [spaceParameterExtent].
  double clampSpaceParameter(double t) {
    final extent = spaceParameterExtent;
    if (extent == null) {
      return t;
    }
    final (min, max) = extent;
    if (min != null && t < min) {
      return min;
    }
    if (max != null && t > max) {
      return max;
    }
    return t;
  }

  /// The parameter span of the carrier this object actually occupies, in
  /// the carrier's arc-length parameterization (`LineEq.parameterAt`), as
  /// `(min, max)` — a null bound is unbounded on that side. Null when the
  /// whole carrier is available: infinite lines always, `Segment` and
  /// `Ray` only while undefined. The line sibling of
  /// [GeoCircle.angularExtent], so constrained points and locus sweeps
  /// stay on the drawn extent instead of the infinite carrier.
  (double?, double?)? get parameterExtent => null;

  /// Clamps a carrier parameter into [parameterExtent]: [t] itself when
  /// the whole carrier is available or the extent already contains it,
  /// otherwise the nearer extent bound.
  double clampParameter(double t) {
    final extent = parameterExtent;
    if (extent == null) {
      return t;
    }
    final (min, max) = extent;
    if (min != null && t < min) {
      return min;
    }
    if (max != null && t > max) {
      return max;
    }
    return t;
  }

  @override
  bool get isDefined => line != null || hasSpaceExtent;
}

/// A circle-valued object. [circle] is null while undefined, which means
/// "not a real circle": the conic exists but does not project to a
/// center-and-radius form (see [conic]).
abstract class GeoCircle extends GeoObject {
  GeoCircle({required super.id, super.attributes});

  CircleEq? get circle;

  /// The carrier as a projective conic — the canonical V2 view (DECISIONS
  /// §Architecture). New domain code reads this, never [circle].
  ///
  /// Abstract since Phase 121 — see [GeoPoint.projPoint] for why the
  /// lift-from-affine default went. A kind stores a [ConicMatrix],
  /// implements this, and reimplements [circle] as its projection
  /// ([ConicMatrix.toCircleEq]); angular-extent metadata
  /// ([angularExtent]) stays affine either way.
  ConicMatrix? get conic;

  /// [conic] in the sheet's own coordinates, the world's on the base
  /// plane (intent 025).
  ///
  /// **A `ConicShape` is always built from this, never from [conic].** Its
  /// pencil angle is the parameter a point glued to a general conic
  /// stores, and it is read off the coordinate lines of whatever frame
  /// the matrix is written in: the same curve written beside another
  /// origin gives the same angle to another point. Files hold angles of
  /// the world's frame, so that is the frame they are always read in.
  ConicMatrix? get worldConic => switch (conic) {
    null => null,
    final k => kernelOrigin.conicToWorld(k),
  };

  /// The angular span of the carrier this object actually occupies, as
  /// `(start, sweep)` with a counter-clockwise sweep in [0, 2π) — or null
  /// when the whole turn is available. Full circles are always null;
  /// `Arc` and `Sector` override with their drawn extent (null while
  /// undefined), so constrained points and locus sweeps stay on the
  /// visible branch instead of roaming the full carrier.
  (double, double)? get angularExtent => null;

  /// The parameter a kind brings of its own, or null for every kind whose
  /// points are named by the polar angle of [circle] or the pencil angle
  /// of [conic] (intent 015). A kind that has one always answers it,
  /// empty while there is no curve, and it is asked before the other
  /// two: its [conic] is more than what is drawn.
  CurveParameter? get ownParameter => null;

  /// Whether the drawn curve comes back to where it began.
  bool get isClosedCurve => angularExtent == null;

  /// Clamps a carrier angle into [angularExtent]: [angle] itself when the
  /// extent is the whole turn or already contains it, otherwise the
  /// angularly nearer extent endpoint.
  double clampAngle(double angle) {
    final extent = angularExtent;
    if (extent == null) {
      return angle;
    }
    final (start, sweep) = extent;
    if (ccwSweep(start, angle) <= sweep) {
      return angle;
    }
    final end = start + sweep;
    return angularDistance(angle, start) <= angularDistance(angle, end)
        ? start
        : end;
  }

  /// A circle kind is defined when it has real ink to draw.
  ///
  /// `circle != null` answers that under the **Euclidean** absolute and
  /// only there, because only there is a circle a circle. Under a proper
  /// absolute a Cayley–Klein circle is a conic *bitangent to the
  /// absolute* (DECISIONS §"A circle follows its distance measure") — a
  /// genuine ellipse or hyperbola in the chart — so `toCircleEq` answers
  /// null and every compass circle, three-point circle and triangle
  /// circle in a hyperbolic document reported itself undefined and was
  /// skipped by the painter and the hit tester. Invisible, not wrong: the
  /// conic was right the whole time (Phase 126).
  ///
  /// The second arm asks the conic's own question instead, and asks it
  /// narrowly: [ConicShape.isParameterized] is a *curve* — ellipse,
  /// parabola or hyperbola — where [ConicShape.isDrawable] would also
  /// admit line pairs. That narrowness is deliberate and is what keeps
  /// Euclidean behaviour bit-identical: a degenerate Euclidean circle
  /// (coincident defining points) carries the isotropic line pair through
  /// its centre, which is a `linePair` and stays undefined exactly as it
  /// was. The first arm short-circuits, so no Euclidean document pays for
  /// the classification either.
  ///
  /// The three genuine conic kinds still override with `isDrawable`:
  /// a `FivePointConic` through collinear points is a real line pair and
  /// is meant to draw.
  @override
  bool get isDefined {
    if (circle != null) {
      return true;
    }
    final matrix = conic;
    return matrix != null && ConicShape.of(matrix).isParameterized;
  }
}

/// An arc of a circle: a [GeoCircle] whose drawn extent is its carrier
/// from [startAngle] through the signed [sweep] (intent 031). What draws,
/// picks, labels and measures an arc reads this, whatever fixed the
/// extent: three points of a plane (`Arc`), or two points of a sphere
/// (`GreatCircleArc`).
///
/// All four values are null while there is no arc to draw. Painter and
/// hit tester must use them: the carrier alone is the full circle.
abstract class GeoArc extends GeoCircle {
  GeoArc({required super.id, super.attributes});

  /// Carrier angle of the arc's first end; null while undefined.
  double? get startAngle;

  /// Signed sweep from [startAngle] to the other end's carrier angle,
  /// positive counter-clockwise. Null while undefined.
  double? get sweep;

  /// The arc's ends in its sheet; null while undefined.
  Vec2? get startPosition;
  Vec2? get endPosition;

  /// The drawn branch as a counter-clockwise span: a negative [sweep]
  /// walks back from [startAngle], so the span starts at the far endpoint.
  @override
  (double, double)? get angularExtent {
    final startAngle = this.startAngle;
    final sweep = this.sweep;
    if (startAngle == null || sweep == null) {
      return null;
    }
    return sweep >= 0 ? (startAngle, sweep) : (startAngle + sweep, -sweep);
  }

  /// Whether the carrier point at [angle] lies on the arc (endpoints
  /// included). False while undefined.
  bool containsAngle(double angle) {
    final startAngle = this.startAngle;
    final sweep = this.sweep;
    if (startAngle == null || sweep == null) {
      return false;
    }
    return sweep >= 0
        ? ccwSweep(startAngle, angle) <= sweep
        : ccwSweep(angle, startAngle) <= -sweep;
  }
}

/// An angle-valued object: a marker at a vertex plus a readable measure
/// ([AngleGeometry.measure]). Angles take part in no intersection math —
/// they are decorations over existing geometry. [angle] is null while
/// undefined.
abstract class GeoAngle extends GeoObject {
  GeoAngle({required super.id, super.attributes});

  /// The angle as *drawable* geometry — vertex, start arm, sweep.
  ///
  /// Chart data, permanently: it is where the marker arc is painted, the
  /// same way a `GeoMeasurement`'s anchor is where a label is placed.
  AngleGeometry? get angle;

  /// The angle's *measure* in radians — what a label prints and an
  /// expression reads.
  ///
  /// Separate from [angle] because the two part company under a
  /// non-Euclidean absolute (Phase 124): the marker is still drawn
  /// between the two chords on screen, while the measure is the
  /// Cayley–Klein angle, which is a different number. Under the Euclidean
  /// absolute they coincide exactly and this default is the whole story.
  double? get measure => angle?.measure ?? spaceAngle?.measure;

  /// The angle as drawable geometry **of space**: a vertex and two arms
  /// (intent 004, milestone 4). What an angle with no value in a sheet
  /// is drawn and read from: a vertex angle whose points left their
  /// plane, and the angles of space proper — between skew lines, a line
  /// and a plane, two planes. Null for an angle that has [angle], which
  /// is every angle of a planar document.
  SpaceAngleGeometry? get spaceAngle => null;

  /// Defined when there is a marker to draw, in the sheet or in space.
  /// The first arm is the planar question and short-circuits.
  @override
  bool get isDefined => angle != null || spaceAngle != null;
}

/// A polygon-valued object: a filled region bounded by the closed loop
/// of [polygonVertices]. Polygons take part in no intersection math —
/// like angles they decorate existing geometry rather than carrying any.
/// A collinear or self-intersecting loop is still *defined* (it is a
/// drawable outline); [polygonVertices] is null only while a vertex is
/// undefined.
abstract class GeoPolygon extends GeoObject {
  GeoPolygon({required super.id, super.attributes});

  List<Vec2>? get polygonVertices;

  /// Every loop of the region in its sheet (intent 020): the one loop of
  /// [polygonVertices], or none. A section of a solid that is not convex
  /// can be in several pieces and answers with each; its
  /// [polygonVertices] is then null, so a reader that knows one loop
  /// only sees no polygon, and never one piece of several. What draws,
  /// picks and measures a polygon in its sheet reads this.
  List<List<Vec2>> get polygonLoops {
    final vertices = polygonVertices;
    return vertices == null ? const [] : [vertices];
  }

  /// The loop in space: the sheet's lift of [polygonVertices]. The kinds
  /// whose loop needs no plane (a polygon over points of space) override
  /// this and answer where [polygonVertices] cannot (intent 004,
  /// milestone 3). Nothing here claims the loop is planar: three points
  /// always are, and a skew loop is still a drawable outline.
  List<Vec3>? get spaceVertices {
    final vertices = polygonVertices;
    final frame = sheetFrame;
    if (vertices == null || frame == null) {
      return null;
    }
    return [for (final vertex in vertices) frame.lift(vertex)];
  }

  /// Defined when the loop has real finite vertices, in its sheet or in
  /// space. The first arm is the planar question and short-circuits.
  @override
  bool get isDefined => polygonVertices != null || spaceVertices != null;
}

/// A measurement: a live number ([value]) displayed as canvas text at
/// [anchor]. Measurements carry no drawable geometry and take part in no
/// intersection math — the text rides the label machinery, so dragging,
/// font-size presets and color styling come free. Both payloads are null
/// while undefined.
abstract class GeoMeasurement extends GeoObject {
  GeoMeasurement({required super.id, super.attributes});

  double? get value;

  /// World position the measurement's text hangs from.
  Vec2? get anchor;

  /// Where the text hangs **in space**, for a measurement with no sheet
  /// to hang it in (intent 004, milestone 4): a distance between points
  /// that left their plane, and the measurements of space proper. Null
  /// for a measurement that has [anchor], which is every measurement of
  /// a planar document.
  Vec3? get spaceAnchor => null;

  /// The segment of space this is the length of, when nothing drawn
  /// is: from a point to its foot on a plane, between the feet of two
  /// lines' common perpendicular. The painter draws it thin, so a
  /// distance through the air shows what it measures. It is chrome, not
  /// an object: nothing can be glued to it or built on it. Null for
  /// every measurement along something that is drawn.
  (Vec3, Vec3)? get witness => null;

  /// The same for a measurement that has [anchor]: the segment it is
  /// the length of, in its sheet's coordinates, when nothing drawn is
  /// (intent 017): from a point to its foot on a line of its plane.
  /// Drawn thin by the planar painter. Null for every measurement there
  /// was before that intent, so none of them paints differently.
  (Vec2, Vec2)? get sheetWitness => null;

  /// Defined when there is a value and a place to print it, in the
  /// sheet or in space. The first arm is the planar question.
  @override
  bool get isDefined =>
      value != null && (anchor != null || spaceAnchor != null);
}

/// A text: user content displayed as canvas text at a fixed world
/// [anchor] (the placing tap), with any `{…}` expression slots evaluated
/// live against the referenced parents ([renderedText] carries the
/// substituted result). Texts carry no drawable geometry and take part in
/// no intersection math — like measurements, the text rides the label
/// machinery. A text whose references go degenerate stays *defined*
/// (undefined slots render as `?`): user-authored content must not vanish
/// mid-drag.
abstract class GeoText extends GeoObject {
  GeoText({required super.id, super.attributes});

  String? get renderedText;

  /// World position the text hangs from. Set at creation; moved only by
  /// `MoveTextAnchorCommand` (body-dragging a text repositions the text
  /// itself — never the geometry its expressions reference).
  Vec2 get anchor;

  @override
  bool get isDefined => renderedText != null;
}

/// A locus: the sampled trace of a point as a driver sweeps its host
/// curve, drawn as a polyline. Loci take part in no intersection math —
/// like polygons they are derived pictures over existing geometry.
/// Null entries in [samples] mark gaps where the traced point was
/// undefined at that sample; [samples] itself is null only while the
/// locus is undefined (the driver's host has no geometry to sweep).
abstract class GeoLocus extends GeoObject {
  GeoLocus({required super.id, super.attributes});

  List<Vec2?>? get samples;

  /// Bounded positions for viewport fitting and label anchoring: a line
  /// host sweeps its whole carrier (Phase 39f), so [samples] can reach
  /// astronomically far out along diverging arms — fitting or anchoring
  /// on those would throw the viewport or label past any useful zoom.
  /// Concrete loci override this with the defined positions traced from
  /// the sweep's focus window; the default is every defined sample.
  /// Null exactly while [samples] is.
  List<Vec2>? get coreSamples => switch (samples) {
    null => null,
    final s => [for (final p in s) ?p],
  };

  @override
  bool get isDefined => samples != null;
}

/// A plane of space (intent 004, milestone 2): the ninth kind, and the
/// first with no planar value at all.
///
/// [spacePlane] is the projective value, total like every other: null
/// only when a parent's value is null or the join is the zero quadruple
/// (three collinear points, a point on its own line). [frame] is its
/// projection — coordinates on the plane, which exist only for a finite
/// plane through real finite defining points — and is what the painter
/// draws a patch in and what a sheet's planar kernel computes in.
///
/// A plane lies in no sheet: its [sheetFrame] is null.
abstract class GeoPlane extends GeoObject {
  GeoPlane({required super.id, super.attributes});

  Plane3? get spacePlane;

  /// Coordinates on the plane, or null while it is undefined. The choice
  /// of origin and axes belongs to each kind and is part of what it is:
  /// a free point placed in the plane is stored in them.
  PlaneFrame? get frame;

  /// Where the plane hangs its label: the frame's origin unless a kind
  /// knows a better place.
  Vec3? get labelAnchor => frame?.origin;

  @override
  Sheet get sheet => Sheet.none;

  @override
  bool get isDefined => frame != null;
}

/// A solid: a closed surface in space that holds a volume (intent 004,
/// milestones 3 and 5). The tenth kind.
///
/// A solid is translucent, tappable, what hides ink behind it and what a
/// plane cuts. What every solid has is here: a [volume], a centre to hang
/// text from, and its flat faces as planes to work in ([faceCount],
/// [faceFrame], [faceAnchor]). What it is made of belongs to the two
/// families under it: a [GeoPolyhedron] is flat faces over points, a
/// [GeoRoundSolid] a sphere, a cone or a cylinder.
///
/// A solid lies in no sheet.
abstract class GeoSolid extends GeoObject {
  GeoSolid({required super.id, super.attributes});

  /// The volume the solid encloses, or null while it is undefined
  /// (intent 004, milestone 4). Each kind knows its own in closed form,
  /// which is why no face needs an outward side to be summed over: a
  /// pyramid is a third of its base times its height, a prism its base
  /// times its height, whichever way the base was drawn and whether or
  /// not the solid is right or its base convex.
  double? get volume;

  /// The area of the whole surface, or null while the solid is
  /// undefined (intent 017): every face of a polyhedron; a sphere's
  /// `4πr²`; the side of a cone or a cylinder with its base or its two
  /// ends. A flat solid has the area of what it has collapsed onto,
  /// counted as often as it is covered.
  double? get surfaceArea;

  /// [surfaceArea] without the base, or for a prism and a cylinder
  /// without both ends: the lateral area. A sphere has no base, and its
  /// lateral area is its surface.
  double? get lateralArea;

  /// Where text about the whole solid hangs — its name, its volume; null
  /// while undefined.
  Vec3? get spaceCentre;

  /// How many flat faces the solid has: what a tap can make the active
  /// plane. Fixed for the object's lifetime.
  int get faceCount;

  /// Coordinates on flat face [index], or null while the solid is
  /// undefined or the face is exactly degenerate. Part of what the kind
  /// is: a point placed in a face is stored in them.
  PlaneFrame? faceFrame(int index);

  /// The middle of flat face [index]: where a measurement standing on
  /// the face's plane looks for it. Null while undefined.
  Vec3? faceAnchor(int index);

  /// The sheet flat face [index] already lies in, when the solid stands
  /// on something drawn in one: a cone's base is the sheet its circle
  /// is on (intent 004, milestone 5). Null for a face that is no sheet
  /// until a `FacePlane` makes it one, which is every face of a
  /// polyhedron. A tap on such a face makes that sheet the place to
  /// work, and puts no second plane beside it.
  Sheet? faceSheet(int index) => null;

  @override
  Sheet get sheet => Sheet.none;
}

/// A solid of flat faces over points of space (intent 004, milestone 3).
///
/// It is its [faces] over [spaceVertices]. For a prism and a pyramid
/// the edges and corners are ordinary segments and points beside it in
/// the construction, so they take glued points, labels and styles like
/// any other, and the solid strokes nothing of its own. This is the
/// split the shape macros and `Polygon` already make.
///
/// **Loops and faces** (intent 021). [faces] is the surface as loops.
/// A prism and a pyramid have one loop to a face, fixed for the
/// object's lifetime, and for them a loop's index is its face's. A part
/// of a solid cut by a plane has loops that come and go with the plane,
/// and a face of it can be in several: there [faceOfLoop] says which
/// face a loop belongs to, [faceCount] stays fixed, and [vertexName]
/// gives each vertex a number that does not move when the list does.
/// A reader that draws or cuts wants loops; one that names a place to
/// work, or measures a face, wants faces.
///
/// The combinatorics say nothing about which way a face looks: no
/// reader asks for an outward side, and a rule for one has no answer
/// for a solid squashed flat.
///
/// Defined when it has real finite vertices and its kind's own
/// conditions hold.
abstract class GeoPolyhedron extends GeoSolid {
  GeoPolyhedron({required super.id, super.attributes});

  /// The vertices in space; null while undefined.
  List<Vec3>? get spaceVertices;

  /// The surface: each loop as indices into [spaceVertices].
  List<List<int>> get faces;

  /// Each edge once, as a pair of indices into [spaceVertices].
  List<(int, int)> get edges;

  /// The faces a lateral area leaves out, as face numbers: a pyramid's
  /// base, a prism's two ends. Fixed for the object's lifetime.
  List<int> get endFaces;

  /// The face loop [loop] of [faces] belongs to: itself, but for a part
  /// of a solid.
  int faceOfLoop(int loop) => loop;

  /// A number for vertex [index] that is the same at every recompute:
  /// the index itself, but for a part of a solid, whose vertices come
  /// and go.
  int vertexName(int index) => index;

  /// How many vertices the solid this one is cut from has: above every
  /// [vertexName] of a vertex that no plane made. Fixed for the
  /// object's lifetime.
  int get rootVertexCount;

  /// Whether the solid strokes its edges itself, having no segments
  /// beside it to do so: a part of a solid, whose edges come and go.
  bool get strokesOwnEdges => false;

  /// The loops of face [face] in space: one for a prism and a pyramid;
  /// none while undefined, or for a face a plane has cut away.
  List<List<Vec3>> faceLoops(int face) {
    final vertices = spaceVertices;
    if (vertices == null) {
      return const [];
    }
    return [
      for (var loop = 0; loop < faces.length; loop++)
        if (faceOfLoop(loop) == face)
          [for (final i in faces[loop]) vertices[i]],
    ];
  }

  /// Every loop's area, summed. A loop is flat by construction, so the
  /// magnitude of its vector area is its area.
  @override
  double? get surfaceArea => _areaOf((face) => true);

  @override
  double? get lateralArea => _areaOf((face) => !endFaces.contains(face));

  double? _areaOf(bool Function(int face) counts) {
    final vertices = spaceVertices;
    if (vertices == null) {
      return null;
    }
    var sum = 0.0;
    for (var loop = 0; loop < faces.length; loop++) {
      if (counts(faceOfLoop(loop))) {
        sum += vectorArea([for (final i in faces[loop]) vertices[i]]).norm;
      }
    }
    return sum;
  }

  /// The corners of loop [index] of [faces] in space, in order; null
  /// while undefined. For a prism and a pyramid that is the face.
  List<Vec3>? faceVertices(int index) {
    final vertices = spaceVertices;
    if (vertices == null) {
      return null;
    }
    return [for (final i in faces[index]) vertices[i]];
  }

  @override
  int get faceCount => faces.length;

  /// From the face's first corner along its first edge, with the normal
  /// along the first two edges' cross product: the face's own loop, in
  /// the solid's own order.
  @override
  PlaneFrame? faceFrame(int index) {
    final corners = faceVertices(index);
    if (corners == null) {
      return null;
    }
    return PlaneFrame.throughPoints(corners[0], corners[1], corners[2]);
  }

  @override
  Vec3? faceAnchor(int index) {
    final corners = faceVertices(index);
    if (corners == null) {
      return null;
    }
    return corners.reduce((sum, corner) => sum + corner) /
        corners.length.toDouble();
  }

  @override
  Vec3? get spaceCentre {
    final vertices = spaceVertices;
    if (vertices == null) {
      return null;
    }
    return vertices.reduce((sum, vertex) => sum + vertex) /
        vertices.length.toDouble();
  }

  @override
  bool get isDefined => spaceVertices != null;
}

/// A solid with a curved side (intent 004, milestone 5): a sphere, a
/// cone, a cylinder.
///
/// [shape] is its projection — what it is in space, as a view struct —
/// and what the painter, the hit test and the hidden-ink pass read; it
/// is null while the solid is undefined. A round solid has no vertices
/// and no edges. What it has in place of edges is an outline, which
/// belongs to the view and not to the figure, and is drawn, not built
/// on.
abstract class GeoRoundSolid extends GeoSolid {
  GeoRoundSolid({required super.id, super.attributes});

  RoundShape? get shape;

  @override
  bool get isDefined => shape != null;
}

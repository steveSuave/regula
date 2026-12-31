// Intent 019, stage C: the sphere around a solid and the one inside it, as
// the tool makes them, as drags leave them, and as transforms carry them.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circumscribed_sphere.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/inscribed_sphere.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/solid_sphere_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_images.dart';

import '../../kitchen_sink.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  setUp(() {
    ids = 0;
    c = Construction();
  });

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  ToolInput tap(List<GeoObject> hits) => ToolInput(
    Vec2.zero,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    snapThreshold: 1,
  );

  SolidSphereTool tool(SolidSphereKind kind) =>
      SolidSphereTool(newId: newId, kind: kind);

  /// Applies a committed result, undoes it, applies it again, and returns
  /// the one object it added.
  GeoSphere made(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    final before = c.objects.toSet();
    final command = (result as ToolCommitted).command..apply(c);
    command.undo(c);
    expect(c.objects.toSet(), before);
    command.apply(c);
    return c.objects.where((o) => !before.contains(o)).single as GeoSphere;
  }

  Matcher ignoredFor(ScopeRefusal? why) =>
      isA<ToolIgnored>().having((r) => r.why, 'why', why);
  Matcher refusedFor(ScopeRefusal reason) =>
      isA<ToolRefused>().having((r) => r.reason, 'reason', reason);

  /// A right box on free points, its top a raised point whose height is a
  /// number.
  Prism box(double a, double b, double h) {
    final base = [
      point('p0', 0, 0),
      point('p1', a, 0),
      point('p2', a, b),
      point('p3', 0, b),
    ];
    final top = added(RaisedPoint(id: 'top', foot: base.first, height: h));
    return added(Prism(id: 'box', base: base, top: top));
  }

  test('one tap makes each; a second says it is there; the solid is found '
      'under its own outer sphere', () {
    final solid = box(40, 40, 40);
    final around = made(tool(SolidSphereKind.around).onInput(tap([solid])));
    expect(around, isA<CircumscribedSphere>());
    expect(around.sphere3!.radius, closeTo(20 * math.sqrt(3), 1e-12));
    final inside = made(
      tool(SolidSphereKind.inside).onInput(tap([around, solid])),
    );
    expect(inside, isA<InscribedSphere>());
    expect(inside.sphere3!.radius, closeTo(20, 1e-12));
    for (final kind in SolidSphereKind.values) {
      expect(
        tool(kind).onInput(tap([around, inside, solid])),
        ignoredFor(ScopeRefusal.alreadyThere),
      );
    }
  });

  test('a solid with no such sphere is refused with the reason, and nothing '
      'is made', () {
    final solid = box(40, 40, 50);
    expect(
      tool(SolidSphereKind.inside).onInput(tap([solid])),
      refusedFor(ScopeRefusal.noSphereInside),
    );
    final skew = added(
      Prism(id: 'skew', base: solid.base, top: point('t', 7, 3, 40)),
    );
    expect(
      tool(SolidSphereKind.around).onInput(tap([skew])),
      refusedFor(ScopeRefusal.noSphereAround),
    );
    expect(ids, lessThan(3));
  });

  test('a tap on something that is no solid of flat faces says what is '
      'wanted, and one on nothing says nothing', () {
    final centre = point('o', 0, 0);
    final ring = added(
      CircleCenterPoint(id: 'ring', center: centre, onCircle: point('r', 9, 0)),
    );
    final cone = added(Cone(id: 'k', base: ring, apex: point('x', 0, 0, 12)));
    final ball = added(FixedRadiusSphere(id: 's', centre: centre, radius: 5));
    for (final kind in SolidSphereKind.values) {
      for (final hits in [
        <GeoObject>[cone],
        [ball],
        [centre, ring],
      ]) {
        expect(
          tool(kind).onInput(tap(hits)),
          ignoredFor(ScopeRefusal.wantsFlatSolid),
        );
      }
      expect(tool(kind).onInput(tap(const [])), ignoredFor(null));
    }
  });

  test('a box pulled to a cube and past it gains and loses the inner '
      'sphere, and keeps the outer', () {
    final solid = box(40, 40, 40);
    final around = made(tool(SolidSphereKind.around).onInput(tap([solid])));
    final inside = made(tool(SolidSphereKind.inside).onInput(tap([solid])));
    for (final (height, there) in const [
      (50.0, false),
      (40.0, true),
      (30.0, false),
      (-40.0, true),
      (0.0, false),
      (40.0, true),
    ]) {
      c.setPointHeight('top', height);
      expect(inside.isDefined, there, reason: '$height');
      expect(around.isDefined, height != 0, reason: '$height');
    }
    expect(inside.sphere3!.radius, closeTo(20, 1e-12));
    // A corner out of its right angle takes both.
    c.moveFreePoint('p2', const Vec2(41, 40));
    expect(inside.isDefined, isFalse);
    expect(around.isDefined, isFalse);
    c.moveFreePoint('p2', const Vec2(40, 40));
    expect(inside.isDefined, isTrue);
    expect(around.isDefined, isTrue);
  });

  test('a part of a solid: the corner cut off a cube is a tetrahedron with '
      'both, the rest has the cube\'s outer sphere and no inner', () {
    c = buildCubeCornerCut();
    final corner = c.byId('corner')! as PolyhedronPart;
    final rest = c.byId('rest')! as PolyhedronPart;
    final cube = made(
      tool(SolidSphereKind.around).onInput(tap([corner.solid])),
    );
    final around = made(tool(SolidSphereKind.around).onInput(tap([corner])));
    final ofRest = made(tool(SolidSphereKind.around).onInput(tap([rest])));
    for (final sphere in [around, ofRest]) {
      expect(
        sphere.spaceCentre!.distanceTo(cube.spaceCentre!),
        lessThan(1e-10),
      );
      expect(sphere.sphere3!.radius, closeTo(60 * math.sqrt(3), 1e-10));
    }
    // r = 3 V ⁄ S.
    final inside = made(tool(SolidSphereKind.inside).onInput(tap([corner])));
    expect(
      inside.sphere3!.radius,
      closeTo(3 * corner.volume! / corner.surfaceArea!, 1e-10),
    );
    expect(
      tool(SolidSphereKind.inside).onInput(tap([rest])),
      refusedFor(ScopeRefusal.noSphereInside),
    );
  });

  test('a corner of the solid is on its outer sphere by construction, and '
      'on no other; a part promises none', () {
    final solid = box(40, 40, 40);
    final around = made(tool(SolidSphereKind.around).onInput(tap([solid])));
    final inside = made(tool(SolidSphereKind.inside).onInput(tap([solid])));
    for (final corner in [...solid.base, solid.top]) {
      expect(onSphere(corner, around), isTrue, reason: corner.id);
      expect(onSphere(corner, inside), isFalse, reason: corner.id);
    }
    // At a corner's place, and not the corner.
    expect(onSphere(point('q', 0, 0), around), isFalse);

    c = buildCubeCornerCut();
    final rest = c.byId('rest')! as PolyhedronPart;
    final cube = rest.solid as Prism;
    final ofRest = made(tool(SolidSphereKind.around).onInput(tap([rest])));
    expect(onSphere(cube.base[0], ofRest), isFalse);
  });

  group('images', () {
    TransformImages under(ObjectTransform transform, List<GeoPoint> params) =>
        TransformImages(
          transform: transform,
          newId: newId,
          objects: c.objects,
          params: params,
          ratio: transform == ObjectTransform.dilate ? 2 : null,
        );

    for (final (transform, scale) in const [
      (ObjectTransform.translate, 1.0),
      (ObjectTransform.reflectAboutPoint, 1.0),
      (ObjectTransform.dilate, 2.0),
    ]) {
      test('${transform.name}: a cube\'s spheres bring the cube\'s image, '
          'once, and stay with it', () {
        final solid = box(40, 40, 40);
        final around = made(tool(SolidSphereKind.around).onInput(tap([solid])));
        final inside = made(tool(SolidSphereKind.inside).onInput(tap([solid])));
        final params = [
          point('o', 100, -30, 12),
          if (transform == ObjectTransform.translate) point('v', 140, 10, 55),
        ];
        final result = under(transform, params).build([around, inside]);
        result.added.forEach(c.add);
        final outer = result.images[0] as CircumscribedSphere;
        final inner = result.images[1] as InscribedSphere;
        expect(identical(outer.solid, inner.solid), isTrue);
        expect(result.added.whereType<Prism>().single, outer.solid);
        expect(outer.solid.attributes.visible, isTrue);
        expect(outer.sphere3!.radius, closeTo(around.radius * scale, 1e-10));
        expect(inner.sphere3!.radius, closeTo(inside.radius * scale, 1e-10));
        c.setPointHeight('top', 41);
        expect(outer.isDefined, isTrue);
        expect(inner.isDefined, isFalse);
        c.setPointHeight('top', 40);
        expect(inner.isDefined, isTrue);
        // Asked again, there is nothing to add.
        expect(under(transform, params).build([around, inside]).added, isEmpty);
      });
    }

    test('the image of a hidden solid is hidden, with its edges', () {
      final solid = box(40, 40, 40);
      c.setAttributes('box', solid.attributes.copyWith(visible: false));
      final around = made(tool(SolidSphereKind.around).onInput(tap([solid])));
      final result = under(ObjectTransform.reflectAboutPoint, [
        point('o', 100, -30, 12),
      ]).build([around]);
      final image = result.images.single as CircumscribedSphere;
      expect(image.attributes.visible, isTrue);
      expect(image.solid.attributes.visible, isFalse);
      expect(
        result.added.whereType<Segment>().every((s) => !s.attributes.visible),
        isTrue,
      );
      // A cube about its own centre is itself, and so is its sphere.
      expect(
        image.spaceCentre!.distanceTo(const Vec3(180, -80, 4)),
        lessThan(1e-10),
      );
    });

    test('a map of one plane has none', () {
      final solid = box(40, 40, 40);
      final around = made(tool(SolidSphereKind.around).onInput(tap([solid])));
      expect(
        TransformImages.hasImage(ObjectTransform.reflectAboutLine, around),
        isFalse,
      );
    });
  });
}

extension on GeoSphere {
  double get radius => sphere3!.radius;
}

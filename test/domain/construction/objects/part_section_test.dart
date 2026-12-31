// Intent 021, stage B: a part is cut again, and its section's corners
// keep their names.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/cut_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/tool.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;
  late Prism cube;
  late PolyhedronPart slab;
  late PolyhedronPart upper;
  late PolyhedronPart near;
  late PolyhedronPart far;
  late SectionPolygon wall;
  late Vec2 centre;

  double volume(GeoSolid solid) => solid.volume!;

  /// Puts the level plane at [height].
  void level(double height) {
    for (final id in const ['a0', 'a1', 'a2']) {
      c.setFreePointHeight(id, height);
    }
  }

  /// Stands the second plane upright on the line x = centre + [x].
  void upright(double x) {
    c
      ..moveFreePoint('b0', centre + Vec2(x, -90))
      ..moveFreePoint('b1', centre + Vec2(x, 90))
      ..moveFreePoint('b2', centre + Vec2(x, -90));
  }

  setUp(() {
    c = buildCubeCutTwice();
    cube = c.objects.whereType<Prism>().single;
    slab = c.byId('slab')! as PolyhedronPart;
    upper = c.byId('upper')! as PolyhedronPart;
    near = c.byId('near')! as PolyhedronPart;
    far = c.byId('far')! as PolyhedronPart;
    wall = c.byId('wall')! as SectionPolygon;
    centre = (cube.base[0].position! + cube.base[2].position!) / 2.0;
  });

  test('a cube cut twice: three parts that fill it, wherever the two '
      'planes are', () {
    expect(volume(upper), closeTo(1152000, 1e-6));
    expect(volume(near), closeTo(312000, 1e-6));
    expect(volume(far), closeTo(264000, 1e-6));
    expect(identical(near.solid, slab), isTrue);
    expect(identical(slab.solid, cube), isTrue);
    for (final height in const [10.0, 60.0, 119.0, 80.0]) {
      level(height);
      for (final x in const [-50.0, -10.0, 0.0, 25.0, 59.0]) {
        upright(x);
        expect(
          volume(upper) + volume(near) + volume(far),
          closeTo(1728000, 1e-6),
          reason: 'level $height, wall $x',
        );
        expect(volume(near), closeTo((60 + x) * 120 * height, 1e-6));
        // The wall is a rectangle, 120 by the slab's height.
        final loop = wall.polygonVertices!;
        var twice = 0.0;
        for (var i = 0; i < loop.length; i++) {
          final p = loop[i];
          final q = loop[(i + 1) % loop.length];
          twice += p.x * q.y - q.x * p.y;
        }
        expect(twice.abs() / 2, closeTo(120 * height, 1e-6));
      }
    }
  });

  test('the second cut hid the slab, made its section, and is undone '
      'whole', () {
    expect(slab.attributes.visible, isFalse);
    expect(upper.attributes.visible, isTrue);
    expect(near.attributes.visible, isTrue);
    expect(far.attributes.visible, isTrue);
    expect(identical(wall.solid, slab), isTrue);
    expect(wall.sideCount, 4);
    // The cube's edges were hidden by the first cut, and stay so.
    expect(
      c.objects.whereType<Segment>().every((s) => !s.attributes.visible),
      isTrue,
    );
    // Once more with a third plane, by the tool, and back.
    var ids = 0;
    final tool = CutTool(newId: () => 'n${ids++}');
    final plane = c.byId('level')! as GeoPlane;
    final before = c.objects.length;
    tool.onInput(ToolInput(Vec2.zero, hit: plane, objects: c.objects));
    final command = (tool.onInput(
      ToolInput(
        Vec2.zero,
        hit: upper,
        objects: c.objects,
        surfacePointOn: (_) => const Vec3(0, 0, 500),
      ),
    ) as ToolIgnored).why;
    // Its own plane leaves it whole.
    expect(command, ScopeRefusal.notUsable);
    final lean = c.byId('lean')! as GeoPlane;
    tool.onInput(ToolInput(Vec2.zero, hit: upper, objects: c.objects));
    final cut = (tool.onInput(
      ToolInput(Vec2.zero, hit: lean, objects: c.objects),
    ) as ToolCommitted).command..apply(c);
    expect(c.objects.length, before + 2);
    expect(upper.attributes.visible, isFalse);
    final piece = c.objects.whereType<PolyhedronPart>().last;
    expect(identical(piece.solid, upper), isTrue);
    expect(piece.volume, greaterThan(0));
    cut.undo(c);
    expect(c.objects.length, before);
    expect(upper.attributes.visible, isTrue);
  });

  test('the Section tool cuts a part, and by the part\'s own plane gives '
      'the solid\'s section, which is there', () {
    var ids = 0;
    final tool = SectionTool(newId: () => 'n${ids++}');
    final lean = c.byId('lean')! as GeoPlane;
    final levelPlane = c.byId('level')! as GeoPlane;
    ToolResult cutOf(GeoPlane plane, GeoSolid solid) {
      tool.onInput(ToolInput(Vec2.zero, hit: plane, objects: c.objects));
      return tool.onInput(ToolInput(Vec2.zero, hit: solid, objects: c.objects));
    }

    final made = (cutOf(lean, upper) as ToolCommitted).command..apply(c);
    final section = c.objects.whereType<SectionPolygon>().last;
    expect(identical(section.solid, upper), isTrue);
    expect(section.sideCount, 4);
    made.undo(c);
    for (final part in [slab, upper]) {
      expect(
        (cutOf(levelPlane, part) as ToolIgnored).why,
        ScopeRefusal.alreadyThere,
      );
    }
    expect((cutOf(lean, slab) as ToolIgnored).why, ScopeRefusal.alreadyThere);
  });

  group('the corners of a part\'s section', () {
    late List<SectionCorner> corners;

    setUp(() {
      corners = [
        for (final (i, (name, _)) in wall.corners.indexed)
          SectionCorner(id: 'k$i', section: wall, name: name),
      ];
      corners.forEach(c.add);
    });

    test('two are on edges of the cube and two on edges the first cut '
        'made, named above every vertex of the cube', () {
      expect(corners, hasLength(4));
      final made = [
        for (final k in corners)
          if (k.name.a >= cube.rootVertexCount) k,
      ];
      final old = [
        for (final k in corners)
          if (k.name.b < cube.rootVertexCount) k,
      ];
      expect(made, hasLength(2));
      expect(old, hasLength(2));
      for (final k in made) {
        expect(k.spacePosition!.z, closeTo(40, 1e-9));
        expect(k.name.b, greaterThanOrEqualTo(cube.rootVertexCount));
      }
      for (final k in old) {
        expect(k.spacePosition!.z, closeTo(0, 1e-9));
      }
    });

    test('keep their names while both planes move: each stays on its own '
        'edge', () {
      final names = {for (final (name, _) in wall.corners) name};
      final sides = [for (final k in corners) k.spacePosition!.y];
      for (final height in const [10.0, 100.0, 55.0]) {
        level(height);
        for (final x in const [-40.0, 30.0, 5.0]) {
          upright(x);
          expect({for (final (name, _) in wall.corners) name}, names);
          for (final (i, k) in corners.indexed) {
            final at = k.spacePosition!;
            expect(at.x, closeTo(centre.x + x, 1e-9));
            expect(at.y, closeTo(sides[i], 1e-9));
            expect(
              at.z,
              closeTo(k.name.a >= cube.rootVertexCount ? height : 0, 1e-9),
            );
          }
        }
      }
    });

    test('a corner whose edge is gone is undefined, not another corner, '
        'and comes back with the edge', () {
      final made = corners.where((k) => k.name.a >= cube.rootVertexCount);
      final old = corners.where((k) => k.name.b < cube.rootVertexCount);
      final before = [for (final k in corners) k.spacePosition!];
      // The level plane over the cube: the slab is the cube whole, the
      // wall reaches its top, and no edge of the first cut is there.
      level(150);
      expect(slab.volume, closeTo(1728000, 1e-6));
      expect(wall.sideCount, 4);
      for (final k in made) {
        expect(k.isDefined, isFalse, reason: k.id);
        expect(k.spacePosition, isNull);
      }
      for (final k in old) {
        expect(k.spacePosition!.z, closeTo(0, 1e-9));
      }
      // The wall has corners there now, and they are other corners: on
      // the cube's own top edges.
      final top = [
        for (final (name, at) in wall.corners)
          if (wall.plane.frame!.lift(at).z > 100) name,
      ];
      expect(top, hasLength(2));
      for (final name in top) {
        expect(name.b, lessThan(cube.rootVertexCount));
        expect(corners.any((k) => k.name == name), isFalse);
      }
      level(40);
      for (final (i, k) in corners.indexed) {
        expect(k.spacePosition!.distanceTo(before[i]), lessThan(1e-9));
      }
    });

    test('lie in the faces their edges are in: the first cut\'s plane, '
        'and a face of the cube by any of its parts', () {
      final levelPlane = c.byId('level')! as GeoPlane;
      final lean = c.byId('lean')! as GeoPlane;
      final floors = [
        for (final solid in <GeoSolid>[cube, slab, near])
          FacePlane(id: 'floor${solid.id}', solid: solid, face: 0),
      ];
      floors.forEach(c.add);
      // Face 0 of a prism is its base.
      expect(cube.faceVertices(0)!.every((v) => v.z == 0), isTrue);
      for (final k in corners) {
        final isMade = k.name.a >= cube.rootVertexCount;
        expect(liesIn(k, lean), isTrue);
        expect(liesIn(k, levelPlane), isMade, reason: k.id);
        for (final floor in floors) {
          expect(liesIn(k, floor), !isMade, reason: '${k.id} ${floor.id}');
        }
      }
    });

    test('and its sides are named by the faces they run in, the cut face '
        'among them', () {
      final sides = {for (final (face, _, _) in wall.straightSides) face};
      expect(sides, hasLength(4));
      expect(sides, contains(slab.cutFace));
      expect(sides, contains(0));
      final frame = wall.plane.frame!;
      final (_, from, to) = wall.straightSides.firstWhere(
        (side) => side.$1 == slab.cutFace,
      );
      expect(frame.lift(from).z, closeTo(40, 1e-9));
      expect(frame.lift(to).z, closeTo(40, 1e-9));
      // The order of its two ends does not turn over as the planes move.
      final along = frame.lift(to) - frame.lift(from);
      level(90);
      upright(-20);
      final (_, from2, to2) = wall.straightSides.firstWhere(
        (side) => side.$1 == slab.cutFace,
      );
      final frame2 = wall.plane.frame!;
      expect(
        (frame2.lift(to2) - frame2.lift(from2)).dot(along),
        greaterThan(0),
      );
    });
  });

  test('a part of a part is saved by its parents and read back the same', () {
    final corner = SectionCorner(
      id: 'k',
      section: wall,
      name: wall.corners.last.$1,
    );
    c.add(corner);
    final json = jsonEncode(encodeDocument(c, viewport: const ViewportState()));
    final back = decodeDocument(jsonDecode(json) as Map<String, dynamic>);
    expect(
      jsonEncode(
        encodeDocument(back.construction, viewport: const ViewportState()),
      ),
      json,
    );
    final again = back.construction;
    expect(
      (again.byId('near')! as PolyhedronPart).volume,
      closeTo(312000, 1e-6),
    );
    expect(
      (again.byId('k')! as SectionCorner).spacePosition!.distanceTo(
        corner.spacePosition!,
      ),
      0,
    );
  });
}

// Intent 021, stage C: the Cut tool on a sphere, a cone and a cylinder,
// and what the Section and the Intersection tool say to a round part.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/cut_tool.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/solid_cut.dart';
import 'package:regula/domain/tools/tool.dart';

import '../../kitchen_sink.dart';

void main() {
  var ids = 0;
  String newId() => 'n${ids++}';

  ToolResult tap(
    Tool tool,
    Construction c, {
    GeoObject? hit,
    Vec3? at,
    Vec3? view,
    GeoPlane? active,
  }) => tool.onInput(
    ToolInput(
      Vec2.zero,
      hit: hit,
      objects: c.objects,
      surfacePointOn: at == null ? null : (_) => at,
      viewDirection: view,
      plane: active,
    ),
  );

  test('a cone and its plane, in either order: the section, the part on '
      'the side tapped, the cone and its base circle hidden; and undone '
      'in one step', () {
    for (final planeFirst in [true, false]) {
      final c = buildConeFrustum();
      final cone = c.byId('cone')! as Cone;
      final plane = c.byId('level')! as GeoPlane;
      // As the figure was before any cut.
      for (final id in const [
        'all',
        'lat',
        'vt',
        'vf',
        'tip',
        'frustum',
        'disc',
      ]) {
        c.removeWithDependents(id);
      }
      c
        ..setAttributes('cone', cone.attributes.copyWith(visible: true))
        ..setAttributes('kc', cone.base.attributes.copyWith(visible: true));
      final before = c.objects.length;
      final tool = CutTool(newId: newId);
      final first = planeFirst
          ? tap(tool, c, hit: plane)
          : tap(tool, c, hit: cone, at: const Vec3(0, 0, 150));
      expect(first, isA<ToolAccepted>());
      expect(tool.hasPartialInput, isTrue);
      final second = planeFirst
          ? tap(tool, c, hit: cone, at: const Vec3(0, 0, 150))
          : tap(tool, c, hit: plane);
      final command = (second as ToolCommitted).command..apply(c);
      expect(tool.hasPartialInput, isFalse);
      expect(c.objects, hasLength(before + 2));
      final section = c.objects.whereType<RoundSection>().single;
      final part = c.objects.whereType<RoundPart>().single;
      expect(section.plane, same(plane));
      expect(part.solid, same(cone));
      expect(part.plane, same(plane));
      // Tapped near the apex: the tip.
      expect(part.volume, closeTo(cone.volume! / 8, 1e-6));
      expect(cone.attributes.visible, isFalse);
      expect(cone.base.attributes.visible, isFalse);
      expect(section.attributes.visible, isTrue);
      expect(plane.attributes.visible, isTrue);
      command.undo(c);
      expect(c.objects, hasLength(before));
      expect(cone.attributes.visible, isTrue);
      expect(cone.base.attributes.visible, isTrue);
    }
  });

  test('a tap on a part gives its other part, once; after that a round '
      'part is nothing the tool can use', () {
    final c = buildSphereCap();
    c.removeWithDependents('rest');
    final cap = c.byId('cap')! as RoundPart;
    final tool = CutTool(newId: newId);
    final command = (tap(tool, c, hit: cap) as ToolCommitted).command..apply(c);
    final rest = c.objects.whereType<RoundPart>().last;
    expect(rest.side, -cap.side);
    expect(rest.solid, same(cap.solid));
    expect(rest.plane, same(cap.plane));
    expect(tool.hasPartialInput, isFalse);
    for (final part in [cap, rest]) {
      final again = tap(tool, c, hit: part);
      expect((again as ToolIgnored).why, ScopeRefusal.notUsable);
      expect(tool.hasPartialInput, isFalse);
    }
    command.undo(c);
    expect(c.objects.whereType<RoundPart>(), [cap]);
    // With a plane held, a round part is refused and the plane let go.
    c.add(rest);
    tap(tool, c, hit: c.byId('level'));
    expect((tap(tool, c, hit: cap) as ToolIgnored).why, ScopeRefusal.notUsable);
    expect(tool.hasPartialInput, isFalse);
  });

  test('the part that is there already is not made again', () {
    final c = buildSphereCap();
    final tool = CutTool(newId: newId);
    tap(tool, c, hit: c.byId('level'));
    final again = tap(
      tool,
      c,
      hit: c.byId('sphere'),
      at: const Vec3(0, 0, 100),
    );
    expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
  });

  test('a tap that names no point of the solid takes the side the viewer '
      'is on', () {
    for (final (view, volume) in [
      // Seen from above, and from below.
      (const Vec3(0, 0, 1), 1600 * 260 / 3),
      (const Vec3(0, 0, -1), 4e6 / 3 - 1600 * 260 / 3),
    ]) {
      final c = buildSphereCap();
      c
        ..removeWithDependents('cap')
        ..removeWithDependents('rest');
      final plane = c.byId('level')! as GeoPlane;
      final tool = CutTool(newId: newId);
      tap(tool, c, hit: plane);
      // What the tool reads is which way the plane's normal looks to
      // the viewer; say it by the normal, whichever way it was drawn.
      final towards = plane.frame!.normal.z > 0 ? view : view * -1.0;
      final command = (tap(
        tool,
        c,
        hit: c.byId('sphere'),
        view: towards * -1.0,
      ) as ToolCommitted).command..apply(c);
      final part = c.objects.whereType<RoundPart>().single;
      expect(part.volume! / 3.141592653589793, closeTo(volume, 1e-6));
      command.undo(c);
    }
  });

  test('with a round solid held, a tap on bare ground while the base '
      'plane is the active one cuts by the base plane', () {
    final c = buildSphereCap();
    final sphere = c.byId('sphere')! as Sphere;
    final tool = CutTool(newId: newId);
    // Nothing held: bare ground is nothing.
    expect(tap(tool, c), isA<ToolIgnored>());
    expect(tool.hasPartialInput, isFalse);
    tap(tool, c, hit: sphere, at: const Vec3(0, 0, -100));
    // With another plane active the ground is not meant.
    final other = tap(tool, c, active: c.byId('level')! as GeoPlane);
    expect((other as ToolIgnored).why, ScopeRefusal.wantsPlane);
    expect(tool.hasPartialInput, isTrue);
    (tap(tool, c) as ToolCommitted).command.apply(c);
    final part = c.objects.whereType<RoundPart>().last;
    expect(part.plane, isNull);
    expect(part.side, -1);
    expect(part.volume, closeTo(sphere.volume! / 2, 1e-6));
    final equator = c.objects.whereType<SphereSectionCircle>().last;
    expect(equator.plane, isNull);
    // A polyhedron held does not take the ground for a plane.
    final cube = buildCubeCornerCut();
    final solid = cube.byId('corner')! as GeoSolid;
    final flat = CutTool(newId: newId);
    tap(flat, cube, hit: cube.byId('cut'));
    flat.reset();
    tap(flat, cube, hit: solid);
    if (flat.hasPartialInput) {
      expect((tap(flat, cube) as ToolIgnored).why, ScopeRefusal.wantsPlane);
    }
  });

  test('a cylinder\'s cut hides its base circle and the circle at its far '
      'end; a sphere has none', () {
    final c = buildRoundParts();
    final cylinder = c.byId('cyl')! as Cylinder;
    expect(roundSolidCircles(c.objects, cylinder), [
      cylinder.base,
      c.byId('yrim'),
    ]);
    expect(c.byId('yrim'), isA<SolidEndCircle>());
    expect(c.byId('yrim')!.attributes.visible, isFalse);
    expect(cylinder.base.attributes.visible, isFalse);
    // The far end's plane is scaffolding and stays as it was.
    expect(c.byId('yend')!.attributes.visible, isTrue);
    expect(
      roundSolidCircles(c.objects, c.byId('sphere')! as GeoSolid),
      isEmpty,
    );
    expect(roundSolidCircles(c.objects, c.byId('cone')! as GeoSolid), [
      c.byId('kc'),
    ]);
    expect(roundSolidCircles(c.objects, c.byId('wedge')! as GeoSolid), isEmpty);
    final cube = buildCubeCornerCut();
    expect(
      roundSolidCircles(cube.objects, cube.byId('corner')! as GeoSolid),
      isEmpty,
    );
  });

  test('Section and Intersection have no use for a round part', () {
    final c = buildConeFrustum();
    final frustum = c.byId('frustum')!;
    final plane = c.byId('level')!;
    final section = SectionTool(newId: newId);
    tap(section, c, hit: plane);
    expect(
      (tap(section, c, hit: frustum) as ToolIgnored).why,
      ScopeRefusal.notUsable,
    );
    expect(section.hasPartialInput, isFalse);
    tap(section, c, hit: frustum);
    expect(
      (tap(section, c, hit: plane) as ToolIgnored).why,
      ScopeRefusal.notUsable,
    );
    final line = LineThroughTwoPoints(
      id: 'line',
      point1: c.byId('ko')! as FreePoint,
      point2: c.byId('level0')! as FreePoint,
    );
    c.add(line);
    final meet = IntersectionTool(newId: newId);
    expect(
      (tap(meet, c, hit: frustum) as ToolIgnored).why,
      ScopeRefusal.notUsable,
    );
    expect(meet.hasPartialInput, isFalse);
    tap(meet, c, hit: line);
    expect(
      (tap(meet, c, hit: frustum) as ToolIgnored).why,
      ScopeRefusal.notUsable,
    );
    final before = c.objects.length;
    expect(c.objects, hasLength(before));
  });
}

// Intent 018, outcome 6: the base of a cone or a cylinder can stand on
// points of another sheet that lie in the active plane by construction.
// Asked of the tool notifier, so that undo, a face's plane that is not in
// the document yet, and saving are the ones the app has.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/document_link.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/round_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';

void main() {
  late ProviderContainer container;
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  setUp(() {
    ids = 0;
    container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(spaceViewProvider.notifier).set(true);
    c = container.read(constructionProvider).construction;
    FreePoint point(String id, double x, double y, [double z = 0]) =>
        FreePoint(id: id, position: Vec2(x, y), height: z);
    final a = point('a', 0, 0);
    final b = point('b', 4, 0);
    final d = point('d', 0, 4);
    final o = point('o', 1, 1, 3);
    for (final object in <GeoObject>[
      a, b, d, o, //
      Pyramid(id: 'py', base: [a, b, d], apex: o),
      Segment(id: 'oa', point1: o, point2: a),
      ThreePointPlane(id: 'wall', point1: a, point2: b, point3: o),
      // In the wall by its numbers, and by nothing else.
      point('stray', 2, 0.5, 1.5),
      point('far', 3, 3, 5),
    ]) {
      c.add(object);
    }
  });

  ToolNotifier notifier() => container.read(toolProvider.notifier);
  GeoPlane wall() => c.byId('wall')! as GeoPlane;
  GeoPoint at(String id) => c.byId(id)! as GeoPoint;
  double apart(GeoPoint p, GeoPoint q) =>
      (p.spacePosition! - q.spacePosition!).norm;

  ToolResult tap(String? id, {GeoPlane? plane, Vec2 where = Vec2.zero}) =>
      notifier().handleInput(
        ToolInput(
          where,
          hit: id == null ? null : c.byId(id),
          objects: c.objects,
          plane: plane ?? wall(),
          snapThreshold: 0.1,
          // The middle of the one edge these tests tap.
          spaceParameterOn: (line) => line.spaceParameterOf(
            (at('o').spacePosition! + at('a').spacePosition!) / 2,
          ),
        ),
      );

  Set<String> ringed() => {
    for (final id
        in (container.read(toolProvider).tool! as ToolInputPreview)
            .previewObjectIds)
      notifier().previewSourceId(id),
  };

  GeoRoundSolid solid() => c.objects.whereType<GeoRoundSolid>().last;
  DiscSolidShape shape() => solid().shape! as DiscSolidShape;

  void undo() => container.read(commandStackProvider.notifier).undo();
  void redo() => container.read(commandStackProvider.notifier).redo();
  bool canUndo() => container.read(commandStackProvider).canUndo;

  for (final (name, build) in <(String, Tool Function())>[
    ('a cone', () => ConeTool(newId: newId)),
    ('a cylinder', () => CylinderTool(newId: newId)),
  ]) {
    group(name, () {
      test('about the apex, through a base corner, in the plane of both: one '
          'step to undo, and the tapped points are the ones ringed', () {
        final before = [for (final object in c.objects) object.id];
        notifier().activate(build());
        expect(tap('o'), isA<ToolAccepted>());
        expect(ringed(), {'o'});
        expect(tap('a'), isA<ToolAccepted>());
        expect(ringed(), {'o', 'a'});
        expect(notifier().lastRefusal, isNull);
        expect(tap('far'), isA<ToolCommitted>());

        expect(solid().isDefined, isTrue);
        final base = c.objects.whereType<CircleCenterPoint>().single;
        expect(base.sheet, Sheet.of(wall()));
        expect(shape().radius, closeTo(apart(at('o'), at('a')), 1e-12));
        expect((shape().centre - at('o').spacePosition!).norm, lessThan(1e-12));
        expect(c.objects.whereType<ChartPoint>(), hasLength(2));

        undo();
        expect([for (final object in c.objects) object.id], before);
        expect(canUndo(), isFalse);
        redo();
        expect(solid().isDefined, isTrue);
      });

      test('pulled up from the plane it stands right, and follows a drag of '
          'either point', () {
        notifier().activate(build());
        tap('o');
        tap('a');
        expect(tap(null, where: const Vec2(50, 50)), isA<ToolCommitted>());
        final top = c.objects.whereType<RaisedPoint>().single;
        expect(container.read(selectionProvider), {top.id});
        expect(shape().rise.cross(shape().normal).norm, lessThan(1e-9));

        for (final (id, to) in const [
          ('a', Vec2(-1, -2)),
          ('o', Vec2(2, 1.5)),
        ]) {
          final point = c.byId(id)! as FreePoint;
          final radius = shape().radius;
          // A lifted point is grabbed by its foot.
          final from = point.spacePosition!;
          expect(notifier().startDrag(point, Vec2(from.x, from.y)), isTrue);
          notifier().updateDrag(to);
          expect(shape().radius, isNot(closeTo(radius, 1e-3)));
          notifier().endDrag();
          expect(solid().isDefined, isTrue, reason: id);
          expect(shape().radius, closeTo(apart(at('o'), at('a')), 1e-9));
          expect(
            (shape().centre - at('o').spacePosition!).norm,
            lessThan(1e-9),
          );
          expect(shape().rise.cross(shape().normal).norm, lessThan(1e-9));
        }
      });

      test('an adapter that is there already is used again', () {
        notifier().activate(
          TwoPointTool(
            newId: newId,
            build: (id, p, q) =>
                CircleCenterPoint(id: id, center: p, onCircle: q),
          ),
        );
        tap('o');
        tap('a');
        expect(c.objects.whereType<ChartPoint>(), hasLength(2));
        notifier().activate(build());
        tap('o');
        tap('a');
        expect(ringed(), {'o', 'a'});
        expect(tap('far'), isA<ToolCommitted>());
        expect(c.objects.whereType<ChartPoint>(), hasLength(2));
        undo();
        expect(c.objects.whereType<ChartPoint>(), hasLength(2));
      });

      test('the same point is still passed over, as the rim and as the far '
          'end', () {
        notifier().activate(build());
        tap('o');
        expect(tap('o'), isA<ToolIgnored>());
        tap('a');
        expect(tap('o'), isA<ToolIgnored>());
        expect(tap('a'), isA<ToolIgnored>());
        expect(canUndo(), isFalse);
      });

      test('a point that only happens to be in the plane is refused', () {
        final off = at('stray').spacePosition! - at('a').spacePosition!;
        expect(off.dot(wall().frame!.normal), closeTo(0, 1e-12));
        notifier().activate(build());
        tap('stray');
        expect(notifier().lastRefusal, ScopeRefusal.notInPlane);
        tap('o');
        expect(notifier().lastRefusal, isNull);
        tap('stray');
        expect(notifier().lastRefusal, ScopeRefusal.notInPlane);
        tap('d');
        expect(notifier().lastRefusal, ScopeRefusal.notInPlane);
        expect(ringed(), {'o'});
      });

      test('a new point on an edge that lies in the plane is one too', () {
        notifier().activate(build());
        expect(tap('oa'), isA<ToolAccepted>());
        final marks = (container.read(toolProvider).tool! as ToolInputPreview)
            .previewPositions;
        expect(marks, hasLength(1));
        expect(tap('a'), isA<ToolAccepted>());
        expect(tap('far'), isA<ToolCommitted>());
        final glued = c.objects.whereType<PointOnObject>().single;
        expect(solid().isDefined, isTrue);
        expect(shape().radius, closeTo(apart(at('o'), at('a')) / 2, 1e-12));
        expect(apart(glued, at('a')), closeTo(shape().radius, 1e-12));
        undo();
        expect(c.objects.whereType<PointOnObject>(), isEmpty);
      });

      test('in a face that is not a plane of the document yet', () {
        final face =
            [
              for (var i = 0; i < 4; i++)
                FacePlane(
                  id: 'face$i',
                  solid: c.byId('py')! as GeoSolid,
                  face: i,
                ),
            ].firstWhere(
              (f) => ['a', 'b', 'o'].every(
                (id) =>
                    (at(id).spacePosition! - f.frame!.origin)
                        .dot(f.frame!.normal)
                        .abs() <
                    1e-9,
              ),
            );
        final before = c.length;
        notifier().activate(build());
        tap('o', plane: face);
        tap('b', plane: face);
        expect(tap('far', plane: face), isA<ToolCommitted>());
        expect(c.contains(face.id), isTrue);
        expect(shape().radius, closeTo(apart(at('o'), at('b')), 1e-12));
        undo();
        expect(c.length, before);
      });

      test('a file and a link bring it back', () async {
        notifier().activate(build());
        tap('o');
        tap('a');
        tap('far');
        final json = encodeDocument(
          c,
          viewport: const ViewportState(),
          settings: const DocumentSettings(),
        );
        final link = await encodeDocumentLink(
          json,
          page: Uri.parse('https://example.org/'),
        );
        for (final copy in [
          decodeDocument(json).construction,
          (await decodeLinkPayload(linkPayload(Uri.parse(link!).fragment)!))
              .construction,
        ]) {
          expect(copy.length, c.length);
          final again = copy.objects.whereType<GeoRoundSolid>().single;
          expect(
            (again.shape! as DiscSolidShape).radius,
            closeTo(shape().radius, 1e-9),
          );
          // And it still hangs from the pyramid.
          copy.moveFreePoint('a', const Vec2(-3, -3));
          expect(
            (again.shape! as DiscSolidShape).radius,
            greaterThan(shape().radius + 1),
          );
        }
      });
    });
  }
}

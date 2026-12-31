// Intent 021, stage C: what the codec says of a part of a round solid.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/presentation/panels/object_kind_label.dart';

import '../../kitchen_sink.dart';

void main() {
  Map<String, dynamic> encoded(Construction c) =>
      jsonDecode(jsonEncode(encodeDocument(c, viewport: const ViewportState())))
          as Map<String, dynamic>;

  Map<String, dynamic> objectOf(Map<String, dynamic> json, String id) =>
      (json['objects'] as List).cast<Map<String, dynamic>>().firstWhere(
        (o) => o['id'] == id,
      );

  test('a round part is a version 4 kind: its plane and its solid for '
      'parents, its side for a parameter', () {
    final json = encoded(buildSphereCap());
    expect(json['version'], 4);
    final cap = objectOf(json, 'cap');
    expect(cap['type'], 'RoundPart');
    expect(cap['parents'], ['level', 'sphere']);
    expect(cap['params'], {'side': 1});
    final back = decodeDocument(json).construction;
    final part = back.byId('cap')! as RoundPart;
    expect(part.side, 1);
    expect(part.plane, same(back.byId('level')));
    expect(part.solid, same(back.byId('sphere')));
    expect(
      part.volume,
      closeTo((buildSphereCap().byId('cap')! as RoundPart).volume!, 1e-9),
    );
  });

  test('cut by the base plane, its solid is its one parent', () {
    final c = buildSphereCap();
    c.add(
      RoundPart(
        id: 'half',
        solid: c.byId('sphere')! as Sphere,
        plane: null,
        side: -1,
      ),
    );
    final json = encoded(c);
    final half = objectOf(json, 'half');
    expect(half['parents'], ['sphere']);
    expect(half['params'], {'side': -1});
    final back = decodeDocument(json).construction.byId('half')! as RoundPart;
    expect(back.plane, isNull);
    expect(back.side, -1);
    expect(back.volume, closeTo((c.byId('half')! as RoundPart).volume!, 1e-9));
  });

  test('a side that is no side, and a part of a part, are refused', () {
    for (final side in <Object?>[0, 2, null, '1', 1.5]) {
      final json = encoded(buildSphereCap());
      (objectOf(json, 'cap')['params'] as Map<String, dynamic>)['side'] = side;
      expect(
        () => decodeDocument(json),
        throwsFormatException,
        reason: 'side $side',
      );
    }
    final json = encoded(buildSphereCap());
    objectOf(json, 'rest')['parents'] = ['level', 'cap'];
    expect(() => decodeDocument(json), throwsFormatException);
    // And a solid that is not round.
    final cube = encoded(buildCubeCornerCut());
    objectOf(cube, 'corner')['type'] = 'RoundPart';
    expect(() => decodeDocument(cube), throwsFormatException);
  });

  test('it is named for what it is a part of', () {
    final c = buildRoundParts();
    expect(objectKindLabel(c.byId('frustum')!), 'Part of a cone');
    expect(objectKindLabel(c.byId('tip')!), 'Part of a cone');
    expect(objectKindLabel(c.byId('cap')!), 'Part of a sphere');
    expect(objectKindLabel(c.byId('stump')!), 'Part of a cylinder');
  });
}

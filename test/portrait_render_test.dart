import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_game_player/app_game_player.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinyong_world/bootstrap.dart';
import 'package:jinyong_world/screens/player/player_portrait.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'bundled sheets and shader render eight distinct portraits and five independent dyes',
    (tester) async {
      final boundaryKey = GlobalKey();
      Future<Uint8List> pixels(PlayerProfile player) async {
        await tester.pumpWidget(
          Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: SizedBox(
                width: 280,
                child: PlayerPortrait(player: player),
              ),
            ),
          ),
        );
        // The asset future is completed on the engine's real clock.
        if (find.byType(CustomPaint).evaluate().isEmpty) {
          await tester.runAsync(() => portraitArt);
          await tester.pump();
        }
        expect(find.byType(CustomPaint), findsOneWidget);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundaryKey),
        );
        final data = await tester.runAsync(() async {
          final frame = await boundary.toImage();
          try {
            return (await frame.toByteData(format: ui.ImageByteFormat.rawRgba))!
                .buffer
                .asUint8List();
          } finally {
            frame.dispose();
          }
        });
        return data!;
      }

      final base = PlayerProfile();
      // Decode the assets outside the fake test clock.
      expect(await tester.runAsync(() => portraitArt), isNotNull);

      int difference(Uint8List a, Uint8List b) {
        var changed = 0;
        for (var i = 0; i < a.length; i += 4) {
          if ((a[i] - b[i]).abs() +
                  (a[i + 1] - b[i + 1]).abs() +
                  (a[i + 2] - b[i + 2]).abs() >
              25) {
            changed++;
          }
        }
        return changed;
      }

      final presets = <Uint8List>[];
      for (final gender in PlayerGender.values) {
        for (final style in HairStyle.values) {
          final current = await pixels(
            base.copyWith(gender: gender, hairStyle: style),
          );
          expect(current[3], 0, reason: 'corner must be transparent');
          expect(
            current[(280 * 175 + 140) * 4 + 3],
            // The original watercolor is 98-99% opaque at the center.
            inInclusiveRange(250, 255),
            reason: 'missing portrait body',
          );
          for (final other in presets) {
            expect(difference(current, other), greaterThan(1000));
          }
          presets.add(current);
        }
      }
      final reference = presets.first;
      // Hair, cheek, outer robe, under-robe and scarf in the first cell.
      const samples = [
        (163, 45),
        (150, 108),
        (104, 246),
        (190, 265),
        (134, 168),
      ];
      for (final (part, variation) in [
        base.copyWith(hairColor: 'silver'),
        base.copyWith(skinColor: 'deep'),
        base.copyWith(robeColor: 'red'),
        base.copyWith(innerColor: 'gold'),
        base.copyWith(sashColor: 'white'),
      ].indexed) {
        final dyed = await pixels(variation);
        expect(
          difference(dyed, reference),
          inInclusiveRange(500, 40000),
          reason: variation.toJson().toString(),
        );
        for (final (index, (x, y)) in samples.indexed) {
          final offset = (y * 280 + x) * 4;
          final before = reference.sublist(offset, offset + 3);
          final after = dyed.sublist(offset, offset + 3);
          expect(
            after,
            index == part ? isNot(equals(before)) : equals(before),
            reason: 'Part $part, sample $index',
          );
        }
        for (var i = 3; i < dyed.length; i += 4) {
          if (dyed[i] != reference[i]) {
            fail('Dye changed silhouette at pixel ${i ~/ 4}');
          }
        }
      }
    },
  );
}

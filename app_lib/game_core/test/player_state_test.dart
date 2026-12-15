import 'dart:convert';
import 'dart:io';

import 'package:app_game_core/app_game_core.dart';
import 'package:test/test.dart';

void main() {
  late WorldContent content;
  setUp(() {
    content = WorldContent.fromJson(
      jsonDecode(File('test/fixtures/prologue.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  test(
    'creation, travel, event settlement and restoration retain the player',
    () {
      final player = randomizePlayerAppearance(
        PlayerProfile(name: '阿青', gender: PlayerGender.female),
        735,
      );
      final initial = GameState.initial(content, player: player);
      final event = reduceGame(
        initial,
        const ChooseOption('village_rumor', 'listen'),
        content,
      );
      expect(event.accepted, isTrue);
      final travel = reduceGame(event.state, const TravelTo('inn'), content);
      expect(travel.accepted, isTrue);
      expect(travel.state.player, same(player));
      final restored = GameState.fromJson(
        jsonDecode(jsonEncode(travel.state.toJson())) as Map<String, dynamic>,
        content: content,
      );
      expect(restored.player.toJson(), player.toJson());
      expect(restored.toJson(), travel.state.toJson());
      expect(initial.rngState, GameState.initial(content).rngState);
    },
  );

  test(
    'v1 states without player use defaults and explicit bad profiles fail',
    () {
      final legacy = GameState.initial(content).toJson()..remove('player');
      expect(GameState.fromJson(legacy, content: content).player.name, '查内姆');
      for (final value in <Object?>[
        null,
        [],
        'bad',
        <String, dynamic>{},
        {...PlayerProfile().toJson(), 'gender': 'bad'},
      ]) {
        expect(
          () => GameState.fromJson({
            ...legacy,
            'player': value,
          }, content: content),
          throwsFormatException,
        );
      }
    },
  );

  test('cosmetic appearance cannot change rule or battle results', () {
    GameState reachValley(PlayerProfile player) {
      var state = GameState.initial(content, player: player);
      for (final action in <GameAction>[
        const ChooseOption('village_rumor', 'listen'),
        const TravelTo('inn'),
        const ChooseOption('inn_information', 'help'),
        const TravelTo('valley'),
        const ChooseOption(
          'valley_guard',
          'challenge',
          tactic: BattleTactic.defensive,
        ),
      ]) {
        final next = reduceGame(state, action, content);
        expect(next.accepted, isTrue, reason: next.message);
        state = next.state;
      }
      return state;
    }

    final a = reachValley(PlayerProfile());
    final b = reachValley(randomizePlayerAppearance(PlayerProfile(), 9786));
    expect(a.toJson()..remove('player'), b.toJson()..remove('player'));
    expect(b.books, {'prototype_scroll'});
  });

  test(
    'wardrobe changes only appearance at home without consuming actions',
    () {
      final json = jsonDecode(
        File('test/fixtures/prologue.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      (json['locations'] as List<dynamic>).add({
        'id': 'home',
        'name': '家',
        'description': '主角的家。',
        'x': 0.1,
        'y': 0.1,
      });
      final world = WorldContent.fromJson(json);
      final initial = GameState.initial(world);
      final atHome = reduceGame(initial, const TravelTo('home'), world).state;
      final outfit = atHome.player.copyWith(
        hairStyle: HairStyle.loose,
        hairColor: 'silver',
        skinColor: 'tan',
        robeColor: 'purple',
        sashColor: 'gold',
        innerColor: 'white',
      );
      final changed = reduceGame(atHome, ChangeAppearance(outfit), world);
      expect(changed.accepted, isTrue);
      expect(changed.state.player, same(outfit));
      expect(
        changed.state.toJson()..remove('player'),
        atHome.toJson()..remove('player'),
      );
      expect(atHome.player.robeColor, 'jade');
      expect(
        GameState.fromJson(
          changed.state.toJson(),
          content: world,
        ).player.toJson(),
        outfit.toJson(),
      );

      for (final player in [
        outfit.copyWith(name: '阿青'),
        outfit.copyWith(gender: PlayerGender.female),
        outfit.copyWith(origin: PlayerOrigin.healer),
      ]) {
        final rejected = reduceGame(atHome, ChangeAppearance(player), world);
        expect(rejected.accepted, isFalse);
        expect(rejected.state, same(atHome));
      }
      final remote = reduceGame(initial, ChangeAppearance(outfit), world);
      expect(remote.accepted, isFalse);
      expect(remote.state, same(initial));
    },
  );
}

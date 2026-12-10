import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jinyong_world/core/engine.dart';

Map<String, dynamic> readContentJson() =>
    jsonDecode(File('assets/content/prologue.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  late WorldContent content;
  late GameState initial;

  setUp(() {
    content = WorldContent.fromJson(readContentJson());
    initial = GameState.initial(content);
  });

  GameState reachValley({String innChoice = 'help'}) {
    var state = initial;
    for (final action in <GameAction>[
      const ChooseOption('village_rumor', 'listen'),
      const TravelTo('inn'),
      ChooseOption('inn_information', innChoice),
      const TravelTo('valley'),
    ]) {
      final result = reduceGame(state, action, content);
      expect(result.accepted, isTrue, reason: result.message);
      state = result.state;
    }
    return state;
  }

  test('map discovery and access are distinct and cannot be bypassed', () {
    final valley = content.locationById('valley')!;
    expect(locationAvailability(valley, initial), Availability.hidden);
    final hiddenAttempt = reduceGame(
      initial,
      const TravelTo('valley'),
      content,
    );
    expect(hiddenAttempt.accepted, isFalse);
    expect(hiddenAttempt.state, same(initial));

    final informed = reduceGame(
      initial,
      const ChooseOption('village_rumor', 'listen'),
      content,
    ).state;
    expect(locationAvailability(valley, informed), Availability.locked);
    final lockedAttempt = reduceGame(
      informed,
      const TravelTo('valley'),
      content,
    );
    expect(lockedAttempt.accepted, isFalse);
    expect(lockedAttempt.state, same(informed));
    expect(locationAvailability(valley, reachValley()), Availability.available);
  });

  test(
    'events reject remote access, invalid choices and duplicate completion',
    () {
      final remote = reduceGame(
        initial,
        const ChooseOption('inn_information', 'help'),
        content,
      );
      expect(remote.accepted, isFalse);
      expect(remote.state, same(initial));
      final invalid = reduceGame(
        initial,
        const ChooseOption('village_rumor', 'nonexistent'),
        content,
      );
      expect(invalid.accepted, isFalse);
      expect(invalid.state, same(initial));
      final first = reduceGame(
        initial,
        const ChooseOption('village_rumor', 'listen'),
        content,
      );
      final repeat = reduceGame(
        first.state,
        const ChooseOption('village_rumor', 'listen'),
        content,
      );
      expect(repeat.accepted, isFalse);
      expect(repeat.state, same(first.state));
    },
  );

  test('both narrative branches finish and affect another location', () {
    for (final branch in ['help', 'threaten']) {
      final result = reduceGame(
        reachValley(innChoice: branch),
        const ChooseOption('valley_guard', 'challenge'),
        content,
      );
      expect(result.battle!.won, isTrue);
      expect(result.state.books, contains('prototype_scroll'));
      final shrine = reduceGame(
        result.state,
        const TravelTo('shrine'),
        content,
      );
      final expectedEvent = branch == 'help'
          ? 'shrine_helped'
          : 'shrine_threatened';
      expect(eventsAtLocation(content, shrine.state).map((event) => event.id), [
        expectedEvent,
      ]);
      final ending = reduceGame(
        shrine.state,
        ChooseOption(expectedEvent, 'continue'),
        content,
      );
      expect(ending.accepted, isTrue);
      expect(ending.state.facts, contains('shrine_visited'));
    }
  });

  test(
    'the reducer rechecks choice requirements independently of UI visibility',
    () {
      final json = readContentJson();
      final event = (json['events'] as List)[2] as Map;
      final choice = (event['choices'] as List).first as Map;
      choice['requireFacts'] = ['guard_defeated'];
      final gated = WorldContent.fromJson(json);
      var state = GameState.initial(gated);
      state = reduceGame(
        state,
        const ChooseOption('village_rumor', 'listen'),
        gated,
      ).state;
      state = reduceGame(state, const TravelTo('inn'), gated).state;
      final rejected = reduceGame(
        state,
        const ChooseOption('inn_information', 'help'),
        gated,
      );
      expect(rejected.accepted, isFalse);
      expect(rejected.state, same(state));
      expect(rejected.state.facts, isNot(contains('helped_innkeeper')));
    },
  );

  test('combat is reproducible, consumes RNG and responds to tactics', () {
    final state = reachValley();
    const action = ChooseOption('valley_guard', 'challenge');
    final first = reduceGame(state, action, content);
    final second = reduceGame(state, action, content);
    expect(first.battle!.toJson(), second.battle!.toJson());
    expect(first.state.toJson(), second.state.toJson());
    expect(first.state.rngState, isNot(state.rngState));
    expect(state.rngState, initial.rngState);

    final aggressive = reduceGame(
      state,
      const ChooseOption(
        'valley_guard',
        'challenge',
        tactic: BattleTactic.aggressive,
      ),
      content,
    );
    final defensive = reduceGame(
      state,
      const ChooseOption(
        'valley_guard',
        'challenge',
        tactic: BattleTactic.defensive,
      ),
      content,
    );
    expect(
      aggressive.battle!.rounds.first.playerDamage,
      greaterThan(defensive.battle!.rounds.first.playerDamage),
    );
    expect(
      aggressive.battle!.rounds.first.enemyDamage,
      greaterThan(defensive.battle!.rounds.first.enemyDamage),
    );
  });

  test(
    'defeat permits recovery and retry without granting victory rewards',
    () {
      final wounded = reachValley().copyWith(hp: 1);
      final loss = reduceGame(
        wounded,
        const ChooseOption('valley_guard', 'challenge'),
        content,
      );
      expect(loss.battle!.won, isFalse);
      expect(loss.state.hp, 0);
      expect(loss.state.books, isEmpty);
      expect(loss.state.completedEvents, isNot(contains('valley_guard')));
      final exhausted = reduceGame(
        loss.state,
        const ChooseOption('valley_guard', 'challenge'),
        content,
      );
      expect(exhausted.accepted, isFalse);
      expect(exhausted.state, same(loss.state));

      var state = reduceGame(
        loss.state,
        const TravelTo('village'),
        content,
      ).state;
      state = reduceGame(
        state,
        const ChooseOption('village_rest', 'rest'),
        content,
      ).state;
      expect(state.hp, state.maxHp);
      state = reduceGame(state, const TravelTo('valley'), content).state;
      final victory = reduceGame(
        state,
        const ChooseOption('valley_guard', 'challenge'),
        content,
      );
      expect(victory.battle!.won, isTrue);
      expect(victory.state.books, {'prototype_scroll'});
      final repeat = reduceGame(
        victory.state,
        const ChooseOption('valley_guard', 'challenge'),
        content,
      );
      expect(repeat.accepted, isFalse);
      expect(repeat.state, same(victory.state));
    },
  );

  test('versioned saves round-trip and retain subsequent combat results', () {
    final state = reachValley();
    final encoded = jsonEncode(state.toJson());
    final restored = GameState.fromJson(
      jsonDecode(encoded) as Map<String, dynamic>,
      content: content,
    );
    expect(restored.toJson(), state.toJson());
    const action = ChooseOption('valley_guard', 'challenge');
    expect(
      reduceGame(restored, action, content).battle!.toJson(),
      reduceGame(state, action, content).battle!.toJson(),
    );
  });

  test('incompatible and invalid saves are rejected', () {
    for (final patch in <Map<String, dynamic>>[
      {'schemaVersion': 99},
      {'contentId': 'another_pack'},
      {'contentVersion': 99},
      {'locationId': 'nonexistent'},
      {'locationId': 'shrine'},
      {'rngState': 0},
      {'rngState': rngModulus},
      {'hp': -1},
      {'hp': 1000},
      {
        'facts': ['typo'],
      },
      {
        'books': ['unknown_book'],
      },
      {
        'completedEvents': ['village_rest'],
      },
    ]) {
      expect(
        () => GameState.fromJson({
          ...initial.toJson(),
          ...patch,
        }, content: content),
        throwsFormatException,
        reason: 'Must reject $patch',
      );
    }
  });

  test('content loader catches duplicate IDs and broken references', () {
    final duplicate = readContentJson();
    (duplicate['locations'] as List).add(
      (duplicate['locations'] as List).first,
    );
    expect(() => WorldContent.fromJson(duplicate), throwsFormatException);

    final brokenLocation = readContentJson();
    ((brokenLocation['events'] as List).first as Map)['locationId'] = 'typo';
    expect(() => WorldContent.fromJson(brokenLocation), throwsFormatException);

    final brokenFact = readContentJson();
    ((brokenFact['locations'] as List)[1] as Map)['discoverFacts'] = ['typo'];
    expect(() => WorldContent.fromJson(brokenFact), throwsFormatException);

    final misspelledEffect = readContentJson();
    final firstEvent = (misspelledEffect['events'] as List).first as Map;
    final firstChoice = (firstEvent['choices'] as List).first as Map;
    (firstChoice['effects'] as Map)['setFact'] = ['rumor_heard'];
    expect(
      () => WorldContent.fromJson(misspelledEffect),
      throwsFormatException,
    );

    final brokenEncounter = readContentJson();
    final choices =
        ((brokenEncounter['events'] as List)[3] as Map)['choices'] as List;
    (choices.first as Map)['encounterId'] = 'typo';
    expect(() => WorldContent.fromJson(brokenEncounter), throwsFormatException);
  });

  test('state and content collections cannot mutate previous snapshots', () {
    final sourceFacts = <String>{'rumor_heard'};
    final state = initial.copyWith(facts: sourceFacts);
    sourceFacts.add('valley_known');
    expect(state.facts, {'rumor_heard'});
    expect(() => state.facts.add('valley_known'), throwsUnsupportedError);
    expect(() => content.locations.clear(), throwsUnsupportedError);
    expect(() => content.events.first.choices.clear(), throwsUnsupportedError);
  });
}

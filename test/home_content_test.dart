import 'dart:convert';
import 'dart:io';

import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:flutter_test/flutter_test.dart';

WorldContent _bundledContent() => WorldContent.fromJson(
  jsonDecode(File('assets/content/prologue.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  late WorldContent content;
  late GameState initial;

  setUp(() {
    content = _bundledContent();
    initial = GameState.initial(content);
  });

  test('the new journey starts at home and can leave without reading', () {
    expect(initial.locationId, 'home');
    expect(content.locations.first.id, 'home');
    expect(content.locationById('home')!.name, '竹溪小筑');
    expect(eventsAtLocation(content, initial).map((event) => event.id), [
      'home_letter',
      'home_rest',
    ]);

    final departure = reduceGame(initial, const TravelTo('village'), content);
    expect(departure.accepted, isTrue);
    expect(departure.state.completedEvents, isEmpty);
    expect(
      eventsAtLocation(content, departure.state).map((event) => event.id),
      contains('village_rumor'),
    );
    final returned = reduceGame(
      departure.state,
      const TravelTo('home'),
      content,
    );
    expect(returned.accepted, isTrue);
    expect(returned.state.locationId, 'home');
  });

  test('the letter is settled once, including after a save round trip', () {
    final letter = content.eventById('home_letter')!;
    expect(letter.text, contains('{charname}'));
    expect(letter.text, contains('{honorific}'));
    expect(letter.text, contains('十四天书'));
    expect(letter.text, contains('溪山村'));
    final read = reduceGame(
      initial,
      const ChooseOption('home_letter', 'read'),
      content,
    );
    expect(read.accepted, isTrue);
    expect(initial.completedEvents, isEmpty);
    expect(read.state.completedEvents, {'home_letter'});
    expect(read.state.books, isEmpty);
    expect(read.state.rngState, initial.rngState);

    final restored = decodeGameSave(
      encodeGameSave(read.state, BattleTactic.balanced),
      content,
    ).state;
    expect(restored.locationId, 'home');
    expect(eventsAtLocation(content, restored).map((event) => event.id), [
      'home_rest',
    ]);
    final repeated = reduceGame(
      restored,
      const ChooseOption('home_letter', 'read'),
      content,
    );
    expect(repeated.accepted, isFalse);
    expect(repeated.state, same(restored));
  });

  test('home rest heals repeatedly and remote home actions are atomic', () {
    final wounded = initial.copyWith(hp: 1);
    final rested = reduceGame(
      wounded,
      const ChooseOption('home_rest', 'rest'),
      content,
    );
    expect(rested.accepted, isTrue);
    expect(rested.state.hp, rested.state.maxHp);
    expect(wounded.hp, 1);
    expect(rested.state.completedEvents, isEmpty);
    final again = reduceGame(
      rested.state.copyWith(hp: 3),
      const ChooseOption('home_rest', 'rest'),
      content,
    );
    expect(again.accepted, isTrue);
    expect(again.state.hp, again.state.maxHp);
    expect(again.state.rngState, initial.rngState);
    expect(again.state.books, isEmpty);
    expect(again.state.completedEvents, isEmpty);

    final village = reduceGame(
      wounded,
      const TravelTo('village'),
      content,
    ).state;
    for (final action in [
      const ChooseOption('home_letter', 'read'),
      const ChooseOption('home_rest', 'rest'),
    ]) {
      final rejected = reduceGame(village, action, content);
      expect(rejected.accepted, isFalse);
      expect(rejected.state, same(village));
    }
  });

  test('legacy village saves retain both complete prologue paths', () {
    for (final branch in ['help', 'threaten']) {
      // The original v1 save has no player field and starts in the village.
      final legacySave = jsonEncode({
        'appSaveVersion': 1,
        'state': {
          'schemaVersion': 1,
          'contentId': 'jianghu_prologue',
          'contentVersion': 1,
          'locationId': 'village',
          'hp': 40,
          'maxHp': 40,
          'rngState': 20261211,
          'turn': 0,
          'facts': <String>[],
          'completedEvents': <String>[],
          'books': <String>[],
        },
        'battleTactic': 'balanced',
      });
      var state = decodeGameSave(legacySave, content).state;
      expect(state.locationId, 'village');
      for (final action in [
        const ChooseOption('village_rumor', 'listen'),
        const TravelTo('inn'),
        ChooseOption('inn_information', branch),
        const TravelTo('valley'),
        const ChooseOption('valley_guard', 'challenge'),
        const TravelTo('shrine'),
        ChooseOption(
          branch == 'help' ? 'shrine_helped' : 'shrine_threatened',
          'continue',
        ),
      ]) {
        final result = reduceGame(state, action, content);
        expect(result.accepted, isTrue, reason: result.message);
        state = result.state;
      }
      expect(state.books, {'prototype_scroll'});
      expect(state.facts, contains('shrine_visited'));
      final homecoming = reduceGame(state, const TravelTo('home'), content);
      expect(homecoming.accepted, isTrue);
      expect(homecoming.state.books, state.books);
    }
  });
}

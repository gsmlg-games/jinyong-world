import 'dart:convert';
import 'dart:io';

import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinyong_world/bootstrap.dart';

import 'support/campaign_walk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorldContent world;
  late Campaign campaign;

  setUpAll(() async {
    world = await loadBundledContent();
    campaign = world.campaign!;
  });

  GameState restored(GameState state) => decodeGameSave(
    encodeGameSave(state, BattleTactic.defensive),
    world,
  ).state;

  void rejected(GameState state, GameAction action) {
    final result = reduceGame(state, action, world);
    expect(result.accepted, isFalse);
    expect(result.state, same(state));
    expect(result.arena, isNull);
    expect(result.battle, isNull);
  }

  test(
    'the bundled graph matches the 14 distinct volumes and not the fragment',
    () {
      expect(campaign.stories.map((s) => s.title).toSet(), {
        '飞狐外传',
        '雪山飞狐',
        '连城诀',
        '天龙八部',
        '射雕英雄传',
        '白马啸西风',
        '鹿鼎记',
        '笑傲江湖',
        '书剑恩仇录',
        '神雕侠侣',
        '侠客行',
        '倚天屠龙记',
        '碧血剑',
        '鸳鸯刀',
      });
      final fresh = GameState.initial(world);
      for (final story in campaign.stories) {
        final there = fresh.copyWith(locationId: story.opening.locationId);
        expect(story.nextEvent(there), isNull);
        rejected(there, ChooseOption(story.id, 'a'));
      }
      for (final help in [true, false]) {
        final start = afterPrologue(world, help: help);
        expect(start.books, {'prototype_scroll'});
        expect(campaign.completedBooks(start), 0);
        expect(nextPrologueEvent(world, start), isNull);
        expect(campaign.stageOf(start), isNull);
        expect(
          campaign.stories.every((s) => s.nextEvent(start) == s.opening),
          isTrue,
        );
      }
    },
  );

  test(
    'all 28 branches have a playable resolution and mutually exclusive paths',
    () {
      final start = afterPrologue(world);
      final fresh = visit(
        world,
        start,
        world.eventById('village_rest')!,
        'rest',
      );
      for (final story in campaign.stories) {
        for (final (index, route) in story.routes.indexed) {
          final chosen = visit(
            world,
            fresh,
            story.opening,
            story.opening.choices[index].id,
          );
          final midway = restored(chosen);
          expect(midway.toJson(), chosen.toJson());
          expect(story.nextEvent(midway), route);
          expect(story.completed(midway), isFalse);
          rejected(midway, ChooseOption(story.id, index == 0 ? 'b' : 'a'));
          final excluded = story.routes[1 - index];
          rejected(
            act(world, midway, TravelTo(excluded.locationId)),
            ChooseOption(excluded.id, 'finish'),
          );
          rejected(midway, ChooseOption(route.id, 'finish'));
          final finished = visit(world, midway, route, 'finish');
          expect(story.completed(finished), isTrue, reason: route.id);
          expect(story.usedBond(finished), isFalse);
          expect(story.nextEvent(finished), isNull);
          expect(finished.books, {'prototype_scroll', story.bookId});
          expect(campaign.bondsWith(story.keeperId, restored(finished)), 1);
          rejected(restored(finished), ChooseOption(route.id, 'finish'));
          expect(finished.completedEvents, isNot(contains(excluded.id)));
        }
      }
    },
  );

  test(
    'a public resolution unlocks the shared keeper route in either order',
    () {
      final start = afterPrologue(world);
      for (final story in campaign.stories) {
        final route = story.routes.last;
        if (route.choices.first.encounterId == null) continue;
        final started = visit(world, start, story.opening, 'b');
        final alone = act(world, started, TravelTo(route.locationId));
        rejected(alone, ChooseOption(route.id, 'bond'));
        final partner = campaign.partnerOf(story);
        final back = restored(collect(world, alone, partner));
        final end = visit(world, back, route, 'bond');
        expect(story.usedBond(restored(end)), isTrue);
        expect(partner.usedBond(end), isFalse);
        expect(end.hp, alone.hp);
        expect(end.rngState, alone.rngState);
        expect(campaign.bondsWith(story.keeperId, end), 2);
        expect(campaign.completedBooks(end), 2);
        rejected(end, ChooseOption(route.id, 'finish'));
      }
    },
  );

  test('paired books cannot waive both duels retroactively', () {
    final first = campaign.stories.first;
    final other = campaign.partnerOf(first);
    var state = visit(world, afterPrologue(world), first.opening, 'b');
    state = visit(world, state, first.routes.last, 'finish');
    state = visit(world, state, other.opening, 'b');
    state = visit(world, state, other.routes.last, 'bond');
    expect(first.usedBond(restored(state)), isFalse);
    final forged = state.copyWith(facts: {...state.facts, first.bondFact});
    expect(() => restored(forged), throwsFormatException);
  });

  test(
    'a lost spar leaves its route open, and can be retried after resting',
    () {
      final story = campaign.stories.first;
      final start = visit(world, afterPrologue(world), story.opening, 'b');
      final route = story.routes.last;
      final defeated = visit(world, start.copyWith(hp: 1), route, 'finish');
      expect(defeated.hp, 0);
      expect(defeated.books, start.books);
      expect(story.nextEvent(defeated), route);
      rejected(defeated, ChooseOption(route.id, 'finish'));
      final rested = visit(
        world,
        restored(defeated),
        world.eventById('home_rest')!,
        'rest',
      );
      final won = visit(world, rested, route, 'finish');
      expect(story.completed(won), isTrue);
    },
  );

  test('13 + fragment stays locked. The last distinct volume starts the finale in any order', () {
    final state = collected(world, 13);
    expect(state.books.length, 14);
    expect(campaign.completedBooks(state), 13);
    expect(campaign.stageOf(state), isNull);
    for (final stage in FinaleStage.values) {
      rejected(state, AdvanceFinale(stage));
    }
    final added = collect(world, restored(state), campaign.stories.last);
    expect(added.hp, added.maxHp);
    expect(campaign.stageOf(added), FinaleStage.tournament);
    var reverse = afterPrologue(world, help: false);
    for (final line in campaign.stories.reversed) {
      reverse = collect(world, reverse, line);
    }
    expect(reverse.books, added.books);
    expect(campaign.stageOf(reverse), FinaleStage.tournament);
  });

  test(
    'the complete finale survives saving between stages and cannot pay twice',
    () {
      final start = collected(world, 14);
      var state = restored(start);
      rejected(state, const AdvanceFinale(FinaleStage.showdown));
      rejected(state, const AdvanceFinale(FinaleStage.departure));
      rejected(state, const TravelTo('home'));
      for (final stage in [
        FinaleStage.tournament,
        FinaleStage.departure,
        FinaleStage.showdown,
      ]) {
        expect(campaign.stageOf(state), stage);
        final action = AdvanceFinale(stage, tactic: BattleTactic.defensive);
        final result = reduceGame(state, action, world);
        expect(result.accepted, isTrue);
        if (stage == FinaleStage.departure) {
          expect(result.arena, isNull);
          expect(result.state.rngState, state.rngState);
          expect(result.state.hp, state.maxHp);
        } else {
          final report = result.arena!;
          expect(report.won, isTrue);
          expect(report.melee, stage == FinaleStage.showdown);
          expect(result.state.rngState, report.nextRngState);
          expect(result.state.hp, report.remainingHp);
          expect(
            report.heroes.map((h) => h.id).toSet(),
            campaign.stories.map((s) => s.keeperId).toSet(),
          );
          if (report.melee) {
            expect(
              report.rounds.first.incoming.where((n) => n > 0).length,
              greaterThan(1),
            );
          } else {
            expect(report.rounds.map((r) => r.targetIndex).toSet().length, 7);
            for (final round in report.rounds) {
              expect(
                round.incoming.where((n) => n > 0).length,
                lessThanOrEqualTo(1),
              );
            }
          }
        }
        expect(result.state.turn, state.turn + 1);
        expect(result.state.books, start.books);
        state = restored(result.state);
        expect(state.toJson(), result.state.toJson());
        rejected(state, action);
      }
      expect(campaign.stageOf(state), FinaleStage.ending);
      for (final stage in FinaleStage.values) {
        rejected(state, AdvanceFinale(stage));
      }
      rejected(state, const TravelTo('inn'));
      rejected(state, const ChooseOption('home_rest', 'rest'));
    },
  );

  test(
    'losing either arena keeps that stage, consumes RNG and permits a rematch',
    () {
      for (final stage in [FinaleStage.tournament, FinaleStage.showdown]) {
        var state = collected(world, 14);
        if (stage == FinaleStage.showdown) {
          state = act(
            world,
            state,
            const AdvanceFinale(
              FinaleStage.tournament,
              tactic: BattleTactic.defensive,
            ),
          );
          state = act(world, state, const AdvanceFinale(FinaleStage.departure));
        }
        final action = AdvanceFinale(stage, tactic: BattleTactic.defensive);
        final loss = reduceGame(state.copyWith(hp: 1), action, world);
        expect(loss.arena!.won, isFalse);
        expect(loss.state.rngState, isNot(state.rngState));
        expect(loss.state.hp, state.maxHp);
        expect(loss.state.books, state.books);
        expect(campaign.stageOf(loss.state), stage);
        final retry = reduceGame(restored(loss.state), action, world);
        expect(retry.accepted, isTrue);
        expect(retry.arena!.rounds, isNotEmpty);
      }
    },
  );

  test('legacy saves retain prologue progress, mismatched and forged campaign saves fail', () {
    final plain = WorldContent.fromJson(
      jsonDecode(File('assets/content/prologue.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final legacy = afterPrologue(plain);
    final migrated = restored(legacy);
    expect(migrated.locationId, legacy.locationId);
    expect(migrated.facts, legacy.facts);
    expect(migrated.books, {'prototype_scroll'});
    expect(migrated.campaignVersions, campaign.versions);
    expect(campaign.completedBooks(migrated), 0);
    final valid = collected(world, 13);
    final old = valid.toJson()..remove('campaignVersions');
    final invalid = [
      old,
      migrated
          .copyWith(facts: {...migrated.facts, 'threatened_innkeeper'})
          .toJson(),
      valid
          .copyWith(books: {...valid.books}..remove('prototype_scroll'))
          .toJson(),
      valid
          .copyWith(
            completedEvents: {...valid.completedEvents}
              ..remove('shrine_helped'),
          )
          .toJson(),
      collected(world, 14).copyWith(hp: 0).toJson(),
      valid
          .copyWith(facts: {...valid.facts, campaign.stories.first.bondFact})
          .toJson(),
      {...valid.toJson(), 'campaignVersions': null},
      {
        ...valid.toJson(),
        'campaignVersions': {...campaign.versions, 'world.finale': 99},
      },
      {
        ...valid.toJson(),
        'campaignVersions': {...campaign.versions, 'characters.main': 0},
      },
      valid
          .copyWith(books: {...valid.books, campaign.stories.last.bookId})
          .toJson(),
      valid.copyWith(facts: {...valid.facts, 'finale.victory'}).toJson(),
      valid
          .copyWith(
            facts: {...valid.facts, campaign.stories.first.routes.last.id},
          )
          .toJson(),
      valid
          .copyWith(
            completedEvents: {...valid.completedEvents}
              ..remove(campaign.stories.first.id),
          )
          .toJson(),
    ];
    for (final json in invalid) {
      expect(
        () => GameState.fromJson(json, content: world),
        throwsFormatException,
      );
    }
  });
}

import 'package:app_game_core/app_game_core.dart';
import 'package:test/test.dart';

// A local fixture keeps the combat tests independent of the Flutter bundle.
final _heroes = [
  for (var i = 0; i < 7; i++)
    ArenaHero(
      id: 'hero.$i',
      name: '英雄$i',
      hp: 16 + i,
      attack: const [4, 4, 5, 5, 5, 5, 6][i],
    ),
];

GameState _start(int seed, {int maxHp = 40}) => GameState(
  contentId: 'test',
  contentVersion: 1,
  locationId: 'test',
  hp: maxHp,
  maxHp: maxHp,
  rngState: seed,
);

ArenaReport _fight(
  GameState state, {
  required bool melee,
  BattleTactic tactic = BattleTactic.balanced,
}) => simulateArena(
  state,
  _heroes,
  tactic,
  melee: melee,
  playerAttack: melee ? 18 : 12,
);

void main() {
  test('each duel inherits the previous HP and random stream', () {
    final state = _start(1);
    final result = _fight(state, melee: false);
    expect(result.won, isTrue);
    expect(result.remainingHp, 6);
    expect(result.nextRngState, 638022372);
    expect(result.rounds.map((r) => r.targetIndex).toSet(), {
      0,
      1,
      2,
      3,
      4,
      5,
      6,
    });
    var priorHp = state.hp;
    var index = 0;
    for (final round in result.rounds) {
      expect(round.targetIndex, index);
      expect(round.playerHp, priorHp - round.incoming[index]);
      expect(round.heroHp.take(index), everyElement(0));
      expect(
        round.heroHp.skip(index + 1),
        _heroes.skip(index + 1).map((h) => h.hp),
      );
      for (var i = 0; i < _heroes.length; i++) {
        if (i != index) expect(round.incoming[i], 0);
      }
      priorHp = round.playerHp;
      if (round.heroHp[index] == 0) index++;
    }
    final first = simulateArena(
      state,
      _heroes.sublist(0, 3),
      BattleTactic.balanced,
      melee: false,
      playerAttack: 12,
    );
    final rest = simulateArena(
      state.copyWith(hp: first.remainingHp, rngState: first.nextRngState),
      _heroes.sublist(3),
      BattleTactic.balanced,
      melee: false,
      playerAttack: 12,
    );
    expect(rest.remainingHp, result.remainingHp);
    expect(rest.nextRngState, result.nextRngState);
  });

  test('all surviving opponents counter together until knocked out', () {
    final state = _start(1);
    final result = _fight(state, melee: true);
    expect(result.won, isTrue);
    expect(result.remainingHp, 5);
    expect(result.nextRngState, 1882556969);
    expect(result.rounds.first.incoming, everyElement(isPositive));
    expect(result.rounds.first.heroHp.toSet().length, greaterThan(1));
    var previous = _heroes.map((hero) => hero.hp).toList();
    var hp = state.hp;
    for (final round in result.rounds) {
      expect(previous[round.targetIndex], isPositive);
      for (var i = 0; i < previous.length; i++) {
        if (previous[i] > 0) {
          expect(round.heroHp[i], lessThan(previous[i]));
        } else {
          expect(round.heroHp[i], 0);
        }
        expect(round.incoming[i] > 0, round.heroHp[i] > 0);
        hp -= round.incoming[i];
      }
      expect(round.playerHp, hp);
      previous = round.heroHp;
    }
    expect(result.rounds.last.heroHp, everyElement(0));
    expect(result.rounds.last.incoming, everyElement(0));
    final rush = _fight(state, melee: true, tactic: BattleTactic.aggressive);
    expect(rush.won, isTrue);
    expect(rush.rounds.length, lessThan(result.rounds.length));
  });

  for (final melee in [false, true]) {
    final name = melee ? 'melee' : 'duels';
    test('$name can be lost at full health and tactics change the result', () {
      final start = _start(3);
      final loss = _fight(start, melee: melee);
      expect(loss.won, isFalse);
      expect(loss.remainingHp, 0);
      expect(loss.rounds.last.heroHp, contains(isPositive));
      final guarded = _fight(
        start,
        melee: melee,
        tactic: BattleTactic.defensive,
      );
      expect(guarded.won, isTrue);
    });

    test('$name cannot award a win when time expires', () {
      final report = simulateArena(
        _start(1, maxHp: 1000),
        const [
          ArenaHero(id: 'hero', name: '英雄', hp: 1000, attack: 1),
          ArenaHero(id: 'next', name: '后手', hp: 10, attack: 1),
        ],
        BattleTactic.defensive,
        melee: melee,
        playerAttack: 1,
      );
      expect(report.won, isFalse);
      expect(report.rounds, hasLength(30));
      expect(report.remainingHp, isPositive);
      expect(report.rounds.last.heroHp.first, isPositive);
      if (!melee) expect(report.rounds.last.heroHp.last, 10);
    });

    test('$name stops at defeat, caps damage and permits a fresh attempt', () {
      final wounded = _start(3).copyWith(hp: 1);
      final loss = _fight(wounded, melee: melee);
      expect(loss.won, isFalse);
      expect(loss.rounds.single.playerHp, 0);
      expect(loss.rounds.single.incoming, [1, 0, 0, 0, 0, 0, 0]);
      expect(loss.nextRngState, isNot(wounded.rngState));
      final retry = _fight(
        wounded.copyWith(hp: wounded.maxHp, rngState: loss.nextRngState),
        melee: melee,
        tactic: BattleTactic.defensive,
      );
      expect(retry.won, isTrue);
      expect(wounded.hp, 1);
      expect(wounded.rngState, 3);
      expect(loss.remainingHp, 0);
    });

    test('$name produces immutable reports and reproducible replays', () {
      final state = _start(42);
      final before = state.toJson();
      final result = _fight(state, melee: melee);
      final replay = _fight(state, melee: melee);
      expect(result.nextRngState, replay.nextRngState);
      expect(
        result.rounds.map((r) => r.text),
        replay.rounds.map((r) => r.text),
      );
      expect(() => result.heroes.clear(), throwsUnsupportedError);
      expect(() => result.rounds.clear(), throwsUnsupportedError);
      expect(() => result.rounds.first.incoming[0] = 0, throwsUnsupportedError);
      expect(() => result.rounds.first.heroHp.clear(), throwsUnsupportedError);
      expect(state.toJson(), before);
    });
  }
}

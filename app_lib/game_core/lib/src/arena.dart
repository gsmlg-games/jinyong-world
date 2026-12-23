import 'dart:math' as math;

import 'combat.dart';
import 'content.dart';
import 'state.dart';

final class ArenaHero {
  const ArenaHero({
    required this.id,
    required this.name,
    required this.hp,
    required this.attack,
  });

  final String id;
  final String name;
  final int hp;
  final int attack;
}

/// Both arrays use the original roster order, including defeated opponents.
final class ArenaRound {
  ArenaRound._({
    required this.number,
    required this.playerHp,
    required this.targetIndex,
    required List<int> heroHp,
    required List<int> incoming,
    required this.text,
  }) : heroHp = List.unmodifiable(heroHp),
       incoming = List.unmodifiable(incoming);

  final int number;
  final int playerHp;
  final int targetIndex;
  final List<int> heroHp;
  final List<int> incoming;
  final String text;
}

final class ArenaReport {
  ArenaReport._({
    required this.melee,
    required this.tactic,
    required this.remainingHp,
    required this.nextRngState,
    required List<ArenaRound> rounds,
    required List<ArenaHero> heroes,
  }) : rounds = List.unmodifiable(rounds),
       heroes = List.unmodifiable(heroes);

  final bool melee;
  final BattleTactic tactic;
  final int remainingHp;
  final int nextRngState;
  final List<ArenaRound> rounds;
  final List<ArenaHero> heroes;

  bool get won =>
      remainingHp > 0 &&
      rounds.isNotEmpty &&
      rounds.last.heroHp.every((hp) => hp == 0);
}

/// The tournament links ordinary duels. The farewell fight instead gives
/// every surviving opponent a counterattack after each sweeping strike.
ArenaReport simulateArena(
  GameState state,
  List<ArenaHero> heroes,
  BattleTactic tactic, {
  required bool melee,
  required int playerAttack,
}) {
  if (heroes.isEmpty || heroes.any((hero) => hero.hp < 1 || hero.attack < 1)) {
    throw ArgumentError.value(heroes, 'heroes', 'Expected healthy opponents');
  }
  if (playerAttack < 1) throw RangeError.value(playerAttack, 'playerAttack');
  final heroHp = [for (final hero in heroes) hero.hp];
  final rounds = <ArenaRound>[];
  var hp = state.hp;
  var rng = state.rngState;
  if (!melee) {
    for (var i = 0; i < heroes.length && hp > 0; i++) {
      final hero = heroes[i];
      final duel = simulateBattle(
        state.copyWith(hp: hp, rngState: rng),
        Encounter(
          id: hero.id,
          name: hero.name,
          description: '武林大会',
          enemyHp: hero.hp,
          enemyAttack: hero.attack,
          playerAttack: playerAttack,
        ),
        tactic,
      );
      for (final round in duel.rounds) {
        heroHp[i] = round.enemyHp;
        rounds.add(
          ArenaRound._(
            number: rounds.length + 1,
            playerHp: round.playerHp,
            targetIndex: i,
            heroHp: heroHp,
            incoming: List.filled(heroes.length, 0)..[i] = round.enemyDamage,
            text: '第 ${i + 1} 擂 · ${hero.name}  ${round.text}',
          ),
        );
      }
      hp = duel.remainingHp;
      rng = duel.nextRngState;
      if (!duel.won) break;
    }
  } else {
    final (power, exposure) = switch (tactic) {
      BattleTactic.balanced => (0, 0),
      BattleTactic.aggressive => (4, 1),
      BattleTactic.defensive => (-2, -1),
    };
    int roll() {
      final draw = drawBattleRoll(rng, 5);
      rng = draw.nextState;
      return draw.value - 2;
    }

    // Break the strongest remaining defence first. Ties follow roster order.
    while (hp > 0 && rounds.length < 30) {
      final strongest = heroHp.reduce(math.max);
      if (strongest == 0) break;
      final target = heroHp.indexOf(strongest);
      final hit = math.max(1, playerAttack + power + roll());
      final sweep = math.max(1, (hit + 1) ~/ 3);
      var collateral = 0;
      for (var i = 0; i < heroes.length; i++) {
        final damage = math.min(heroHp[i], i == target ? hit : sweep);
        heroHp[i] -= damage;
        if (i != target) collateral += damage;
      }
      final incoming = List.filled(heroes.length, 0);
      final replies = <String>[];
      for (var i = 0; i < heroes.length && hp > 0; i++) {
        if (heroHp[i] == 0) continue;
        // Sharing the line of attack halves each fighter's force, rounded up.
        final force = heroes[i].attack + exposure + roll();
        incoming[i] = math.min(hp, math.max(1, (force + 1) ~/ 2));
        hp -= incoming[i];
        replies.add('${heroes[i].name} ${incoming[i]}');
      }
      final reply = replies.isEmpty ? '群雄收招。' : '反击伤害：${replies.join('、')}。';
      rounds.add(
        ArenaRound._(
          number: rounds.length + 1,
          playerHp: hp,
          targetIndex: target,
          heroHp: heroHp,
          incoming: incoming,
          text:
              '你直取${heroes[target].name}，造成 ${math.min(hit, strongest)} 点伤害。'
              '${collateral > 0 ? '余劲横扫，另伤 $collateral 点。' : ''}$reply',
        ),
      );
    }
  }
  return ArenaReport._(
    melee: melee,
    tactic: tactic,
    remainingHp: hp,
    nextRngState: rng,
    heroes: heroes,
    rounds: rounds,
  );
}

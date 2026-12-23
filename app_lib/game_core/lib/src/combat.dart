import 'content.dart';
import 'state.dart';

enum BattleTactic { balanced, aggressive, defensive }

String battleTacticLabel(BattleTactic tactic) => switch (tactic) {
  BattleTactic.balanced => '稳健应战',
  BattleTactic.aggressive => '全力强攻',
  BattleTactic.defensive => '守势消耗',
};

String battleTacticDescription(BattleTactic tactic) => switch (tactic) {
  BattleTactic.balanced => '攻守均衡，按正常节奏应对。',
  BattleTactic.aggressive => '提高出招威力，但承受更多反击伤害。',
  BattleTactic.defensive => '减轻受到的伤害，同时降低出招威力。',
};

final class BattleRound {
  const BattleRound({
    required this.number,
    required this.playerDamage,
    required this.enemyDamage,
    required this.playerHp,
    required this.enemyHp,
    required this.text,
  });

  final int number;
  final int playerDamage;
  final int enemyDamage;
  final int playerHp;
  final int enemyHp;
  final String text;

  Map<String, dynamic> toJson() => {
    'number': number,
    'playerDamage': playerDamage,
    'enemyDamage': enemyDamage,
    'playerHp': playerHp,
    'enemyHp': enemyHp,
    'text': text,
  };
}

final class BattleReport {
  BattleReport({
    required this.encounterId,
    required this.enemyName,
    required this.tactic,
    required this.won,
    required List<BattleRound> rounds,
    required this.remainingHp,
    required this.remainingEnemyHp,
    required this.nextRngState,
  }) : rounds = List.unmodifiable(rounds);

  final String encounterId;
  final String enemyName;
  final BattleTactic tactic;
  final bool won;
  final List<BattleRound> rounds;
  final int remainingHp;
  final int remainingEnemyHp;
  final int nextRngState;

  Map<String, dynamic> toJson() => {
    'encounterId': encounterId,
    'enemyName': enemyName,
    'tactic': tactic.name,
    'won': won,
    'rounds': rounds.map((round) => round.toJson()).toList(),
    'remainingHp': remainingHp,
    'remainingEnemyHp': remainingEnemyHp,
    'nextRngState': nextRngState,
  };
}

/// Park–Miller arithmetic stays below 2^53, including multiplication, so the
/// same explicit state produces the same draws on Dart VM and Dart JavaScript.
({int value, int nextState}) drawBattleRoll(int state, int range) {
  final next = (state * 48271) % rngModulus;
  return (value: next % range, nextState: next);
}

int _atLeastOne(int value) => value < 1 ? 1 : value;

/// Resolves rule state immediately. Playback duration and animation do not enter
/// this function. Defeat or round exhaustion leaves the story retryable.
BattleReport simulateBattle(
  GameState state,
  Encounter encounter,
  BattleTactic tactic,
) {
  var rng = state.rngState;
  var hp = state.hp;
  var enemyHp = encounter.enemyHp;
  final rounds = <BattleRound>[];
  final outgoingModifier = switch (tactic) {
    BattleTactic.balanced => 0,
    BattleTactic.aggressive => 4,
    BattleTactic.defensive => -2,
  };
  final incomingModifier = switch (tactic) {
    BattleTactic.balanced => 0,
    BattleTactic.aggressive => 3,
    BattleTactic.defensive => -3,
  };
  for (
    var number = 1;
    number <= encounter.maxRounds && hp > 0 && enemyHp > 0;
    number++
  ) {
    final playerDraw = drawBattleRoll(rng, 5);
    rng = playerDraw.nextState;
    final intendedPlayerDamage = _atLeastOne(
      encounter.playerAttack + outgoingModifier + playerDraw.value - 2,
    );
    final playerDamage = intendedPlayerDamage > enemyHp
        ? enemyHp
        : intendedPlayerDamage;
    enemyHp -= playerDamage;
    var enemyDamage = 0;
    if (enemyHp > 0) {
      final enemyDraw = drawBattleRoll(rng, 5);
      rng = enemyDraw.nextState;
      final intendedEnemyDamage = _atLeastOne(
        encounter.enemyAttack + incomingModifier + enemyDraw.value - 2,
      );
      enemyDamage = intendedEnemyDamage > hp ? hp : intendedEnemyDamage;
      hp -= enemyDamage;
    }
    final reply = enemyHp == 0
        ? '${encounter.name}收招认输。'
        : '${encounter.name}反击，你损失 $enemyDamage 点气血。';
    rounds.add(
      BattleRound(
        number: number,
        playerDamage: playerDamage,
        enemyDamage: enemyDamage,
        playerHp: hp,
        enemyHp: enemyHp,
        text:
            '第 $number 回合：你以${battleTacticLabel(tactic)}出招，'
            '造成 $playerDamage 点伤害。$reply',
      ),
    );
  }
  return BattleReport(
    encounterId: encounter.id,
    enemyName: encounter.name,
    tactic: tactic,
    won: enemyHp == 0 && hp > 0,
    rounds: rounds,
    remainingHp: hp,
    remainingEnemyHp: enemyHp,
    nextRngState: rng,
  );
}

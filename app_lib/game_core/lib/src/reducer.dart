import 'package:app_game_player/app_game_player.dart';

import 'combat.dart';
import 'content.dart';
import 'state.dart';

sealed class GameAction {
  const GameAction();
}

final class TravelTo extends GameAction {
  const TravelTo(this.locationId);

  final String locationId;
}

final class ChangeAppearance extends GameAction {
  const ChangeAppearance(this.player);

  final PlayerProfile player;
}

final class ChooseOption extends GameAction {
  const ChooseOption(
    this.eventId,
    this.choiceId, {
    this.tactic = BattleTactic.balanced,
  });

  final String eventId;
  final String choiceId;
  final BattleTactic tactic;
}

final class Transition {
  const Transition({
    required this.state,
    required this.accepted,
    required this.message,
    this.battle,
  });

  final GameState state;
  final bool accepted;
  final String message;
  final BattleReport? battle;
}

/// Validates and atomically applies one action. Invalid actions consume neither
/// turns nor random draws and preserve the original state instance.
Transition reduceGame(
  GameState state,
  GameAction action,
  WorldContent content,
) {
  Transition reject(String message) =>
      Transition(state: state, accepted: false, message: message);

  if (state.contentId != content.id ||
      state.contentVersion != content.version) {
    return reject('存档与当前内容版本不匹配。');
  }
  switch (action) {
    case ChangeAppearance(:final player):
      if (state.locationId != 'home') return reject('请回到家中更换装束。');
      if (player.name != state.player.name ||
          player.gender != state.player.gender ||
          player.origin != state.player.origin) {
        return reject('更换装束不能改变姓名、性别或出身。');
      }
      return Transition(
        state: state.copyWith(player: player),
        accepted: true,
        message: '装束已更换。',
      );
    case TravelTo(:final locationId):
      final location = content.locationById(locationId);
      if (location == null) return reject('未知地点。');
      final availability = locationAvailability(location, state);
      if (availability == Availability.hidden) return reject('尚未发现该地点。');
      if (availability != Availability.available) {
        return reject(location.lockedReason);
      }
      return Transition(
        state: state.copyWith(locationId: locationId, turn: state.turn + 1),
        accepted: true,
        message: '已到达${location.name}。',
      );
    case ChooseOption(:final eventId, :final choiceId, :final tactic):
      final event = content.eventById(eventId);
      if (event == null) return reject('未知事件。');
      if (eventAvailability(event, state) != Availability.available) {
        return reject('当前不能访问该事件，或事件已经完成。');
      }
      StoryChoice? choice;
      for (final candidate in event.choices) {
        if (candidate.id == choiceId) choice = candidate;
      }
      if (choice == null) return reject('未知选项。');
      if (!choiceAvailable(choice, state)) return reject('尚未满足该选项的条件。');

      BattleReport? battle;
      var next = state;
      final encounterId = choice.encounterId;
      if (encounterId != null) {
        if (state.hp <= 0) return reject('气血不足，请先返回村庄休整。');
        final encounter = content.encounterById(encounterId);
        if (encounter == null) return reject('战斗配置缺失。');
        battle = simulateBattle(state, encounter, tactic);
        next = next.copyWith(
          hp: battle.remainingHp,
          rngState: battle.nextRngState,
        );
      }
      final succeeded = battle == null || battle.won;
      final effects = succeeded ? choice.effects : choice.onDefeat;
      final healedHp = next.hp + effects.heal;
      final completed = {...next.completedEvents};
      if (succeeded && !event.repeatable) completed.add(event.id);
      next = next.copyWith(
        hp: healedHp > next.maxHp ? next.maxHp : healedHp,
        turn: state.turn + 1,
        facts: {...next.facts, ...effects.setFacts},
        books: {...next.books, ...effects.grantBooks},
        completedEvents: completed,
      );
      return Transition(
        state: next,
        accepted: true,
        message: effects.message.isNotEmpty
            ? effects.message
            : (succeeded ? '事情有了新的进展。' : '暂时失利，可以休整后再来。'),
        battle: battle,
      );
  }
}

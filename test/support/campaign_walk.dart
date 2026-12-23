import 'package:app_game_core/app_game_core.dart';

/// Walk the published data by public actions, including the trip to each
/// location. This never inserts books, flags or completed events into a state.
GameState act(WorldContent world, GameState state, GameAction action) {
  final result = reduceGame(state, action, world);
  if (!result.accepted) throw StateError(result.message);
  return result.state;
}

GameState visit(
  WorldContent world,
  GameState state,
  StoryEvent event,
  String option, {
  BattleTactic tactic = BattleTactic.defensive,
}) {
  final there = state.locationId == event.locationId
      ? state
      : act(world, state, TravelTo(event.locationId));
  return act(world, there, ChooseOption(event.id, option, tactic: tactic));
}

GameState afterPrologue(WorldContent world, {bool help = true}) {
  var state = GameState.initial(world);
  for (final option in [
    'listen',
    help ? 'help' : 'threaten',
    'challenge',
    'continue',
  ]) {
    state = visit(world, state, nextPrologueEvent(world, state)!, option);
  }
  return state;
}

GameState collect(WorldContent world, GameState state, StoryLine story) {
  final started = visit(world, state, story.opening, 'a');
  return visit(world, started, story.chosenRoute(started)!, 'finish');
}

GameState collected(WorldContent world, int count) {
  var state = afterPrologue(world);
  for (final story in world.campaign!.stories.take(count)) {
    state = collect(world, state, story);
  }
  return state;
}

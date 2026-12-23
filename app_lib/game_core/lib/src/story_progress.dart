part of 'state.dart';

/// The route ID doubles as the private fact set by its opening choice.
/// The public resolution, event record and reward are committed together.
extension StoryProgress on StoryLine {
  StoryEvent? chosenRoute(GameState state) {
    for (final route in routes) {
      if (state.facts.contains(route.id)) return route;
    }
    return null;
  }

  bool completed(GameState state) =>
      state.books.contains(bookId) &&
      state.facts.contains(resolvedFact) &&
      state.completedEvents.contains(id) &&
      state.completedEvents.contains(chosenRoute(state)?.id);

  bool usedBond(GameState state) => state.facts.contains(bondFact);

  StoryEvent? nextEvent(GameState state) {
    if (completed(state) || !state.facts.contains('shrine_visited')) {
      return null;
    }
    return chosenRoute(state) ?? opening;
  }
}

extension CampaignProgress on Campaign {
  int completedBooks(GameState state) =>
      stories.where((story) => story.completed(state)).length;

  /// Both books have the same keeper. A prior encounter is remembered across
  /// locations without copying that character into either story's private state.
  int bondsWith(String keeperId, GameState state) =>
      stories.where((s) => s.keeperId == keeperId && s.completed(state)).length;

  FinaleStage? stageOf(GameState state) {
    if (!state.facts.contains('shrine_visited') ||
        !stories.every((line) => line.completed(state))) {
      return null;
    }
    for (final milestone in finaleMilestones.entries) {
      if (!state.facts.contains(milestone.value)) return milestone.key;
    }
    return FinaleStage.ending;
  }
}

/// The graph can guide players through the original prologue without treating
/// its scroll fragment as one of the fourteen canonical books.
StoryEvent? nextPrologueEvent(WorldContent content, GameState state) {
  final facts = state.facts;
  if (facts.contains('shrine_visited')) return null;
  if (!facts.contains('rumor_heard')) return content.eventById('village_rumor');
  if (!facts.contains('valley_known')) {
    return content.eventById('inn_information');
  }
  if (!facts.contains('guard_defeated')) {
    return content.eventById(state.hp == 0 ? 'village_rest' : 'valley_guard');
  }
  return content.eventById(
    facts.contains('helped_innkeeper') ? 'shrine_helped' : 'shrine_threatened',
  );
}

void _validateCampaignSave(
  GameState state,
  Campaign campaign, {
  required bool legacy,
}) {
  // The old prologue already committed its facts, scroll and event IDs
  // together. A lone shrine flag must not unlock every volume on restore.
  final fact = state.facts.contains;
  final event = state.completedEvents.contains;
  final visited = fact('shrine_visited');
  final helped = fact('helped_innkeeper');
  final threatened = fact('threatened_innkeeper');
  if (fact('rumor_heard') != event('village_rumor') ||
      fact('valley_known') != event('inn_information') ||
      fact('valley_known') != (helped || threatened) ||
      (helped && threatened) ||
      (fact('valley_known') && !fact('rumor_heard')) ||
      fact('guard_defeated') != event('valley_guard') ||
      fact('guard_defeated') != state.books.contains('prototype_scroll') ||
      (fact('guard_defeated') && !fact('valley_known')) ||
      (visited && !fact('guard_defeated')) ||
      event('shrine_helped') != (visited && helped) ||
      event('shrine_threatened') != (visited && threatened)) {
    throw const FormatException('序章进度与残卷、事件记录不一致');
  }
  for (final story in campaign.stories) {
    final started = state.completedEvents.contains(story.id);
    final selected = story.routes.where((r) => state.facts.contains(r.id));
    final finished = story.routes.where(
      (r) => state.completedEvents.contains(r.id),
    );
    final resolved = state.facts.contains(story.resolvedFact);
    if (story.usedBond(state)) {
      final partner = campaign.partnerOf(story);
      if (!resolved ||
          story.chosenRoute(state)?.choices.first.encounterId == null ||
          !partner.completed(state) ||
          partner.usedBond(state)) {
        throw FormatException('免战记录与守卷人结缘进度不一致：${story.title}');
      }
    }
    if ((started && (legacy || !visited)) ||
        selected.length != (started ? 1 : 0) ||
        finished.length != (resolved ? 1 : 0) ||
        state.books.contains(story.bookId) != resolved ||
        (resolved && !story.completed(state))) {
      throw FormatException('故事进度与已获天书不一致：${story.title}');
    }
  }
  final stage = campaign.stageOf(state);
  if (stage != null &&
      (state.hp == 0 ||
          ((stage == FinaleStage.tournament || stage == FinaleStage.showdown) &&
              state.hp != state.maxHp))) {
    throw const FormatException('终章气血与当前进度不一致');
  }
  var previous = stage != null;
  for (final flag in finaleMilestones.values) {
    final done = state.facts.contains(flag);
    if (done && !previous) throw FormatException('终章顺序无效：$flag');
    previous = done;
  }
}

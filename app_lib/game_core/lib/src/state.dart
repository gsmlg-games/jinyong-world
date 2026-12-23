import 'package:app_game_player/app_game_player.dart';

import 'content.dart';

part 'story_progress.dart';

const saveSchemaVersion = 1;
const rngModulus = 2147483647;

/// Rule state only. Screen selection and battle playback are presentation state.
final class GameState {
  GameState({
    required this.contentId,
    required this.contentVersion,
    required this.locationId,
    required this.hp,
    required this.maxHp,
    required this.rngState,
    PlayerProfile? player,
    this.turn = 0,
    Set<String> facts = const {},
    Set<String> completedEvents = const {},
    Set<String> books = const {},
    Map<String, int> campaignVersions = const {},
  }) : player = player ?? PlayerProfile(),
       campaignVersions = Map.unmodifiable(campaignVersions),
       facts = Set.unmodifiable(facts),
       completedEvents = Set.unmodifiable(completedEvents),
       books = Set.unmodifiable(books);

  factory GameState.initial(
    WorldContent content, {
    int seed = 20261211,
    PlayerProfile? player,
  }) {
    if (seed < 1 || seed >= rngModulus) {
      throw RangeError.range(seed, 1, rngModulus - 1, 'seed');
    }
    return GameState(
      contentId: content.id,
      contentVersion: content.version,
      campaignVersions: content.campaign?.versions ?? const {},
      locationId: content.startLocationId,
      hp: content.initialHp,
      maxHp: content.initialHp,
      rngState: seed,
      player: player,
    );
  }

  factory GameState.fromJson(
    Map<String, dynamic> json, {
    required WorldContent content,
  }) {
    if (json['schemaVersion'] != saveSchemaVersion ||
        json['contentId'] != content.id ||
        json['contentVersion'] != content.version) {
      throw const FormatException(
        'Save schema or content version is incompatible',
      );
    }
    final locationId = json['locationId'];
    final hp = json['hp'];
    final maxHp = json['maxHp'];
    final rngState = json['rngState'];
    final turn = json['turn'];
    if (locationId is! String || content.locationById(locationId) == null) {
      throw const FormatException('Save references an unknown location');
    }
    if (hp is! int ||
        maxHp is! int ||
        maxHp != content.initialHp ||
        hp < 0 ||
        hp > maxHp ||
        rngState is! int ||
        rngState < 1 ||
        rngState >= rngModulus ||
        turn is! int ||
        turn < 0 ||
        turn > 9007199254740991) {
      throw const FormatException('Save contains invalid rule state');
    }
    Set<String> readSet(String key, Set<String> allowed) {
      final value = json[key];
      if (value is! List || value.any((item) => item is! String)) {
        throw FormatException('Save $key must be a string array');
      }
      final values = Set<String>.from(value);
      if (values.length != value.length || !allowed.containsAll(values)) {
        throw FormatException('Save $key contains duplicate or unknown IDs');
      }
      return values;
    }

    PlayerProfile? player;
    if (json.containsKey('player')) {
      final value = json['player'];
      if (value is! Map<String, dynamic>) {
        throw const FormatException('主角资料格式无效');
      }
      player = PlayerProfile.fromJson(value);
    }
    final versions = content.campaign?.versions ?? const <String, int>{};
    if (json.containsKey('campaignVersions')) {
      final saved = json['campaignVersions'];
      if (saved is! Map<String, dynamic> ||
          saved.length != versions.length ||
          versions.entries.any(
            (item) => saved[item.key] is! int || saved[item.key] != item.value,
          )) {
        throw const FormatException('天书故事、人物或终章版本与存档不兼容');
      }
    }
    final state = GameState(
      contentId: content.id,
      contentVersion: content.version,
      campaignVersions: versions,
      locationId: locationId,
      hp: hp,
      maxHp: maxHp,
      rngState: rngState,
      turn: turn,
      player: player,
      facts: readSet('facts', content.declaredFacts),
      completedEvents: readSet(
        'completedEvents',
        content.events
            .where((event) => !event.repeatable)
            .map((e) => e.id)
            .toSet(),
      ),
      books: readSet('books', content.bookTitles.keys.toSet()),
    );
    final location = content.locationById(locationId)!;
    if (!state.facts.containsAll(location.discoverFacts) ||
        !state.facts.containsAll(location.requireFacts)) {
      throw const FormatException(
        'Save location requirements are not satisfied',
      );
    }
    if (content.campaign case final campaign?) {
      _validateCampaignSave(
        state,
        campaign,
        legacy: !json.containsKey('campaignVersions'),
      );
    }
    return state;
  }

  final String contentId;
  final int contentVersion;
  final String locationId;
  final int hp;
  final int maxHp;
  final int rngState;
  final int turn;
  final PlayerProfile player;
  final Set<String> facts;
  final Set<String> completedEvents;
  final Set<String> books;
  final Map<String, int> campaignVersions;

  GameState copyWith({
    PlayerProfile? player,
    String? locationId,
    int? hp,
    int? rngState,
    int? turn,
    Set<String>? facts,
    Set<String>? completedEvents,
    Set<String>? books,
  }) => GameState(
    contentId: contentId,
    contentVersion: contentVersion,
    campaignVersions: campaignVersions,
    locationId: locationId ?? this.locationId,
    hp: hp ?? this.hp,
    maxHp: maxHp,
    rngState: rngState ?? this.rngState,
    turn: turn ?? this.turn,
    player: player ?? this.player,
    facts: facts ?? this.facts,
    completedEvents: completedEvents ?? this.completedEvents,
    books: books ?? this.books,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': saveSchemaVersion,
    'contentId': contentId,
    'contentVersion': contentVersion,
    if (campaignVersions.isNotEmpty) 'campaignVersions': campaignVersions,
    'locationId': locationId,
    'hp': hp,
    'maxHp': maxHp,
    'rngState': rngState,
    'turn': turn,
    'player': player.toJson(),
    'facts': facts.toList()..sort(),
    'completedEvents': completedEvents.toList()..sort(),
    'books': books.toList()..sort(),
  };
}

enum Availability { hidden, locked, available, completed }

Availability locationAvailability(Location location, GameState state) {
  if (!state.facts.containsAll(location.discoverFacts)) {
    return Availability.hidden;
  }
  return state.facts.containsAll(location.requireFacts)
      ? Availability.available
      : Availability.locked;
}

Availability eventAvailability(StoryEvent event, GameState state) {
  if (event.locationId != state.locationId ||
      !state.facts.containsAll(event.discoverFacts)) {
    return Availability.hidden;
  }
  if (!event.repeatable && state.completedEvents.contains(event.id)) {
    return Availability.completed;
  }
  return state.facts.containsAll(event.requireFacts)
      ? Availability.available
      : Availability.locked;
}

List<StoryEvent> eventsAtLocation(WorldContent content, GameState state) =>
    List.unmodifiable(
      content.events.where((event) {
        final availability = eventAvailability(event, state);
        return availability == Availability.available ||
            availability == Availability.locked;
      }),
    );

bool choiceAvailable(StoryChoice choice, GameState state) =>
    state.facts.containsAll(choice.requireFacts);

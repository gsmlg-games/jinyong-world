import 'arena.dart';

part 'storyline.dart';

/// An immutable, validated content pack. All runtime content is declarative.
final class WorldContent {
  WorldContent({
    required this.id,
    required this.version,
    required this.title,
    required this.startLocationId,
    required this.initialHp,
    required Set<String> declaredFacts,
    required Map<String, String> bookTitles,
    required List<Location> locations,
    required List<StoryEvent> events,
    required List<Encounter> encounters,
    this.campaign,
  }) : declaredFacts = Set.unmodifiable(declaredFacts),
       bookTitles = Map.unmodifiable(bookTitles),
       locations = List.unmodifiable(locations),
       events = List.unmodifiable(events),
       encounters = List.unmodifiable(encounters);

  factory WorldContent.fromJson(Map<String, dynamic> json) {
    _checkFields(json, {
      'id',
      'version',
      'title',
      'startLocationId',
      'initialHp',
      'facts',
      'books',
      'locations',
      'events',
      'encounters',
    }, 'WorldContent');
    final books = <String, String>{};
    for (final item in _list(json, 'books')) {
      final book = _object(item, 'book');
      _checkFields(book, {'id', 'title'}, 'book');
      final id = _string(book, 'id');
      if (books.containsKey(id)) {
        throw FormatException('Duplicate book ID: $id');
      }
      books[id] = _string(book, 'title');
    }
    final rawFacts = _strings(json, 'facts');
    if (rawFacts.toSet().length != rawFacts.length) {
      throw const FormatException('Duplicate declared fact ID');
    }
    final content = WorldContent(
      id: _string(json, 'id'),
      version: _integer(json, 'version'),
      title: _string(json, 'title'),
      startLocationId: _string(json, 'startLocationId'),
      initialHp: _integer(json, 'initialHp'),
      declaredFacts: rawFacts.toSet(),
      bookTitles: books,
      locations: _list(
        json,
        'locations',
      ).map((value) => Location.fromJson(_object(value, 'location'))).toList(),
      events: _list(
        json,
        'events',
      ).map((value) => StoryEvent.fromJson(_object(value, 'event'))).toList(),
      encounters: _list(json, 'encounters')
          .map((value) => Encounter.fromJson(_object(value, 'encounter')))
          .toList(),
    );
    final errors = validateContent(content);
    if (errors.isNotEmpty) {
      throw FormatException(errors.join('\n'));
    }
    return content;
  }

  final String id;
  final int version;
  final String title;
  final String startLocationId;
  final int initialHp;
  final Set<String> declaredFacts;
  final Map<String, String> bookTitles;
  final List<Location> locations;
  final List<StoryEvent> events;
  final List<Encounter> encounters;
  final Campaign? campaign;

  Location? locationById(String id) {
    for (final location in locations) {
      if (location.id == id) return location;
    }
    return null;
  }

  StoryEvent? eventById(String id) {
    for (final event in events) {
      if (event.id == id) return event;
    }
    return null;
  }

  Encounter? encounterById(String id) {
    for (final encounter in encounters) {
      if (encounter.id == id) return encounter;
    }
    return null;
  }
}

final class Location {
  Location({
    required this.id,
    required this.name,
    required this.description,
    required this.x,
    required this.y,
    Set<String> discoverFacts = const {},
    Set<String> requireFacts = const {},
    this.lockedReason = '尚未满足访问条件。',
  }) : discoverFacts = Set.unmodifiable(discoverFacts),
       requireFacts = Set.unmodifiable(requireFacts);

  factory Location.fromJson(Map<String, dynamic> json) {
    _checkFields(json, {
      'id',
      'name',
      'description',
      'x',
      'y',
      'discoverFacts',
      'requireFacts',
      'lockedReason',
    }, 'Location');
    return Location(
      id: _string(json, 'id'),
      name: _string(json, 'name'),
      description: _string(json, 'description'),
      x: _number(json, 'x'),
      y: _number(json, 'y'),
      discoverFacts: _strings(json, 'discoverFacts').toSet(),
      requireFacts: _strings(json, 'requireFacts').toSet(),
      lockedReason: _optionalString(json, 'lockedReason') ?? '尚未满足访问条件。',
    );
  }

  final String id;
  final String name;
  final String description;
  final double x;
  final double y;
  final Set<String> discoverFacts;
  final Set<String> requireFacts;
  final String lockedReason;
}

final class StoryEvent {
  StoryEvent({
    required this.id,
    required this.locationId,
    required this.title,
    required this.text,
    required List<StoryChoice> choices,
    Set<String> discoverFacts = const {},
    Set<String> requireFacts = const {},
    this.repeatable = false,
    this.lockedReason = '尚未满足事件条件。',
  }) : choices = List.unmodifiable(choices),
       discoverFacts = Set.unmodifiable(discoverFacts),
       requireFacts = Set.unmodifiable(requireFacts);

  factory StoryEvent.fromJson(Map<String, dynamic> json) {
    _checkFields(json, {
      'id',
      'locationId',
      'title',
      'text',
      'choices',
      'discoverFacts',
      'requireFacts',
      'repeatable',
      'lockedReason',
    }, 'StoryEvent');
    return StoryEvent(
      id: _string(json, 'id'),
      locationId: _string(json, 'locationId'),
      title: _string(json, 'title'),
      text: _string(json, 'text'),
      choices: _list(
        json,
        'choices',
      ).map((value) => StoryChoice.fromJson(_object(value, 'choice'))).toList(),
      discoverFacts: _strings(json, 'discoverFacts').toSet(),
      requireFacts: _strings(json, 'requireFacts').toSet(),
      repeatable: _boolean(json, 'repeatable', fallback: false),
      lockedReason: _optionalString(json, 'lockedReason') ?? '尚未满足事件条件。',
    );
  }

  final String id;
  final String locationId;
  final String title;
  final String text;
  final List<StoryChoice> choices;
  final Set<String> discoverFacts;
  final Set<String> requireFacts;
  final bool repeatable;
  final String lockedReason;
}

final class StoryChoice {
  StoryChoice({
    required this.id,
    required this.text,
    required this.effects,
    required this.onDefeat,
    this.encounterId,
    Set<String> requireFacts = const {},
  }) : requireFacts = Set.unmodifiable(requireFacts);

  factory StoryChoice.fromJson(Map<String, dynamic> json) {
    _checkFields(json, {
      'id',
      'text',
      'effects',
      'onDefeat',
      'encounterId',
      'requireFacts',
    }, 'StoryChoice');
    return StoryChoice(
      id: _string(json, 'id'),
      text: _string(json, 'text'),
      effects: ChoiceEffects.fromJson(
        _object(json['effects'] ?? <String, dynamic>{}, 'effects'),
      ),
      onDefeat: ChoiceEffects.fromJson(
        _object(json['onDefeat'] ?? <String, dynamic>{}, 'onDefeat'),
      ),
      encounterId: _optionalString(json, 'encounterId'),
      requireFacts: _strings(json, 'requireFacts').toSet(),
    );
  }

  final String id;
  final String text;
  final String? encounterId;
  final Set<String> requireFacts;
  final ChoiceEffects effects;
  final ChoiceEffects onDefeat;
}

final class ChoiceEffects {
  ChoiceEffects({
    Set<String> setFacts = const {},
    Set<String> grantBooks = const {},
    this.heal = 0,
    this.message = '',
  }) : setFacts = Set.unmodifiable(setFacts),
       grantBooks = Set.unmodifiable(grantBooks);

  factory ChoiceEffects.fromJson(Map<String, dynamic> json) {
    _checkFields(json, {
      'setFacts',
      'grantBooks',
      'heal',
      'message',
    }, 'ChoiceEffects');
    return ChoiceEffects(
      setFacts: _strings(json, 'setFacts').toSet(),
      grantBooks: _strings(json, 'grantBooks').toSet(),
      heal: _integer(json, 'heal', fallback: 0),
      message: _optionalString(json, 'message') ?? '',
    );
  }

  final Set<String> setFacts;
  final Set<String> grantBooks;
  final int heal;
  final String message;
}

final class Encounter {
  const Encounter({
    required this.id,
    required this.name,
    required this.description,
    required this.enemyHp,
    required this.enemyAttack,
    required this.playerAttack,
    this.maxRounds = 30,
  });

  factory Encounter.fromJson(Map<String, dynamic> json) {
    _checkFields(json, {
      'id',
      'name',
      'description',
      'enemyHp',
      'enemyAttack',
      'playerAttack',
      'maxRounds',
    }, 'Encounter');
    return Encounter(
      id: _string(json, 'id'),
      name: _string(json, 'name'),
      description: _string(json, 'description'),
      enemyHp: _integer(json, 'enemyHp'),
      enemyAttack: _integer(json, 'enemyAttack'),
      playerAttack: _integer(json, 'playerAttack'),
      maxRounds: _integer(json, 'maxRounds', fallback: 30),
    );
  }

  final String id;
  final String name;
  final String description;
  final int enemyHp;
  final int enemyAttack;
  final int playerAttack;
  final int maxRounds;
}

/// Validates references and vocabulary, not every possible world-state path.
List<String> validateContent(WorldContent content) {
  final errors = <String>[];
  final locationIds = <String>{};
  final eventIds = <String>{};
  final encounterIds = <String>{};
  void checkFacts(Iterable<String> facts, String owner) {
    for (final fact in facts) {
      if (!content.declaredFacts.contains(fact)) {
        errors.add('$owner references undeclared fact: $fact');
      }
    }
  }

  if (content.id.isEmpty || content.version < 1) {
    errors.add('Content ID and positive version are required');
  }
  if (content.initialHp < 1 || content.initialHp > 1000000) {
    errors.add('initialHp must be between 1 and 1000000');
  }
  for (final location in content.locations) {
    if (!locationIds.add(location.id)) {
      errors.add('Duplicate location ID: ${location.id}');
    }
    if (!location.x.isFinite ||
        !location.y.isFinite ||
        location.x < 0 ||
        location.x > 1 ||
        location.y < 0 ||
        location.y > 1) {
      errors.add('${location.id} has invalid normalized map coordinates');
    }
    checkFacts(location.discoverFacts, location.id);
    checkFacts(location.requireFacts, location.id);
  }
  if (!locationIds.contains(content.startLocationId)) {
    errors.add('Unknown start location: ${content.startLocationId}');
  } else {
    final start = content.locationById(content.startLocationId)!;
    if (start.discoverFacts.isNotEmpty || start.requireFacts.isNotEmpty) {
      errors.add('Start location must be available without facts');
    }
  }
  for (final encounter in content.encounters) {
    if (!encounterIds.add(encounter.id)) {
      errors.add('Duplicate encounter ID: ${encounter.id}');
    }
    if (encounter.enemyHp < 1 ||
        encounter.enemyHp > 1000000 ||
        encounter.enemyAttack < 1 ||
        encounter.enemyAttack > 1000000 ||
        encounter.playerAttack < 1 ||
        encounter.playerAttack > 1000000 ||
        encounter.maxRounds < 1 ||
        encounter.maxRounds > 1000) {
      errors.add('${encounter.id} has invalid battle bounds');
    }
  }
  for (final event in content.events) {
    if (!eventIds.add(event.id)) {
      errors.add('Duplicate event ID: ${event.id}');
    }
    if (!locationIds.contains(event.locationId)) {
      errors.add(
        '${event.id} references unknown location: ${event.locationId}',
      );
    }
    if (event.choices.isEmpty) {
      errors.add('${event.id} must have at least one choice');
    }
    checkFacts(event.discoverFacts, event.id);
    checkFacts(event.requireFacts, event.id);
    final choiceIds = <String>{};
    for (final choice in event.choices) {
      final owner = '${event.id}/${choice.id}';
      if (!choiceIds.add(choice.id)) {
        errors.add('Duplicate choice ID: $owner');
      }
      checkFacts(choice.requireFacts, owner);
      if (choice.encounterId != null &&
          !encounterIds.contains(choice.encounterId)) {
        errors.add(
          '$owner references unknown encounter: ${choice.encounterId}',
        );
      }
      for (final effects in [choice.effects, choice.onDefeat]) {
        checkFacts(effects.setFacts, owner);
        if (effects.heal < 0 || effects.heal > 1000000) {
          errors.add('$owner has an invalid healing amount');
        }
        for (final book in effects.grantBooks) {
          if (!content.bookTitles.containsKey(book)) {
            errors.add('$owner references unknown book: $book');
          }
        }
      }
    }
  }
  return List.unmodifiable(errors);
}

Map<String, dynamic> _object(Object? value, String label) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('$label must be an object');
  }
  return value;
}

List<dynamic> _list(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) throw FormatException('$key must be an array');
  return value;
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$key must be a non-empty string');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('$key must be a string');
  return value;
}

List<String> _strings(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return const [];
  if (value is! List || value.any((item) => item is! String || item.isEmpty)) {
    throw FormatException('$key must be an array of non-empty strings');
  }
  return List<String>.from(value);
}

int _integer(Map<String, dynamic> json, String key, {int? fallback}) {
  final value = json[key];
  if (value == null && fallback != null) return fallback;
  if (value is! int) throw FormatException('$key must be an integer');
  return value;
}

double _number(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num) throw FormatException('$key must be a number');
  return value.toDouble();
}

bool _boolean(Map<String, dynamic> json, String key, {required bool fallback}) {
  final value = json[key];
  if (value == null) return fallback;
  if (value is! bool) throw FormatException('$key must be a boolean');
  return value;
}

void _checkFields(Map<String, dynamic> json, Set<String> allowed, String type) {
  final unknown = json.keys.where((key) => !allowed.contains(key)).toList();
  if (unknown.isNotEmpty) {
    final id = json['id'] ?? '(no ID)';
    throw FormatException(
      '$type $id has unknown fields: ${unknown.join(', ')}',
    );
  }
}

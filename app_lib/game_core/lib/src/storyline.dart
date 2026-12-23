part of 'content.dart';

/// An overview and its playable events share the same immutable definitions.
final class StoryLine {
  StoryLine._({
    required this.id,
    required this.bookId,
    required this.title,
    required this.keeperId,
    required this.keeperName,
    required this.partnerId,
    required this.opening,
    required List<StoryEvent> routes,
  }) : routes = List.unmodifiable(routes);

  final String id;
  final String bookId;
  final String title;
  final String keeperId;
  final String keeperName;
  final String partnerId;
  final StoryEvent opening;
  final List<StoryEvent> routes;

  String get resolvedFact => '$id.resolved';
  String get bondFact => '$id.bond';
}

enum FinaleStage { tournament, departure, showdown, ending }

typedef FinaleSceneText = ({String title, String text, String action});

final class Campaign {
  Campaign._({
    required List<StoryLine> stories,
    required Map<String, int> versions,
    required List<ArenaHero> heroes,
    required this.duelAttack,
    required this.meleeAttack,
    required Map<FinaleStage, FinaleSceneText> scenes,
  }) : stories = List.unmodifiable(stories),
       versions = Map.unmodifiable(versions),
       heroes = List.unmodifiable(heroes),
       scenes = Map.unmodifiable(scenes);

  final List<StoryLine> stories;
  final Map<String, int> versions;
  final List<ArenaHero> heroes;
  final int duelAttack;
  final int meleeAttack;
  final Map<FinaleStage, FinaleSceneText> scenes;

  StoryLine? storyForEvent(String eventId) {
    for (final story in stories) {
      if (story.id == eventId || story.routes.any((r) => r.id == eventId)) {
        return story;
      }
    }
    return null;
  }

  StoryLine partnerOf(StoryLine story) =>
      stories.firstWhere((s) => s.id == story.partnerId);
}

typedef StorySource = ({
  String id,
  Map<String, dynamic> manifest,
  Map<String, dynamic> chapter,
});

const finaleMilestones = {
  FinaleStage.tournament: 'finale.champion',
  FinaleStage.departure: 'finale.departed',
  FinaleStage.showdown: 'finale.victory',
};

int _positive(Map<String, dynamic> json, String key, {int max = 1000000}) {
  final value = _integer(json, key);
  if (value < 1 || value > max) {
    throw FormatException('$key must be between 1 and $max');
  }
  return value;
}

void _exactIds(
  Map<String, dynamic> manifest,
  String key,
  Set<String> expected,
) {
  final ids = _strings(manifest, key);
  if (ids.length != expected.length || !ids.toSet().containsAll(expected)) {
    throw FormatException(
      '$key must match the chapter: ${expected.join(', ')}',
    );
  }
}

/// Loads a chapter as ordinary location-bound events. Only the partner's
/// *public* resolution can give an extra choice; either order is playable.
StoryLine _chapter(
  StorySource source,
  String catalogId,
  Map<String, String> characters,
  Map<String, int> versions,
  List<Encounter> encounters,
  Map<String, dynamic> sparring,
) {
  final (:id, :manifest, :chapter) = source;
  final book = _object(manifest['book'], 'book');
  final bookId = _string(book, 'id');
  final title = _string(book, 'title');
  if (!RegExp(r'^story\.[a-z][a-z0-9_]*$').hasMatch(id) ||
      _string(manifest, 'id') != id ||
      _integer(manifest, 'schemaVersion') != 1 ||
      _string(chapter, 'storyId') != id ||
      bookId != 'book.${id.substring(6)}' ||
      _string(manifest, 'characterCatalogId') != catalogId) {
    throw const FormatException('Story, book or catalog identity mismatch');
  }
  _checkFields(chapter, {
    'storyId',
    'version',
    'keeperId',
    'locationId',
    'title',
    'text',
    'branches',
  }, 'chapter');
  versions[id] = _positive(manifest, 'contentVersion');
  versions['$id.chapter'] = _positive(chapter, 'version');
  final keeperId = _string(chapter, 'keeperId');
  final name = characters[keeperId];
  final refs = _strings(manifest, 'characterIds');
  if (name == null ||
      !refs.contains(keeperId) ||
      !refs.contains('character.player') ||
      refs.any((ref) => !characters.containsKey(ref))) {
    throw FormatException('Invalid character reference or keeperId: $keeperId');
  }
  _exactIds(manifest, 'publicFacts', {'$id.resolved'});
  final partners = _strings(manifest, 'requiredPublicFacts');
  if (partners.length != 1 || !partners.single.endsWith('.resolved')) {
    throw const FormatException('Expected one public partner resolution');
  }
  final partner = partners.single;
  final partnerId = partner.substring(0, partner.length - '.resolved'.length);
  final locationId = _string(chapter, 'locationId');
  final locations = {'location.$locationId'};
  final branches = _list(chapter, 'branches');
  if (branches.length != 2) {
    throw const FormatException('Two branches are required');
  }

  final options = <StoryChoice>[];
  final routes = <StoryEvent>[];
  String render(String value) => value.replaceAll('{keeper}', name);
  for (final (index, raw) in branches.indexed) {
    final branch = _object(raw, 'branches[$index]');
    _checkFields(branch, {
      'id',
      'label',
      'clue',
      'locationId',
      'title',
      'text',
      'action',
      'duel',
      'outcome',
    }, 'branch');
    final branchId = _string(branch, 'id');
    if (branchId != ['a', 'b'][index] || branch['duel'] is! bool) {
      throw FormatException('Invalid branches[$index].id or duel');
    }
    final routeId = '$id.$branchId';
    final destination = _string(branch, 'locationId');
    locations.add('location.$destination');
    options.add(
      StoryChoice(
        id: branchId,
        text: render(_string(branch, 'label')),
        effects: ChoiceEffects(
          setFacts: {routeId},
          message: render(_string(branch, 'clue')),
        ),
        onDefeat: ChoiceEffects(),
      ),
    );
    final duel = branch['duel'] == true;
    if (duel) {
      encounters.add(
        Encounter(
          id: routeId,
          name: name,
          description: '与$name切磋，落败后可以再来。',
          enemyHp: _positive(sparring, 'enemyHp'),
          enemyAttack: _positive(sparring, 'enemyAttack'),
          playerAttack: _positive(sparring, 'playerAttack'),
        ),
      );
    }
    final reward = ChoiceEffects(
      setFacts: {'$id.resolved'},
      grantBooks: {bookId},
      message: '${render(_string(branch, 'outcome'))} 获得《$title》。',
    );
    routes.add(
      StoryEvent(
        id: routeId,
        locationId: destination,
        title: render(_string(branch, 'title')),
        text: render(_string(branch, 'text')),
        discoverFacts: {routeId, 'shrine_visited'},
        choices: [
          StoryChoice(
            id: 'finish',
            text: render(_string(branch, 'action')),
            encounterId: duel ? routeId : null,
            effects: reward,
            onDefeat: ChoiceEffects(message: '$name收势相让。回村休息后，可再来切磋。'),
          ),
          if (duel)
            StoryChoice(
              id: 'bond',
              text: '凭旧识免去切磋',
              requireFacts: {partner},
              effects: ChoiceEffects(
                setFacts: {...reward.setFacts, '$id.bond'},
                grantBooks: reward.grantBooks,
                message: reward.message,
              ),
              onDefeat: ChoiceEffects(),
            ),
        ],
      ),
    );
  }
  if (locations.length != 3 ||
      locations.contains('location.home') ||
      routes.every((route) => route.choices.first.encounterId != null)) {
    throw const FormatException(
      'Need three distinct locations outside the home and a peaceful path',
    );
  }
  _exactIds(manifest, 'privateFacts', {
    '$id.a',
    '$id.b',
    if (routes.any((r) => r.choices.first.encounterId != null)) '$id.bond',
  });
  _exactIds(manifest, 'locationIds', locations);
  return StoryLine._(
    id: id,
    bookId: bookId,
    keeperId: keeperId,
    keeperName: name,
    partnerId: partnerId,
    title: title,
    opening: StoryEvent(
      id: id,
      locationId: locationId,
      title: render(_string(chapter, 'title')),
      text: render(_string(chapter, 'text')),
      discoverFacts: {'shrine_visited'},
      choices: options,
    ),
    routes: routes,
  );
}

/// The app and CLI supply JSON, and no filesystem or platform IO enters here.
WorldContent assembleCampaign({
  required WorldContent prologue,
  required Map<String, dynamic> characterManifest,
  required Map<String, dynamic> characterDefinitions,
  required List<StorySource> sources,
  required Map<String, dynamic> finale,
}) {
  if (sources.length != 14 || sources.map((s) => s.id).toSet().length != 14) {
    throw const FormatException('Expected 14 distinct story sources');
  }
  if (!prologue.bookTitles.containsKey('prototype_scroll') ||
      !prologue.declaredFacts.contains('shrine_visited') ||
      prologue.campaign != null) {
    throw const FormatException(
      'prologue.json: expected the original scroll and shrine',
    );
  }
  for (final id in const [
    'village_rumor',
    'village_rest',
    'inn_information',
    'valley_guard',
    'shrine_helped',
    'shrine_threatened',
  ]) {
    if (prologue.eventById(id) == null) {
      throw FormatException('prologue.json: missing event $id');
    }
  }
  final catalogId = _string(characterManifest, 'id');
  if (catalogId != 'characters.main' ||
      _integer(characterManifest, 'schemaVersion') != 1 ||
      _string(characterManifest, 'definitionsFile') != 'characters.json') {
    throw const FormatException('Invalid character manifest');
  }
  final characters = <String, String>{};
  final candidates = <String>{};
  for (final raw in _list(characterDefinitions, 'characters')) {
    final character = _object(raw, 'character');
    final id = _string(character, 'id');
    if (characters.containsKey(id)) {
      throw FormatException('Duplicate character $id');
    }
    characters[id] = _string(character, 'name');
    if (_strings(character, 'roles').contains('finale_candidate')) {
      candidates.add(id);
    }
  }
  _checkFields(finale, {
    'version',
    'heroes',
    'duelAttack',
    'meleeAttack',
    'scenes',
    'sparring',
  }, 'finale');
  final versions = {
    catalogId: _positive(characterManifest, 'contentVersion'),
    'world.finale': _positive(finale, 'version'),
  };
  final sparring = _object(finale['sparring'], 'finale.sparring');
  _checkFields(sparring, {
    'enemyHp',
    'enemyAttack',
    'playerAttack',
  }, 'sparring');
  final encounters = [...prologue.encounters];
  final stories = <StoryLine>[];
  final events = [...prologue.events];
  final books = {...prologue.bookTitles};
  final facts = {...prologue.declaredFacts, ...finaleMilestones.values};
  for (final source in sources) {
    try {
      final line = _chapter(
        source,
        catalogId,
        characters,
        versions,
        encounters,
        sparring,
      );
      if (books.containsKey(line.bookId) || books.containsValue(line.title)) {
        throw FormatException('Duplicate book ${line.bookId} or title');
      }
      stories.add(line);
      books[line.bookId] = line.title;
      events.addAll([line.opening, ...line.routes]);
      facts.add(line.resolvedFact);
      facts.addAll(_strings(source.manifest, 'privateFacts'));
    } on FormatException catch (error) {
      throw FormatException('${source.id}/chapter.json: ${error.message}');
    }
  }
  final heroes = <ArenaHero>[];
  final keepers = stories.map((s) => s.keeperId).toSet();
  for (final raw in _list(finale, 'heroes')) {
    final hero = _object(raw, 'finale.hero');
    _checkFields(hero, {'id', 'hp', 'attack'}, 'finale.hero');
    final id = _string(hero, 'id');
    if (!candidates.contains(id) || !keepers.remove(id)) {
      throw FormatException('finale.json: unknown or duplicate keeper $id');
    }
    heroes.add(
      ArenaHero(
        id: id,
        name: characters[id]!,
        hp: _positive(hero, 'hp'),
        attack: _positive(hero, 'attack'),
      ),
    );
  }
  if (heroes.length != 7 || keepers.isNotEmpty) {
    throw const FormatException('finale.json: require seven distinct keepers');
  }
  for (final line in stories) {
    if (!stories.any(
      (other) =>
          other.id == line.partnerId &&
          other.id != line.id &&
          other.partnerId == line.id &&
          other.keeperId == line.keeperId,
    )) {
      throw FormatException('${line.id}: invalid partner ${line.partnerId}');
    }
  }
  final sceneData = _object(finale['scenes'], 'finale.scenes');
  _checkFields(sceneData, {
    for (final s in FinaleStage.values) s.name,
  }, 'finale.scenes');
  final scenes = <FinaleStage, FinaleSceneText>{};
  for (final stage in FinaleStage.values) {
    final scene = _object(sceneData[stage.name], 'finale.${stage.name}');
    _checkFields(scene, {'title', 'text', 'action'}, 'finale.${stage.name}');
    scenes[stage] = (
      title: _string(scene, 'title'),
      text: _string(scene, 'text'),
      action: _string(scene, 'action'),
    );
  }
  final content = WorldContent(
    id: prologue.id,
    version: prologue.version,
    title: prologue.title,
    startLocationId: prologue.startLocationId,
    initialHp: prologue.initialHp,
    locations: prologue.locations,
    declaredFacts: facts,
    bookTitles: books,
    events: events,
    encounters: encounters,
    campaign: Campaign._(
      stories: stories,
      versions: versions,
      heroes: heroes,
      duelAttack: _positive(finale, 'duelAttack'),
      meleeAttack: _positive(finale, 'meleeAttack'),
      scenes: scenes,
    ),
  );
  final errors = validateContent(content);
  if (errors.isNotEmpty) throw FormatException(errors.join('\n'));
  return content;
}

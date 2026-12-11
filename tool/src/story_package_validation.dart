/// Checks authoring declarations only; it does not assemble playable content.
List<String> validateStoryPackageDesigns({
  required Map<String, dynamic> characterManifest,
  required Map<String, dynamic> characterDefinitions,
  required List<Map<String, dynamic>> stories,
}) {
  final errors = <String>[];
  final identifier = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$');

  void fields(Map<String, dynamic> value, Set<String> allowed, String owner) {
    for (final key in value.keys) {
      if (!allowed.contains(key)) errors.add('$owner: unknown field $key.');
    }
  }

  String? text(Map<String, dynamic> value, String key, String owner) {
    final item = value[key];
    if (item is! String || item.isEmpty || item.trim() != item) {
      errors.add('$owner: $key must be a non-empty, trimmed string.');
      return null;
    }
    return item;
  }

  String? id(
    Map<String, dynamic> value,
    String key,
    String prefix,
    String owner,
  ) {
    final item = text(value, key, owner);
    if (item != null &&
        (!item.startsWith(prefix) || !identifier.hasMatch(item))) {
      errors.add('$owner: invalid $key $item; expected prefix $prefix.');
    }
    return item;
  }

  List<String> strings(Map<String, dynamic> value, String key, String owner) {
    final items = value[key];
    if (items is! List<dynamic>) {
      errors.add('$owner: $key must be an array.');
      return const [];
    }
    final result = <String>[];
    for (final item in items) {
      if (item is! String || item.isEmpty || item.trim() != item) {
        errors.add('$owner: $key contains an invalid string.');
      } else {
        if (result.contains(item)) {
          errors.add('$owner: duplicate $key value $item.');
        }
        result.add(item);
      }
    }
    return result;
  }

  void header(Map<String, dynamic> value, String owner) {
    if (value['schemaVersion'] is! int || value['schemaVersion'] != 1) {
      errors.add('$owner: unsupported authoring schemaVersion.');
    }
    final version = value['contentVersion'];
    if (version is! int || version < 1) {
      errors.add('$owner: contentVersion must be a positive integer.');
    }
    if (value['status'] != 'draft') {
      errors.add('$owner: only draft authoring packages are supported.');
    }
  }

  void localFile(
    Map<String, dynamic> value,
    String key,
    String suffix,
    String owner,
  ) {
    final name = text(value, key, owner);
    if (name != null &&
        (!RegExp(r'^[a-z][a-z0-9_-]*\.(md|json)$').hasMatch(name) ||
            !name.endsWith(suffix))) {
      errors.add('$owner: $key must name a local $suffix file.');
    }
  }

  const characterOwner = 'Character catalog';
  fields(characterManifest, {
    'schemaVersion',
    'id',
    'contentVersion',
    'status',
    'definitionsFile',
    'designFile',
  }, characterOwner);
  header(characterManifest, characterOwner);
  final catalogId = id(characterManifest, 'id', 'characters.', characterOwner);
  localFile(characterManifest, 'definitionsFile', '.json', characterOwner);
  localFile(characterManifest, 'designFile', '.md', characterOwner);
  fields(characterDefinitions, {'characters'}, characterOwner);

  final characterIds = <String>{};
  final definitions = characterDefinitions['characters'];
  if (definitions is! List<dynamic> || definitions.isEmpty) {
    errors.add('$characterOwner: characters must be a non-empty array.');
  } else {
    for (final entry in definitions) {
      if (entry is! Map<String, dynamic>) {
        errors.add('$characterOwner: each character must be an object.');
        continue;
      }
      final owner = entry['id'] is String
          ? entry['id'] as String
          : characterOwner;
      fields(entry, {
        'id',
        'name',
        'designStatus',
        'roles',
        'assetPriority',
        'optional',
      }, owner);
      final characterId = id(entry, 'id', 'character.', owner);
      if (characterId != null && !characterIds.add(characterId)) {
        errors.add('$owner: duplicate character ID $characterId.');
      }
      text(entry, 'name', owner);
      if (entry['designStatus'] != 'draft') {
        errors.add('$owner: this catalog contains draft character designs.');
      }
      final roles = strings(entry, 'roles', owner);
      const allowedRoles = {
        'protagonist',
        'companion',
        'npc',
        'merchant',
        'finale_candidate',
        'system_avatar',
      };
      if (roles.isEmpty || roles.any((role) => !allowedRoles.contains(role))) {
        errors.add('$owner: roles must contain supported design roles.');
      }
      if (!const {'P0', 'P1', 'P2'}.contains(entry['assetPriority'])) {
        errors.add('$owner: unsupported assetPriority.');
      }
      if (entry['optional'] is! bool) {
        errors.add('$owner: optional must be boolean.');
      }
    }
  }

  final storyIds = <String>{};
  final bookIds = <String>{};
  final publicFacts = <String>{};
  final allFacts = <String>{};
  final requiredFacts = <(String, String)>[];
  for (final story in stories) {
    final owner = story['id'] is String ? story['id'] as String : 'Story';
    fields(story, {
      'schemaVersion',
      'id',
      'contentVersion',
      'status',
      'book',
      'characterCatalogId',
      'characterIds',
      'locationIds',
      'privateFacts',
      'publicFacts',
      'requiredPublicFacts',
      'designFile',
    }, owner);
    header(story, owner);
    final storyId = id(story, 'id', 'story.', owner);
    if (storyId != null && !storyIds.add(storyId)) {
      errors.add('$owner: duplicate story ID $storyId.');
    }
    localFile(story, 'designFile', '.md', owner);
    final book = story['book'];
    if (book is! Map<String, dynamic>) {
      errors.add('$owner: book must be an object.');
    } else {
      fields(book, {'id', 'title'}, '$owner book');
      final bookId = id(book, 'id', 'book.', owner);
      if (bookId != null && !bookIds.add(bookId)) {
        errors.add('$owner: duplicate book ID $bookId.');
      }
      if (storyId != null && storyId.startsWith('story.')) {
        final expectedBookId = 'book.${storyId.substring('story.'.length)}';
        if (bookId != expectedBookId) {
          errors.add('$owner: book ID must be $expectedBookId.');
        }
      }
      text(book, 'title', owner);
    }
    if (story['characterCatalogId'] != catalogId) {
      errors.add(
        '$owner: characterCatalogId does not match the shared catalog.',
      );
    }
    for (final reference in strings(story, 'characterIds', owner)) {
      if (!characterIds.contains(reference)) {
        errors.add('$owner: unknown character reference $reference.');
      }
    }
    for (final location in strings(story, 'locationIds', owner)) {
      if (!location.startsWith('location.') || !identifier.hasMatch(location)) {
        errors.add('$owner: invalid shared location ID $location.');
      }
    }
    for (final key in ['privateFacts', 'publicFacts']) {
      for (final fact in strings(story, key, owner)) {
        if (storyId == null ||
            !fact.startsWith('$storyId.') ||
            !identifier.hasMatch(fact)) {
          errors.add('$owner: $key must use its own story namespace: $fact.');
        }
        if (!allFacts.add(fact)) errors.add('$owner: duplicate fact ID $fact.');
        if (key == 'publicFacts') publicFacts.add(fact);
      }
    }
    for (final fact in strings(story, 'requiredPublicFacts', owner)) {
      requiredFacts.add((owner, fact));
    }
  }
  for (final (owner, fact) in requiredFacts) {
    if (!publicFacts.contains(fact)) {
      errors.add('$owner: required fact is not publicly declared: $fact.');
    }
  }
  return List.unmodifiable(errors);
}

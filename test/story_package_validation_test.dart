import 'package:flutter_test/flutter_test.dart';

import '../tool/src/story_package_validation.dart';

Map<String, dynamic> characterManifest() => {
  'schemaVersion': 1,
  'id': 'characters.main',
  'contentVersion': 1,
  'status': 'draft',
  'definitionsFile': 'characters.json',
  'designFile': 'character-design.md',
};

Map<String, dynamic> character(String id) => {
  'id': id,
  'name': 'Shared character',
  'designStatus': 'draft',
  'roles': ['npc', 'companion'],
  'assetPriority': 'P0',
  'optional': false,
};

Map<String, dynamic> story(String slug) => {
  'schemaVersion': 1,
  'id': 'story.$slug',
  'contentVersion': 1,
  'status': 'draft',
  'book': {'id': 'book.$slug', 'title': 'Book'},
  'characterCatalogId': 'characters.main',
  'characterIds': ['character.hu_fei'],
  'locationIds': <String>[],
  'privateFacts': <String>[],
  'publicFacts': <String>[],
  'requiredPublicFacts': <String>[],
  'designFile': 'story-design.md',
};

List<String> validate(
  List<Map<String, dynamic>> stories, {
  Map<String, dynamic>? manifest,
  List<Map<String, dynamic>>? characters,
}) => validateStoryPackageDesigns(
  characterManifest: manifest ?? characterManifest(),
  characterDefinitions: {
    'characters': characters ?? [character('character.hu_fei')],
  },
  stories: stories,
);

void main() {
  test('two stories share one character and reference an exported outcome', () {
    final first = story('first')..['publicFacts'] = ['story.first.resolved'];
    final second = story('second')
      ..['requiredPublicFacts'] = ['story.first.resolved'];
    expect(validate([first, second]), isEmpty);
    expect(first['characterIds'], second['characterIds']);
  });

  test(
    'duplicate identities and copied character definitions are rejected',
    () {
      expect(
        validate(
          [story('first')],
          characters: [
            character('character.hu_fei'),
            character('character.hu_fei'),
          ],
        ),
        contains(contains('duplicate character ID')),
      );
      final copied = story('first')
        ..['characters'] = [character('character.hu_fei')];
      expect(
        validate([copied]),
        contains(contains('unknown field characters')),
      );
      final unknown = story('second')..['characterIds'] = ['character.missing'];
      expect(
        validate([unknown]),
        contains(contains('unknown character reference')),
      );
    },
  );

  test('stories cannot read another story private state or invent exports', () {
    final first = story('first')
      ..['privateFacts'] = ['story.first.secret']
      ..['publicFacts'] = ['story.first.resolved'];
    for (final reference in ['story.first.secret', 'story.first.missing']) {
      final second = story('second')..['requiredPublicFacts'] = [reference];
      expect(
        validate([first, second]),
        contains(contains('not publicly declared: $reference')),
      );
    }
    final foreign = story('second')
      ..['privateFacts'] = ['story.first.owned_elsewhere'];
    expect(validate([foreign]), contains(contains('own story namespace')));
  });

  test('each story owns one distinct book and disjoint fact declarations', () {
    final duplicateBook = story('second')
      ..['book'] = {'id': 'book.first', 'title': 'Duplicate'};
    expect(
      validate([story('first'), duplicateBook]),
      contains(contains('duplicate book ID')),
    );
    expect(
      validate([story('first'), story('first')]),
      contains(contains('duplicate story ID')),
    );
    final conflictingFact = story('first')
      ..['privateFacts'] = ['story.first.flag']
      ..['publicFacts'] = ['story.first.flag'];
    expect(
      validate([conflictingFact]),
      contains(contains('duplicate fact ID')),
    );
  });

  test('draft metadata cannot claim runtime readiness or another catalog', () {
    final ready = story('first')..['status'] = 'ready';
    expect(validate([ready]), contains(contains('only draft')));
    final wrongCatalog = story('first')
      ..['characterCatalogId'] = 'characters.another';
    expect(validate([wrongCatalog]), contains(contains('does not match')));
    final invalidVersion = story('first')..['contentVersion'] = 0;
    expect(validate([invalidVersion]), contains(contains('positive integer')));
  });

  test('malformed records and escaping file paths produce diagnostics', () {
    final malformed = story('first')
      ..['characterIds'] = [42]
      ..['book'] = null
      ..['privateFacts'] = null
      ..['designFile'] = '../outside.md';
    final errors = validate([malformed]);
    expect(errors, contains(contains('invalid string')));
    expect(errors, contains(contains('book must be an object')));
    expect(errors, contains(contains('must be an array')));
    expect(errors, contains(contains('local .md file')));
    expect(
      validate([
        story('first'),
      ], manifest: characterManifest()..['schemaVersion'] = 2),
      contains(contains('unsupported authoring schemaVersion')),
    );
  });
}

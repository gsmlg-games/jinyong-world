import 'dart:convert';
import 'dart:io';

import 'package:app_game_core/app_game_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinyong_world/story_package_sources.dart';

void main() {
  late List<StorySource> sources;
  late Map<String, dynamic> finale;
  late Map<String, dynamic> characters;
  late Map<String, dynamic> prologue;
  Map<String, dynamic> read(String file) =>
      jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;

  Map<String, dynamic> asset(ContentPackageSource source, String file) =>
      read('app_lib/${source.packageName.substring(4)}/lib/content/$file.json');

  setUp(() {
    prologue = read('assets/content/prologue.json');
    characters = asset(characterPackageSource, 'characters');
    sources = [
      for (final source in storyPackageSources)
        (
          id: source.id,
          manifest: asset(source, 'manifest'),
          chapter: asset(source, 'chapter'),
        ),
    ];
    finale = read('assets/content/finale.json');
  });

  WorldContent assemble() => assembleCampaign(
    prologue: WorldContent.fromJson(prologue),
    characterManifest: asset(characterPackageSource, 'manifest'),
    characterDefinitions: characters,
    sources: sources,
    finale: finale,
  );

  void rejects(String detail) => expect(
    assemble,
    throwsA(
      isA<FormatException>().having(
        (e) => e.message,
        'message',
        contains(detail),
      ),
    ),
  );

  test(
    'all 14 sources must be distinct and match the manifest and book ID',
    () {
      final last = sources.removeLast();
      rejects('14 distinct');
      sources.add(sources.first);
      rejects('14 distinct');
      sources.last = last;
      sources.last.manifest['book']['id'] =
          sources.first.manifest['book']['id'];
      rejects(last.id);
    },
  );

  test('a chapter cannot grant a second route, reference a private fact or claim an unrelated partner', () {
    final first = sources.first;
    final next = sources[1];
    final expected = first.manifest['privateFacts'];
    first.manifest['privateFacts'] = ['${first.id}.a', '${next.id}.b'];
    rejects('privateFacts');
    first.manifest['privateFacts'] = expected;
    first.manifest['requiredPublicFacts'] = ['${next.id}.a'];
    rejects('partner');
    first.manifest['requiredPublicFacts'] = ['${next.id}.resolved'];
    rejects('invalid partner');
  });

  test('a branch needs its own destination, known travel target and explicit combat flag', () {
    final first = sources.first;
    final branch = first.chapter['branches'][0] as Map;
    branch['duel'] = 'false';
    rejects('duel');
    branch['duel'] = true;
    rejects('peaceful');
    branch['duel'] = false;
    branch['locationId'] = first.chapter['locationId'];
    rejects('distinct locations');
    branch['locationId'] = 'lost_port';
    first.manifest['locationIds'] = [
      'location.village',
      'location.lost_port',
      'location.valley',
    ];
    rejects('unknown location: lost_port');
  });

  test('the roster must use seven distinct, declared keepers with valid battle stats', () {
    final first = finale['heroes'][0] as Map;
    final originalId = first['id'];
    first['id'] = 'character.player';
    rejects('keeper');
    first['id'] = finale['heroes'][1]['id'];
    rejects('duplicate keeper');
    first['id'] = originalId;
    first['hp'] = 0;
    rejects('hp');
    first['hp'] = 16;
    (finale['heroes'] as List).removeLast();
    rejects('seven distinct');
  });

  test('a missing chapter, prologue guide or finale scene is identified before play', () {
    final first = sources.first;
    first.chapter['version'] = 0;
    rejects('${first.id}/chapter.json');
    first.chapter['version'] = 1;
    finale['scenes'].remove('ending');
    rejects('finale.ending');
    (prologue['events'] as List).removeWhere((e) => e['id'] == 'village_rest');
    rejects('village_rest');
  });

  test('only registered characters may guard the books', () {
    final name = sources.first.chapter['keeperId'];
    (characters['characters'] as List).removeWhere((e) => e['id'] == name);
    rejects('keeperId');
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'src/story_package_validation.dart';

import 'package:jinyong_world/story_package_sources.dart';
import 'package:app_game_core/app_game_core.dart';

Map<String, dynamic> readJson(Uri uri) {
  final value = jsonDecode(File.fromUri(uri).readAsStringSync());
  if (value is! Map<String, dynamic>) {
    throw FormatException('$uri: expected a JSON object.');
  }
  return value;
}

Future<(Uri, Map<String, dynamic>)> readManifest(
  ContentPackageSource source,
) async {
  final packageName = source.packageName;
  final uri = Uri.parse(source.manifestUri);
  if (uri.scheme != 'package' ||
      uri.pathSegments.length != 3 ||
      uri.pathSegments.first != packageName ||
      uri.pathSegments.skip(1).join('/') != 'content/manifest.json') {
    throw FormatException('$packageName: invalid manifest URI.');
  }
  final resolved = await Isolate.resolvePackageUri(uri);
  if (resolved == null) {
    throw FormatException('$packageName: unresolved workspace package.');
  }
  final manifest = readJson(resolved);
  if (manifest['id'] != source.id) {
    throw FormatException('$packageName: descriptor and manifest IDs differ.');
  }
  return (resolved, manifest);
}

Uri localFile(Uri manifest, dynamic name, String suffix) {
  if (name is! String ||
      !RegExp(r'^[a-z][a-z0-9_-]*\.(md|json)$').hasMatch(name) ||
      !name.endsWith(suffix)) {
    throw FormatException('$manifest: invalid local $suffix filename.');
  }
  final uri = manifest.resolve(name);
  if (!File.fromUri(uri).existsSync()) {
    throw FormatException('$uri: declared content file is missing.');
  }
  return uri;
}

Future<void> main() async {
  try {
    if (storyPackageSources.length != 14 ||
        storyPackageSources.map((source) => source.id).toSet().length != 14 ||
        storyPackageSources
                .map((source) => source.packageName)
                .toSet()
                .length !=
            14) {
      throw const FormatException(
        'Exactly 14 distinct story packages required.',
      );
    }
    final (characterUri, characterManifest) = await readManifest(
      characterPackageSource,
    );
    final characterDefinitions = readJson(
      localFile(characterUri, characterManifest['definitionsFile'], '.json'),
    );
    localFile(characterUri, characterManifest['designFile'], '.md');
    final stories = <Map<String, dynamic>>[];
    final chapters = <StorySource>[];
    for (final source in storyPackageSources) {
      final (uri, manifest) = await readManifest(source);
      localFile(uri, manifest['designFile'], '.md');
      stories.add(manifest);
      chapters.add((
        id: source.id,
        manifest: manifest,
        chapter: readJson(localFile(uri, 'chapter.json', '.json')),
      ));
    }
    final errors = validateStoryPackageDesigns(
      characterManifest: characterManifest,
      characterDefinitions: characterDefinitions,
      stories: stories,
    );
    if (errors.isNotEmpty) throw FormatException(errors.join('\n'));
    final characterCount =
        (characterDefinitions['characters'] as List<dynamic>).length;
    stdout.writeln('Story designs OK: 14 stories; $characterCount characters.');
    final root = Platform.script.resolve('../assets/content/');
    final world = assembleCampaign(
      prologue: WorldContent.fromJson(readJson(root.resolve('prologue.json'))),
      characterManifest: characterManifest,
      characterDefinitions: characterDefinitions,
      sources: chapters,
      finale: readJson(root.resolve('finale.json')),
    );
    stdout.writeln(
      'Campaign OK: ${world.events.length} events, '
      '${world.campaign!.heroes.length} keepers. '
      'References checked, not exhaustive reachability.',
    );
  } on FormatException catch (error) {
    stderr.writeln('Invalid story package design: ${error.message}');
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln('Cannot read story package design: ${error.message}');
    exitCode = 1;
  }
}

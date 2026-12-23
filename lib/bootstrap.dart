import 'dart:convert';
import 'dart:ui' as ui;

import 'package:app_game_core/app_game_core.dart';
import 'package:flutter/services.dart';

import 'story_package_sources.dart';

Future<WorldContent> loadBundledContent() async {
  Future<Map<String, dynamic>> read(String path) async {
    final raw = jsonDecode(await rootBundle.loadString(path));
    if (raw is! Map<String, dynamic>) {
      throw FormatException('$path: expected a JSON object');
    }
    return raw;
  }

  Future<Map<String, dynamic>> asset(
    ContentPackageSource source,
    String file,
  ) => read('packages/${source.packageName}/content/$file.json');

  final (prologue, characters, definitions, chapters, finale) = await (
    read('assets/content/prologue.json'),
    asset(characterPackageSource, 'manifest'),
    asset(characterPackageSource, 'characters'),
    Future.wait(
      storyPackageSources.map((source) async {
        final (manifest, chapter) = await (
          asset(source, 'manifest'),
          asset(source, 'chapter'),
        ).wait;
        return (id: source.id, manifest: manifest, chapter: chapter);
      }),
    ),
    read('assets/content/finale.json'),
  ).wait;
  return assembleCampaign(
    prologue: WorldContent.fromJson(prologue),
    characterManifest: characters,
    characterDefinitions: definitions,
    sources: chapters,
    finale: finale,
  );
}

/// The two transparent sheets are shared by the editor, save preview and HUD.
typedef PortraitArt = ({
  ui.FragmentProgram program,
  ui.Image male,
  ui.Image female,
});

// Lazily decode once, shared across menu and route changes.
final Future<PortraitArt> portraitArt = _loadPortraitArt();

Future<PortraitArt> _loadPortraitArt() async {
  Future<ui.Image> sheet(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(Uint8List.sublistView(data));
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  final (program, male, female) = await (
    ui.FragmentProgram.fromAsset('shaders/portrait.frag'),
    sheet('assets/player/male.webp'),
    sheet('assets/player/female.webp'),
  ).wait;
  return (program: program, male: male, female: female);
}

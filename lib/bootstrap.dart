import 'dart:convert';
import 'dart:ui' as ui;

import 'package:app_game_core/app_game_core.dart';
import 'package:flutter/services.dart';

Future<WorldContent> loadBundledContent() async {
  final source = await rootBundle.loadString('assets/content/prologue.json');
  return WorldContent.fromJson(jsonDecode(source) as Map<String, dynamic>);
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

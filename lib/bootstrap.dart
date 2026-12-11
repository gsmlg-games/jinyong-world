import 'dart:convert';

import 'package:app_game_core/app_game_core.dart';
import 'package:flutter/services.dart';

Future<WorldContent> loadBundledContent() async {
  final source = await rootBundle.loadString('assets/content/prologue.json');
  return WorldContent.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

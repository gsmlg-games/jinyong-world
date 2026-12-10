import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/engine.dart';

const saveKey = 'jinyong_world.save.v1';

Future<WorldContent> loadBundledContent() async {
  final source = await rootBundle.loadString('assets/content/prologue.json');
  return WorldContent.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

Future<String?> readLocalSave() => SharedPreferencesAsync().getString(saveKey);

Future<void> writeLocalSave(String value) =>
    SharedPreferencesAsync().setString(saveKey, value);

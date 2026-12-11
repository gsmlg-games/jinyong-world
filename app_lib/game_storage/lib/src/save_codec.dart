import 'dart:convert';

import 'package:app_game_core/app_game_core.dart';

const appSaveVersion = 1;

String encodeGameSave(GameState state, BattleTactic tactic) => jsonEncode({
  'appSaveVersion': appSaveVersion,
  'state': state.toJson(),
  'battleTactic': tactic.name,
});

({GameState state, BattleTactic tactic}) decodeGameSave(
  String source,
  WorldContent content,
) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> ||
      decoded['appSaveVersion'] != appSaveVersion ||
      decoded['state'] is! Map<String, dynamic>) {
    throw const FormatException('存档格式或版本不兼容');
  }
  final tacticName = decoded['battleTactic'];
  BattleTactic? tactic;
  for (final candidate in BattleTactic.values) {
    if (candidate.name == tacticName) tactic = candidate;
  }
  if (tactic == null) throw const FormatException('存档中的作战方针无效');
  return (
    state: GameState.fromJson(
      decoded['state'] as Map<String, dynamic>,
      content: content,
    ),
    tactic: tactic,
  );
}

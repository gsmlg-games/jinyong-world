import 'dart:convert';
import 'dart:io';

import 'package:app_game_core/app_game_core.dart';

void main(List<String> arguments) {
  if (arguments.length > 1) {
    stderr.writeln('Usage: dart tool/validate_content.dart [content.json]');
    exitCode = 64;
    return;
  }
  final path = arguments.isEmpty
      ? 'assets/content/prologue.json'
      : arguments.single;
  try {
    final json = jsonDecode(File(path).readAsStringSync());
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Content root must be an object');
    }
    final content = WorldContent.fromJson(json);
    stdout.writeln(
      'Content OK: ${content.id}@${content.version}; '
      '${content.locations.length} locations, ${content.events.length} events, '
      '${content.encounters.length} encounters.',
    );
    stdout.writeln(
      'Checked schema, bounds, duplicate IDs and references. '
      'This is not an exhaustive soft-lock proof.',
    );
  } on FormatException catch (error) {
    stderr.writeln('Invalid content: ${error.message}');
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln('Cannot read content: ${error.message}');
    exitCode = 1;
  }
}

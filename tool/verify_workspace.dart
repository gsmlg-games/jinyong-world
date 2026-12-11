import 'dart:io';

import 'package:yaml/yaml.dart';

const packageGroups = [
  'app_lib',
  'app_widget',
  'app_bloc',
  'app_form',
  'app_plugin',
];

Map<String, dynamic> readPubspec(String path) {
  final value = loadYaml(File(path).readAsStringSync());
  if (value is! YamlMap) throw FormatException('Invalid pubspec: $path');
  return Map<String, dynamic>.from(value);
}

Iterable<String> discoverPackages(Directory directory) sync* {
  if (!directory.existsSync()) return;
  if (File('${directory.path}/pubspec.yaml').existsSync()) {
    yield directory.path.replaceAll('\\', '/');
    return;
  }
  for (final child in directory.listSync(followLinks: false)) {
    if (child is Directory &&
        !child.path.split(Platform.pathSeparator).last.startsWith('.') &&
        !child.path.endsWith('${Platform.pathSeparator}build')) {
      yield* discoverPackages(child);
    }
  }
}

void main() {
  final root = readPubspec('pubspec.yaml');
  final errors = <String>[];
  final workspace = root['workspace'];
  if (workspace is! YamlList || workspace.any((path) => path is! String)) {
    stderr.writeln('Run from the repository root with a valid workspace list.');
    exitCode = 1;
    return;
  }
  final paths = workspace.cast<String>().toList();
  if (paths.toSet().length != paths.length) {
    errors.add('workspace contains duplicate package paths.');
  }
  final melos = root['melos'];
  if (melos is! YamlMap || melos['useRootAsPackage'] != true) {
    errors.add('melos.useRootAsPackage must include the root Flutter app.');
  }
  if (!File('pubspec.lock').existsSync()) {
    errors.add('The shared root pubspec.lock is missing.');
  }
  if (File('melos.yaml').existsSync()) {
    errors.add('Melos configuration belongs in the root pubspec.yaml.');
  }

  final packages = <String, Map<String, dynamic>>{'.': root};
  for (final path in paths) {
    final file = File('$path/pubspec.yaml');
    if (!file.existsSync()) {
      errors.add('$path has no pubspec.yaml.');
      continue;
    }
    final package = readPubspec(file.path);
    packages[path] = package;
    if (package['resolution'] != 'workspace') {
      errors.add('$path must use resolution: workspace.');
    }
    if (File('$path/pubspec.lock').existsSync()) {
      errors.add('$path has a redundant nested lockfile.');
    }
  }
  for (final group in packageGroups) {
    for (final path in discoverPackages(Directory(group))) {
      if (!paths.contains(path)) {
        errors.add('$path is not registered in workspace.');
      }
    }
  }

  final names = packages.values.map((package) => package['name']).toSet();
  if (names.length != packages.length) {
    errors.add('Package names must be unique.');
  }
  for (final entry in packages.entries) {
    for (final section in [
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
    ]) {
      final dependencies = entry.value[section];
      if (dependencies is! YamlMap) continue;
      for (final dependency in dependencies.entries) {
        if (dependency.value is YamlMap &&
            (dependency.value as YamlMap).containsKey('path')) {
          errors.add(
            '${entry.key}: ${dependency.key} must not use a path dependency.',
          );
        }
        if (names.contains(dependency.key) && dependency.value != 'any') {
          errors.add(
            '${entry.key}: workspace dependency ${dependency.key} must use any.',
          );
        }
      }
    }
  }

  final core = packages['app_lib/game_core'];
  if (core == null) {
    errors.add('The pure Dart game_core package is missing.');
  } else {
    for (final section in ['dependencies', 'dev_dependencies']) {
      final dependencies = core[section];
      if (dependencies is YamlMap &&
          (dependencies.containsKey('flutter') ||
              dependencies.containsKey('flutter_test'))) {
        errors.add('game_core must remain independently testable with Dart.');
      }
    }
    final forbidden = RegExp(
      r'''(?:import|export)\s+['"](?:dart:(?:io|html)|package:(?:flutter|flame|shared_preferences|material_ui)/)''',
    );
    for (final file in Directory(
      'app_lib/game_core/lib',
    ).listSync(recursive: true, followLinks: false)) {
      if (file is File &&
          file.path.endsWith('.dart') &&
          forbidden.hasMatch(file.readAsStringSync())) {
        errors.add(
          '${file.path} imports a platform or presentation dependency.',
        );
      }
    }
  }

  if (errors.isNotEmpty) {
    for (final error in errors) {
      stderr.writeln(error);
    }
    exitCode = 1;
    return;
  }
  stdout.writeln(
    'Workspace OK: ${packages.length} packages including the root app.',
  );
  stdout.writeln(
    'Workspace dependencies and configured core import checks passed.',
  );
}

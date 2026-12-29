import 'dart:io';

const excludedSuffixes = ['.g.dart', '.drift.dart', '.gr.dart'];

Future<void> main() async {
  final files = await _changedDartFiles();

  stdout.writeln('Changed dart files: ${files.length}');
  if (files.isEmpty) {
    stdout.writeln('Nothing to format.');
    return;
  }

  final result = await Process.run(Platform.resolvedExecutable, [
    'format',
    '--set-exit-if-changed',
    ...files,
  ], runInShell: false);

  stdout.write(result.stdout);
  stderr.write(result.stderr);

  if (result.exitCode != 0) {
    exitCode = result.exitCode;
  }
}

Future<List<String>> _changedDartFiles() async {
  final trackedStaged = await _git(['diff', '--cached', '--name-only', '--diff-filter=ACMR', '--', 'lib']);
  final trackedUnstaged = await _git(['diff', '--name-only', '--diff-filter=ACMR', '--', 'lib']);
  final gitPrefix = (await _git(['rev-parse', '--show-prefix'])).firstOrNull ?? '';

  final files = {
    ...trackedStaged,
    ...trackedUnstaged,
  }.map((path) => _localPath(path, gitPrefix)).where(_isTargetDartFile).where((path) => File(path).existsSync()).toList()
    ..sort();

  return files;
}

Future<List<String>> _git(List<String> arguments) async {
  final result = await Process.run('git', arguments, runInShell: false);

  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    exitCode = 1;
    return [];
  }

  return result.stdout.toString().split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();
}

String _localPath(String path, String gitPrefix) {
  final normalizedPath = path.replaceAll(r'\', '/');
  final normalizedPrefix = gitPrefix.replaceAll(r'\', '/');

  if (normalizedPrefix.isNotEmpty && normalizedPath.startsWith(normalizedPrefix)) {
    return normalizedPath.substring(normalizedPrefix.length);
  }

  return normalizedPath;
}

bool _isTargetDartFile(String path) {
  final normalizedPath = path.replaceAll(r'\', '/');

  return normalizedPath.startsWith('lib/') &&
      normalizedPath.endsWith('.dart') &&
      !excludedSuffixes.any(normalizedPath.endsWith);
}

import 'dart:io';

// Windows-friendly replacement for the `codegen:pigeon` mise task:
//   ls pigeon/*.dart | xargs -n1 -P4 -I{} dart run pigeon --input {}
//   dart format lib/platform/
// `mise` runs task commands through cmd.exe on Windows, which can't handle that
// POSIX pipeline (xargs -P4 process-tree management breaks under cmd.exe).
// Run with: dart run scripts/run_pigeon.dart

Future<void> main() async {
  final mobileDir = File(Platform.script.toFilePath()).parent.parent;
  final pigeonDir = Directory('${mobileDir.path}/pigeon');

  if (!pigeonDir.existsSync()) {
    stderr.writeln('pigeon directory not found: ${pigeonDir.path}');
    exitCode = 1;
    return;
  }

  final inputs =
      pigeonDir.listSync().whereType<File>().where((f) => f.path.endsWith('.dart')).map((f) => f.path).toList()..sort();

  if (inputs.isEmpty) {
    stdout.writeln('No pigeon input files found.');
    return;
  }

  stdout.writeln('Generating ${inputs.length} pigeon input(s)...');

  var failed = false;
  for (final input in inputs) {
    stdout.writeln('  pigeon --input $input');
    final result = await Process.run(
      'dart',
      ['run', 'pigeon', '--input', input],
      workingDirectory: mobileDir.path,
      runInShell: true,
    );

    stdout.write(result.stdout);
    stderr.write(result.stderr);

    if (result.exitCode != 0) {
      stderr.writeln('pigeon failed for $input (exit ${result.exitCode})');
      failed = true;
    }
  }

  if (failed) {
    exitCode = 1;
    return;
  }

  stdout.writeln('Formatting lib/platform/...');
  final formatResult = await Process.run(
    'dart',
    ['format', 'lib/platform/'],
    workingDirectory: mobileDir.path,
    runInShell: true,
  );
  stdout.write(formatResult.stdout);
  stderr.write(formatResult.stderr);
  exitCode = formatResult.exitCode;
}

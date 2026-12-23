import 'dart:io';
import '../tier1/lib/gate_utils.dart';

/// UI-01 & UI-02 (Tier 2): Validates test/flutter_test_config.dart font bundling (ADR-0002)
/// and runs the Alchemist golden suite.
Future<void> main(List<String> args) async {
  final root = resolveProjectRoot(args);
  final cfg = File('$root/test/flutter_test_config.dart');
  if (!cfg.existsSync()) {
    stderr.writeln(
      'FAIL [UI-01/UI-02]: Missing test/flutter_test_config.dart '
      '(real fonts will render as Ahem blocks).',
    );
    exit(1);
  }
  final text = cfg.readAsStringSync();
  for (final requiredToken in ['AegisDisplay', 'AegisSans', 'AegisMono', 'obscureText: false']) {
    if (!text.contains(requiredToken)) {
      stderr.writeln(
        'FAIL [UI-01/UI-02]: test/flutter_test_config.dart missing required config '
        '"$requiredToken".',
      );
      exit(1);
    }
  }
  if (args.contains('--update-goldens') && Platform.environment['CI'] == 'true') {
    stderr.writeln('FAIL [UI-01/UI-02]: --update-goldens is strictly forbidden in CI.');
    exit(1);
  }

  final res = await Process.run(
    'flutter',
    ['test', '--tags', 'golden'],
    workingDirectory: root,
    runInShell: true,
  );
  stdout.write(res.stdout);
  stderr.write(res.stderr);
  exit(res.exitCode);
}

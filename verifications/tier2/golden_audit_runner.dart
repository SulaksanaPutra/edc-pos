import 'dart:io';
import '../tier1/lib/gate_utils.dart';

const List<String> _viewports = <String>['1180x820', '390x844'];

Never _fail(String message) {
  stderr.writeln('FAIL [UI-01/UI-02]: $message');
  exit(1);
}

List<File> _filesEndingWith(Directory dir, String suffix) {
  if (!dir.existsSync()) return <File>[];
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith(suffix))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

void _requireBaselines(String root) {
  final baselines = _filesEndingWith(
    Directory('$root/test/golden/goldens'),
    '.png',
  ).map((f) => toRelativePath(root, f.path)).toSet();
  if (baselines.isEmpty) {
    _fail(
      'No baseline images in test/golden/goldens/. '
      'Create them with: dart run verifications/tier2/golden_audit_runner.dart --update-goldens',
    );
  }
  for (final baseline in baselines) {
    final viewport = _viewports.where((v) => baseline.endsWith('_$v.png')).firstOrNull;
    if (viewport == null) {
      _fail('$baseline must end with one of: ${_viewports.map((v) => '_$v.png').join(', ')}.');
    }
    for (final other in _viewports) {
      final sibling = baseline.replaceFirst('_$viewport.png', '_$other.png');
      if (!baselines.contains(sibling)) {
        _fail('Missing baseline $sibling (found $baseline).');
      }
    }
  }
}

Future<void> main(List<String> args) async {
  final root = resolveProjectRoot(args);
  final updateGoldens = args.contains('--update-goldens');
  if (updateGoldens && Platform.environment['CI'] == 'true') {
    _fail('--update-goldens is strictly forbidden in CI.');
  }

  final cfg = File('$root/test/flutter_test_config.dart');
  if (!cfg.existsSync()) {
    _fail('Missing test/flutter_test_config.dart (real fonts will render as Ahem blocks).');
  }
  final text = cfg.readAsStringSync();
  for (final requiredFont in const <String>['PosDisplay', 'PosSans', 'PosMono']) {
    if (!text.contains("'$requiredFont'")) {
      _fail('test/flutter_test_config.dart does not load the "$requiredFont" font.');
    }
  }

  final tests = _filesEndingWith(Directory('$root/test/golden'), '_test.dart');
  if (tests.isEmpty) {
    _fail('No golden tests found in test/golden/.');
  }
  for (final test in tests) {
    final source = test.readAsStringSync();
    if (!source.contains('matchesGoldenFile(') || !source.contains("'POS_GOLDEN_COMPARE'")) {
      _fail('${toRelativePath(root, test.path)} does not compare a baseline image.');
    }
  }
  if (!updateGoldens) {
    _requireBaselines(root);
  }

  final process = await Process.start(
    'flutter',
    <String>[
      'test',
      'test/golden',
      '--concurrency=2',
      '--dart-define=POS_GOLDEN_COMPARE=true',
      if (updateGoldens) '--update-goldens',
    ],
    workingDirectory: root,
    runInShell: true,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  if (code == 0 && updateGoldens) {
    _requireBaselines(root);
  }
  exit(code);
}

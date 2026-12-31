import 'dart:io';
import 'dart:math' as math;

import 'lib/gate_utils.dart';

const Set<String> _knownFlags = <String>{'--strict', '--static-only', '--verbose'};
const Set<String> _knownOptions = <String>{'--root=', '--aspect=', '--base='};
const String _rawLogPath = 'build/tier1/tier1_raw.log';

final bool _isCi = Platform.environment['CI'] == 'true';

class _CheckResult {
  _CheckResult({
    required this.criterion,
    required this.command,
    required this.exitCode,
    required this.stdoutText,
    required this.stderrText,
    required this.elapsed,
  });

  final ChecklistCriterion criterion;
  final String command;
  final int exitCode;
  final String stdoutText;
  final String stderrText;
  final Duration elapsed;

  bool get passed => exitCode == 0;

  String get header =>
      '${criterion.id} exit=$exitCode ${(elapsed.inMilliseconds / 1000).toStringAsFixed(1)}s '
      '\$ $command';

  String get rawLog =>
      '===== $header\n--- stdout ---\n${stdoutText.trimRight()}\n'
      '--- stderr ---\n${stderrText.trimRight()}\n';
}

Future<void> main(List<String> args) async {
  for (final arg in args) {
    if (!_knownFlags.contains(arg) && !_knownOptions.any(arg.startsWith)) {
      _configError('Unknown argument "$arg".');
    }
  }

  final root = resolveProjectRoot(args);
  final strict = args.contains('--strict');
  final staticOnly = args.contains('--static-only');
  final verbose = args.contains('--verbose');
  final requestedAspect = _option(args, '--aspect=');
  if (strict && (staticOnly || requestedAspect != null)) {
    _configError('--strict runs every check; do not combine it with --static-only or --aspect.');
  }

  final specs = _loadChecklists(root);
  final selected = _selectSpecs(
    root: root,
    specs: specs,
    requestedAspect: requestedAspect,
    baseRef: _option(args, '--base='),
  );

  final criteria = <ChecklistCriterion>[];
  final skipped = <String>[];
  final seen = <String>{};
  for (final criterion in selected.expand((spec) => spec.criteria)) {
    if (criterion.tier != 1 || !seen.add('${criterion.id}:${criterion.verifier}')) continue;
    if (staticOnly && criterion.verifier.startsWith('cmd:')) {
      skipped.add(criterion.id);
    } else {
      criteria.add(criterion);
    }
  }
  if (criteria.isEmpty) {
    _configError('No checks were selected, so nothing was verified.');
  }

  stdout.writeln(
    '=== POS Tier 1 Gate (${strict ? "STRICT" : requestedAspect ?? "ALL"}) — '
    '${criteria.length} checks ===',
  );

  final results = await _runAll(root, criteria);
  final rawLog = File('$root/$_rawLogPath');
  rawLog.parent.createSync(recursive: true);
  rawLog.writeAsStringSync(results.map((result) => result.rawLog).join('\n'));

  for (final result in results) {
    stdout.writeln('  [${result.passed ? 'PASS' : 'FAIL'}] ${result.header}');
    if (!result.passed || verbose) {
      stdout.writeln(result.rawLog);
    }
  }
  stdout.writeln('\nRaw stdout, stderr, and exit codes: $_rawLogPath');

  final failed = results.where((result) => !result.passed).toList();
  if (failed.isNotEmpty) {
    stderr.writeln(
      'TIER 1 GATE FAILED: ${failed.length} of ${results.length} check(s) failed: '
      '${failed.map((result) => result.criterion.id).join(', ')}',
    );
    exit(1);
  }
  if (skipped.isNotEmpty) {
    stdout.writeln(
      'TIER 1 PARTIAL: ${results.length} static checks succeeded; '
      'NOT RUN: ${skipped.join(', ')}. This is not a gate pass.',
    );
    exit(3);
  }
  stdout.writeln('TIER 1 GATE PASSED: all ${results.length} checks succeeded.');
}

Never _configError(String message) {
  stderr.writeln('TIER 1 GATE ERROR: $message');
  exit(2);
}

String? _option(List<String> args, String prefix) {
  for (final arg in args) {
    if (arg.startsWith(prefix)) return arg.substring(prefix.length);
  }
  return null;
}

List<ChecklistSpec> _loadChecklists(String root) {
  final dir = Directory('$root/verifications/checklists');
  if (!dir.existsSync()) {
    _configError('verifications/checklists/ not found under $root');
  }
  final specs = <ChecklistSpec>[];
  for (final file in dir.listSync().whereType<File>()) {
    if (!file.path.endsWith('.yaml')) continue;
    try {
      specs.add(parseChecklistYaml(file.readAsStringSync()));
    } on FormatException catch (error) {
      _configError('${toRelativePath(root, file.path)}: ${error.message}');
    }
  }
  return specs..sort((a, b) => a.aspect.compareTo(b.aspect));
}

List<ChecklistSpec> _selectSpecs({
  required String root,
  required List<ChecklistSpec> specs,
  required String? requestedAspect,
  required String? baseRef,
}) {
  if (requestedAspect == null) return specs;
  if (requestedAspect != 'changed') {
    final match = specs.where((spec) => spec.aspect == requestedAspect).toList();
    if (match.isEmpty) {
      _configError(
        'Unknown aspect "$requestedAspect". '
        'Available: ${specs.map((spec) => spec.aspect).join(', ')}',
      );
    }
    return match;
  }

  final mergeBase = _resolveMergeBase(root, baseRef);
  if (mergeBase == null) {
    stdout.writeln('No main branch to compare with; running every check.');
    return specs;
  }
  final changed = _gitChangedFiles(root, mergeBase);
  final unrouted = changed.where(
    (file) => !specs.any((spec) => spec.pathTriggers.any((glob) => globMatch(glob, file))),
  );
  if (changed.isEmpty || unrouted.isNotEmpty) {
    stdout.writeln(
      changed.isEmpty
          ? 'No changed files against ${mergeBase.substring(0, 7)}; running every check.'
          : 'Changed files outside every checklist (${unrouted.first}); running every check.',
    );
    return specs;
  }
  stdout.writeln('${changed.length} changed file(s) against ${mergeBase.substring(0, 7)}.');
  return specs
      .where(
        (spec) => changed.any((file) => spec.pathTriggers.any((glob) => globMatch(glob, file))),
      )
      .toList();
}

String? _resolveMergeBase(String root, String? baseRef) {
  final candidates = baseRef == null ? <String>['origin/main', 'main'] : <String>[baseRef];
  for (final ref in candidates) {
    final res = Process.runSync('git', ['merge-base', 'HEAD', ref], workingDirectory: root);
    if (res.exitCode == 0) return res.stdout.toString().trim();
  }
  if (baseRef != null) _configError('Cannot compare with base "$baseRef".');
  return null;
}

List<String> _gitChangedFiles(String root, String mergeBase) {
  final changed = <String>{};
  for (final gitArgs in [
    ['diff', '--name-only', '--no-renames', mergeBase],
    ['ls-files', '--others', '--exclude-standard'],
  ]) {
    final res = Process.runSync('git', gitArgs, workingDirectory: root);
    if (res.exitCode != 0) {
      _configError('git ${gitArgs.join(' ')} failed: ${res.stderr.toString().trim()}');
    }
    for (final line in res.stdout.toString().split('\n')) {
      final file = normalizePath(line.trim());
      if (file.isNotEmpty) changed.add(file);
    }
  }
  return changed.toList()..sort();
}

Future<List<_CheckResult>> _runAll(String root, List<ChecklistCriterion> criteria) async {
  final results = <ChecklistCriterion, _CheckResult>{};
  final suites = criteria.where((c) => _suitePath(root, c) != null).toList();
  final commands = <ChecklistCriterion>[
    ...suites,
    ...criteria.where((c) => c.verifier.startsWith('cmd:') && !suites.contains(c)),
  ];
  final scripts = criteria.where((c) => !c.verifier.startsWith('cmd:')).toList();

  Future<void> drain(List<ChecklistCriterion> queue) async {
    while (queue.isNotEmpty) {
      final criterion = queue.removeAt(0);
      results[criterion] =
          _reuseSuiteResult(root, criterion, suites, results) ?? await _runCheck(root, criterion);
    }
  }

  if (_isCi) {
    final scriptWorkers = math.max(1, math.min(4, Platform.numberOfProcessors ~/ 2));
    await Future.wait(<Future<void>>[
      drain(commands),
      for (var i = 0; i < scriptWorkers; i++) drain(scripts),
    ]);
  } else {
    await drain(scripts);
    await drain(commands);
  }
  return <_CheckResult>[for (final criterion in criteria) results[criterion]!];
}

String? _suitePath(String root, ChecklistCriterion criterion) {
  const prefix = 'cmd:flutter test ';
  if (!criterion.verifier.startsWith(prefix)) return null;
  final path = criterion.verifier.substring(prefix.length);
  return Directory('$root/$path').existsSync() ? path : null;
}

_CheckResult? _reuseSuiteResult(
  String root,
  ChecklistCriterion criterion,
  List<ChecklistCriterion> suites,
  Map<ChecklistCriterion, _CheckResult> results,
) {
  const prefix = 'cmd:flutter test ';
  if (suites.contains(criterion) || !criterion.verifier.startsWith(prefix)) return null;
  final file = criterion.verifier.substring(prefix.length);
  if (!file.endsWith('_test.dart') || !File('$root/$file').existsSync()) return null;
  for (final suite in suites) {
    final suiteResult = results[suite];
    if (suiteResult == null || !suiteResult.passed) continue;
    if (!file.startsWith('${_suitePath(root, suite)}/')) continue;
    return _CheckResult(
      criterion: criterion,
      command: 'flutter test $file (already run by ${suite.id})',
      exitCode: suiteResult.exitCode,
      stdoutText: 'Covered by ${suite.id}: ${suiteResult.command}',
      stderrText: '',
      elapsed: Duration.zero,
    );
  }
  return null;
}

Future<_CheckResult> _runCheck(String root, ChecklistCriterion criterion) async {
  final isCommand = criterion.verifier.startsWith('cmd:');
  final limitTests = !_isCi && _suitePath(root, criterion) != null;
  final command = isCommand
      ? criterion.verifier.substring('cmd:'.length) + (limitTests ? ' --concurrency=2' : '')
      : 'dart run ${criterion.verifier}';
  final parts = <String>[
    if (!_isCi && !Platform.isWindows) ...<String>['nice', '-n', '10'],
    if (isCommand)
      ...command.split(RegExp(r'\s+'))
    else ...<String>[
      Platform.resolvedExecutable,
      'run',
      '$root/${criterion.verifier}',
      '--root=$root',
    ],
  ];
  final watch = Stopwatch()..start();
  var exitCode = 127;
  var stdoutText = '';
  var stderrText = '';
  try {
    final res = await Process.run(
      parts.first,
      parts.sublist(1),
      workingDirectory: root,
      runInShell: isCommand,
    );
    exitCode = res.exitCode;
    stdoutText = res.stdout.toString();
    stderrText = res.stderr.toString();
  } on ProcessException catch (error) {
    stderrText = 'Could not start check: $error';
  }
  return _CheckResult(
    criterion: criterion,
    command: command,
    exitCode: exitCode,
    stdoutText: stdoutText,
    stderrText: stderrText,
    elapsed: watch.elapsed,
  );
}

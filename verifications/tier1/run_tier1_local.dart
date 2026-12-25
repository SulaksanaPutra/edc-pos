import 'dart:io';
import 'lib/gate_utils.dart';

/// Master Tier 1 Deterministic Verification Gate Runner.
/// Usage:
///   dart run verifications/tier1/run_tier1_local.dart --aspect=changed
///   dart run verifications/tier1/run_tier1_local.dart --aspect=design-tokens
///   dart run verifications/tier1/run_tier1_local.dart --strict
Future<void> main(List<String> args) async {
  final root = resolveProjectRoot(args);
  final strict = args.contains('--strict');
  final skipCmd = args.contains('--static-only');
  String? requestedAspect;
  for (final arg in args) {
    if (arg.startsWith('--aspect=')) {
      requestedAspect = arg.substring('--aspect='.length);
    }
  }

  final checklistDir = Directory('$root/verifications/checklists');
  if (!checklistDir.existsSync()) {
    stderr.writeln('ERROR: verifications/checklists/ not found under $root');
    exit(2);
  }

  final specs =
      checklistDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.yaml'))
          .map((f) => parseChecklistYaml(f.readAsStringSync()))
          .toList()
        ..sort((a, b) => a.aspect.compareTo(b.aspect));

  List<ChecklistSpec> selected;
  if (strict || requestedAspect == null) {
    selected = specs;
  } else if (requestedAspect == 'changed') {
    final changed = _gitChangedFiles(root);
    if (changed.isEmpty) {
      stdout.writeln('No changed files detected via git diff; running all Tier 1 static checks.');
      selected = specs;
    } else {
      selected = specs.where((spec) {
        return changed.any((file) => spec.pathTriggers.any((glob) => globMatch(glob, file)));
      }).toList();
    }
  } else {
    selected = specs.where((s) => s.aspect == requestedAspect).toList();
    if (selected.isEmpty) {
      stderr.writeln(
        'Unknown aspect "$requestedAspect". Available: ${specs.map((s) => s.aspect).join(', ')}',
      );
      exit(2);
    }
  }

  final tier1Criteria = <ChecklistCriterion>[];
  final seenVerifiers = <String>{};
  for (final spec in selected) {
    for (final c in spec.criteria) {
      if (c.tier != 1) continue;
      if (skipCmd && c.verifier.startsWith('cmd:')) continue;
      if (seenVerifiers.add('${c.id}:${c.verifier}')) {
        tier1Criteria.add(c);
      }
    }
  }

  stdout.writeln(
    '=== AegisTill Tier 1 Gate (${strict ? "STRICT" : requestedAspect ?? "ALL"}) — ${tier1Criteria.length} checks ===',
  );

  var failed = 0;
  for (final c in tier1Criteria) {
    ProcessResult res;
    if (c.verifier.startsWith('cmd:')) {
      final parts = c.verifier.substring(4).split(RegExp(r'\s+'));
      res = await Process.run(
        parts.first,
        parts.sublist(1),
        workingDirectory: root,
        runInShell: true,
      );
    } else {
      res = await Process.run(Platform.resolvedExecutable, [
        'run',
        '$root/${c.verifier}',
        '--root=$root',
      ], workingDirectory: root);
    }

    if (res.exitCode == 0) {
      stdout.writeln('  [PASS] ${c.id} (${c.verifier})');
    } else {
      failed++;
      stderr.writeln('  [FAIL] ${c.id} (${c.verifier})');
      if (res.stderr.toString().trim().isNotEmpty) {
        stderr.writeln(res.stderr.toString().trim());
      } else if (res.stdout.toString().trim().isNotEmpty) {
        stderr.writeln(res.stdout.toString().trim());
      }
    }
  }

  if (failed > 0) {
    stderr.writeln('\nTIER 1 GATE FAILED: $failed check(s) failed.');
    exit(1);
  }
  stdout.writeln('\nTIER 1 GATE PASSED: all ${tier1Criteria.length} checks succeeded.');
}

List<String> _gitChangedFiles(String root) {
  final changed = <String>{};
  for (final gitArgs in [
    ['diff', '--name-only', 'HEAD'],
    ['diff', '--cached', '--name-only'],
    ['ls-files', '--others', '--exclude-standard'],
  ]) {
    final res = Process.runSync('git', gitArgs, workingDirectory: root);
    if (res.exitCode == 0) {
      for (final line in res.stdout.toString().split('\n')) {
        final norm = normalizePath(line.trim());
        if (norm.isNotEmpty) changed.add(norm);
      }
    }
  }
  return changed.toList()..sort();
}

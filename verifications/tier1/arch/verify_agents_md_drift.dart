import 'dart:io';
import '../lib/gate_utils.dart';

final RegExp _guardedPathRx = RegExp(r'''['"](lib/[\w/]+(?:\.dart)?)['"]''');

bool _exists(String root, String path) =>
    FileSystemEntity.typeSync('$root/$path') != FileSystemEntityType.notFound;

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final agentsFile = File('$root/AGENTS.md');
  if (!agentsFile.existsSync()) {
    violations.add(
      GateViolation(ruleId: 'ARCH-08', file: 'AGENTS.md', line: 1, message: 'AGENTS.md is missing'),
    );
    finishGate('ARCH-08', violations);
  }

  final checklistRuleIds = <String>{};
  final checklistsDir = Directory('$root/verifications/checklists');
  if (checklistsDir.existsSync()) {
    for (final f in checklistsDir.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.yaml'),
    )) {
      final spec = parseChecklistYaml(f.readAsStringSync());
      for (final trigger in spec.pathTriggers) {
        final folder = trigger.split('*').first;
        if (!trigger.startsWith('lib/') || _exists(root, folder)) continue;
        violations.add(
          GateViolation(
            ruleId: 'ARCH-08',
            file: toRelativePath(root, f.path),
            line: 1,
            message: 'path_triggers entry matches nothing: $trigger',
          ),
        );
      }
      for (final c in spec.criteria) {
        checklistRuleIds.add(c.id);
        if (!c.verifier.startsWith('cmd:')) {
          if (!File('$root/${c.verifier}').existsSync()) {
            violations.add(
              GateViolation(
                ruleId: 'ARCH-08',
                file: toRelativePath(root, f.path),
                line: 1,
                message: 'Checklist rule ${c.id} references missing verifier: ${c.verifier}',
              ),
            );
          }
        }
      }
    }
  }

  final lines = agentsFile.readAsStringSync().split('\n');
  final pathRx = RegExp(r'verifications/[a-zA-Z0-9_/\-]+\.(?:dart|yaml)');
  final ruleRx = RegExp(r'\b(ARCH|TOK|FIN|DB|SEC|UI|STY)-\d{2}\b');
  final agentsRuleIds = <String>{};

  for (var i = 0; i < lines.length; i++) {
    for (final m in pathRx.allMatches(lines[i])) {
      final p = m.group(0)!;
      if (!File('$root/$p').existsSync()) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-08',
            file: 'AGENTS.md',
            line: i + 1,
            message: 'AGENTS.md references missing verification file: $p',
          ),
        );
      }
    }
    for (final m in ruleRx.allMatches(lines[i])) {
      final id = m.group(0)!;
      agentsRuleIds.add(id);
      if (!checklistRuleIds.contains(id)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-08',
            file: 'AGENTS.md',
            line: i + 1,
            message:
                'Rule ID $id in AGENTS.md is not defined in any verifications/checklists/*.yaml',
          ),
        );
      }
    }
  }

  for (final id in checklistRuleIds) {
    if (!agentsRuleIds.contains(id)) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-08',
          file: 'AGENTS.md',
          line: 1,
          message: 'Rule ID $id from checklists/*.yaml is missing from AGENTS.md registry',
        ),
      );
    }
  }

  for (final file in listDartFiles(root, 'verifications/tier1')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.split('/').last.startsWith('verify_') || rel.endsWith('verify_self_test.dart')) {
      continue;
    }
    final source = file.readAsStringSync();
    for (final m in _guardedPathRx.allMatches(source)) {
      final path = m.group(1)!;
      if (_exists(root, path)) continue;
      violations.add(
        GateViolation(
          ruleId: 'ARCH-08',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'Verifier names a missing path, so part of the rule never runs: $path',
        ),
      );
    }
  }

  finishGate('ARCH-08', violations);
}

import 'dart:io';

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  const coreUiDirs = [
    'lib/core/ui/primitives',
    'lib/core/ui/overlays',
    'lib/core/ui/layout',
  ];
  const exemptCoreVectorFiles = {
    'pos_animated_vectors.dart',
  };

  final topLevelDeclRx = RegExp(
    r'^(?:abstract\s+|final\s+|sealed\s+|base\s+|interface\s+|mixin\s+)*(?:class|enum)\s+([A-Z][A-Za-z0-9_]*)',
    multiLine: true,
  );
  final posClassRx = RegExp(
    r'^(?:abstract\s+|final\s+|sealed\s+|base\s+|interface\s+|mixin\s+)*(?:class|enum)\s+Pos[A-Z][A-Za-z0-9_]*',
    multiLine: true,
  );

  for (final dirPath in coreUiDirs) {
    for (final file in listDartFiles(root, dirPath)) {
      final rel = toRelativePath(root, file.path);
      final name = rel.split('/').last;
      if (!name.startsWith('pos_')) {
        violations.add(
          GateViolation(
            ruleId: 'UI-25',
            file: rel,
            line: 1,
            message:
                'Core UI files in lib/core/ui/{primitives,overlays,layout}/ must start with pos_ prefix.',
          ),
        );
        continue;
      }
      if (exemptCoreVectorFiles.contains(name)) {
        continue;
      }
      final source = file.readAsStringSync();
      if (!posClassRx.hasMatch(source)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-25',
            file: rel,
            line: 1,
            message:
                'Core UI file $name must declare at least one top-level Pos*-prefixed class or enum.',
          ),
        );
      }
      final strippedStem = name.substring(4, name.length - '.dart'.length);
      final unprefixedPascal = _toPascalCase(strippedStem);
      for (final match in topLevelDeclRx.allMatches(source)) {
        final symbol = match.group(1)!;
        if (symbol == unprefixedPascal) {
          violations.add(
            GateViolation(
              ruleId: 'UI-25',
              file: rel,
              line: lineNumberAtOffset(source, match.start),
              message:
                  'Core UI symbol $symbol must use the Pos prefix (Pos$symbol).',
            ),
          );
        }
      }
    }
  }

  final featuresDir = Directory('$root/lib/features');
  if (featuresDir.existsSync()) {
    for (final entry in featuresDir.listSync(followLinks: false)) {
      if (entry is Directory) {
        final dirName = normalizePath(entry.path).split('/').last;
        if (dirName.startsWith('pos_')) {
          violations.add(
            GateViolation(
              ruleId: 'UI-25',
              file: toRelativePath(root, entry.path),
              line: 1,
              message:
                  'Feature directory $dirName must not start with pos_ prefix.',
            ),
          );
        }
      }
    }
  }

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    final name = rel.split('/').last;
    if (name.startsWith('pos_')) {
      violations.add(
        GateViolation(
          ruleId: 'UI-25',
          file: rel,
          line: 1,
          message:
              'Feature file $name must not start with pos_ prefix; reserve pos_ for lib/core/ui/.',
        ),
      );
    }
    final source = file.readAsStringSync();
    for (final match in posClassRx.allMatches(source)) {
      final lineStart = source.lastIndexOf('\n', match.start) + 1;
      final decl = source.substring(lineStart, match.end).trim();
      violations.add(
        GateViolation(
          ruleId: 'UI-25',
          file: rel,
          line: lineNumberAtOffset(source, match.start),
          message:
              'Feature declaration "$decl" must not use the Pos prefix; reserve Pos* for lib/core/ui/.',
        ),
      );
    }
  }

  finishGate('UI-25', violations);
}

String _toPascalCase(String snake) {
  final parts = snake.split('_').where((p) => p.isNotEmpty);
  return parts.map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

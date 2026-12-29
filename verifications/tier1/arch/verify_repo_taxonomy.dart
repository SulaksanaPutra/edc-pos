import 'dart:io';

import '../lib/gate_utils.dart';

/// ARCH-09: Enforces repository taxonomy allowlists across lib/, prevents
/// duplicate public types in lib/domain/, and validates lib/ports/ contracts.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final libDir = Directory('$root/lib');

  if (!libDir.existsSync()) {
    finishGate('ARCH-09', violations);
  }

  const allowedTopDirs = {'features', 'domain', 'ports', 'adapters', 'core'};
  const allowedTopFiles = {'main.dart', 'main_staging.dart', 'main_production.dart'};
  const allowedSlices = {
    'boot_shift',
    'pos_register',
    'payment_execution',
    'receipt_offline',
    'supervisor_console',
    'chaos_console',
  };
  const allowedSliceDirs = {'application', 'presentation'};
  const allowedPresentationDirs = {'bloc', 'screens', 'widgets'};
  const allowedAdapterDirs = {'database', 'gateway', 'edc', 'printer', 'security'};
  const allowedDomainDirs = {'entities', 'value_objects', 'enums', 'financial', 'fsm', 'ledger'};
  const allowedCoreDirs = {'ui', 'theme', 'utils', 'constants', 'time', 'errors', 'di', 'routing'};
  const allowedTestDirs = {
    'core',
    'features',
    'golden',
    'goldens',
    'integration',
    'unit',
    'widget',
  };

  void addViolation(String file, int line, String message) {
    violations.add(GateViolation(ruleId: 'ARCH-09', file: file, line: line, message: message));
  }

  String baseName(FileSystemEntity entity) => normalizePath(entity.path).split('/').last;

  List<FileSystemEntity> sortedChildren(Directory dir) {
    final items = dir.listSync(followLinks: false);
    items.sort((a, b) => normalizePath(a.path).compareTo(normalizePath(b.path)));
    return items;
  }

  void checkSubdirAllowlist(String relDir, Set<String> allowedDirs, String label) {
    final dir = Directory('$root/$relDir');
    if (!dir.existsSync()) return;
    for (final entity in sortedChildren(dir)) {
      final name = baseName(entity);
      final rel = toRelativePath(root, entity.path);
      if (entity is File) {
        addViolation(rel, 1, 'Loose file is not allowed directly in $label/');
      } else if (entity is Directory && !allowedDirs.contains(name)) {
        addViolation(
          rel,
          1,
          'Disallowed directory "$name" in $label/ '
          '(allowed: ${allowedDirs.join(', ')})',
        );
      }
    }
  }

  // 1. Top-level lib/ allowlist
  for (final entity in sortedChildren(libDir)) {
    final name = baseName(entity);
    final rel = toRelativePath(root, entity.path);
    if (entity is Directory) {
      if (!allowedTopDirs.contains(name)) {
        addViolation(
          rel,
          1,
          'Disallowed top-level directory "$name" in lib/ '
          '(allowed: ${allowedTopDirs.join(', ')})',
        );
      }
    } else if (entity is File) {
      if (name.endsWith('.dart') && !allowedTopFiles.contains(name)) {
        addViolation(
          rel,
          1,
          'Disallowed top-level Dart file "$name" in lib/ '
          '(allowed: ${allowedTopFiles.join(', ')})',
        );
      }
    }
  }

  // 2. lib/features/<slice>/ taxonomy
  final featuresDir = Directory('$root/lib/features');
  if (featuresDir.existsSync()) {
    for (final slice in sortedChildren(featuresDir)) {
      final sliceName = baseName(slice);
      final sliceRel = toRelativePath(root, slice.path);
      if (slice is File) {
        addViolation(sliceRel, 1, 'Loose file is not allowed directly in lib/features/');
        continue;
      }
      if (slice is! Directory) continue;
      if (!allowedSlices.contains(sliceName)) {
        addViolation(
          sliceRel,
          1,
          'Disallowed feature slice "$sliceName" in lib/features/ '
          '(allowed: ${allowedSlices.join(', ')})',
        );
        continue;
      }
      for (final child in sortedChildren(slice)) {
        final childName = baseName(child);
        final childRel = toRelativePath(root, child.path);
        if (child is File) {
          addViolation(childRel, 1, 'Loose file is not allowed directly in $sliceRel/');
        } else if (child is Directory && !allowedSliceDirs.contains(childName)) {
          addViolation(
            childRel,
            1,
            'Disallowed directory "$childName" in $sliceRel/ '
            '(allowed: ${allowedSliceDirs.join(', ')})',
          );
        }
      }
      final presentationDir = Directory('${slice.path}/presentation');
      if (presentationDir.existsSync()) {
        for (final pChild in sortedChildren(presentationDir)) {
          final pName = baseName(pChild);
          final pRel = toRelativePath(root, pChild.path);
          if (pChild is File) {
            addViolation(pRel, 1, 'Loose file is not allowed directly in $sliceRel/presentation/');
          } else if (pChild is Directory && !allowedPresentationDirs.contains(pName)) {
            addViolation(
              pRel,
              1,
              'Disallowed directory "$pName" in $sliceRel/presentation/ '
              '(allowed: ${allowedPresentationDirs.join(', ')})',
            );
          }
        }
      }
    }
  }

  // 3. lib/adapters/, lib/domain/, lib/core/ subfolder allowlists
  checkSubdirAllowlist('lib/adapters', allowedAdapterDirs, 'lib/adapters');
  checkSubdirAllowlist('lib/domain', allowedDomainDirs, 'lib/domain');
  checkSubdirAllowlist('lib/core', allowedCoreDirs, 'lib/core');

  // 3b. Top-level test/ directory allowlist
  final testDir = Directory('$root/test');
  if (testDir.existsSync()) {
    for (final entity in sortedChildren(testDir)) {
      if (entity is! Directory) continue;
      final name = baseName(entity);
      if (name.startsWith('.')) continue;
      if (!allowedTestDirs.contains(name)) {
        final rel = toRelativePath(root, entity.path);
        addViolation(
          rel,
          1,
          'Disallowed top-level directory "$name" in test/ '
          '(allowed: ${allowedTestDirs.join(', ')})',
        );
      }
    }
  }

  // 4. Duplicate public type check across lib/domain/
  final typeDeclRx = RegExp(
    r'^(?:(?:abstract|base|final|interface|sealed|mixin)\s+)*'
    r'(?:class|enum|mixin|typedef)\s+([A-Z][A-Za-z0-9_]*)\b',
    multiLine: true,
  );
  final seenDomainTypes = <String, String>{};
  for (final file in listDartFiles(root, 'lib/domain')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in typeDeclRx.allMatches(code)) {
      final typeName = m.group(1)!;
      final existing = seenDomainTypes[typeName];
      if (existing == null) {
        seenDomainTypes[typeName] = rel;
      } else if (existing != rel) {
        addViolation(
          rel,
          lineNumberAtOffset(code, m.start),
          'Duplicate public domain type "$typeName" '
          '(already declared in $existing)',
        );
      }
    }
  }

  // 5. lib/ports/ contract check
  final abstractDeclRx = RegExp(
    r'\babstract\s+(?:(?:base|interface|final)\s+)?'
    r'(?:mixin\s+)?class\s+[A-Z][A-Za-z0-9_]*\b',
  );
  final concreteImplRx = RegExp(
    r'^(?:(?:base|final|interface|sealed|mixin)\s+)*'
    r'class\s+([A-Z][A-Za-z0-9_]*(?:Adapter|Impl|RepositoryImpl))\b',
    multiLine: true,
  );
  for (final file in listDartFiles(root, 'lib/ports')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    if (!abstractDeclRx.hasMatch(code)) {
      addViolation(rel, 1, 'Port file must declare at least one abstract class/interface');
    }
    for (final m in concreteImplRx.allMatches(code)) {
      final className = m.group(1)!;
      addViolation(
        rel,
        lineNumberAtOffset(code, m.start),
        'Port file must not declare concrete adapter/implementation '
        'class "$className"',
      );
    }
  }

  finishGate('ARCH-09', violations);
}

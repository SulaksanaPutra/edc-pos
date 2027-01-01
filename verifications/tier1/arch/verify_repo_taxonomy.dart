import 'dart:io';

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final libDir = Directory('$root/lib');

  if (!libDir.existsSync()) {
    finishGate('ARCH-09', violations);
  }

  const allowedRootDirs = {
    'android',
    'assets',
    'build',
    'docs',
    'ios',
    'lib',
    'test',
    'test_e2e',
    'tools',
    'verifications',
    'web',
  };
  const allowedTopDirs = {'features', 'domain', 'ports', 'adapters', 'core', 'tenants'};
  const allowedTopFiles = {'main.dart', 'main_staging.dart', 'main_production.dart'};
  const allowedSlices = {
    'boot_shift',
    'register',
    'payment_execution',
    'receipt_offline',
    'supervisor_console',
    'chaos_console',
    'reseller',
  };
  const allowedSliceDirs = {'application', 'capabilities', 'presentation'};
  const allowedPresentationDirs = {'bloc', 'screens', 'widgets'};
  const allowedAdapterDirs = {'database', 'gateway', 'edc', 'printer', 'security'};
  const allowedDomainDirs = {'entities', 'value_objects', 'enums', 'financial', 'fsm', 'ledger'};
  const allowedCoreDirs = {
    'ui',
    'theme',
    'utils',
    'constants',
    'time',
    'errors',
    'di',
    'routing',
    'copy',
    'capabilities',
    'tenants',
  };
  const allowedTestDirs = {'golden', 'integration', 'unit', 'widget'};
  const allowedTestFiles = {'flutter_test_config.dart', 'qa_screenshot_capture_test.dart'};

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

  final rootDir = Directory(root);
  if (rootDir.existsSync()) {
    for (final entity in sortedChildren(rootDir)) {
      if (entity is! Directory) continue;
      final name = baseName(entity);
      if (name.startsWith('.')) continue;
      if (!allowedRootDirs.contains(name)) {
        addViolation(
          toRelativePath(root, entity.path),
          1,
          'Disallowed top-level repository directory "$name" '
          '(allowed: ${allowedRootDirs.join(', ')})',
        );
      }
    }
  }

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

  checkSubdirAllowlist('lib/adapters', allowedAdapterDirs, 'lib/adapters');
  checkSubdirAllowlist('lib/domain', allowedDomainDirs, 'lib/domain');
  checkSubdirAllowlist('lib/core', allowedCoreDirs, 'lib/core');

  final testDir = Directory('$root/test');
  if (testDir.existsSync()) {
    for (final entity in sortedChildren(testDir)) {
      final name = baseName(entity);
      if (name.startsWith('.')) continue;
      final rel = toRelativePath(root, entity.path);
      if (entity is Directory) {
        if (!allowedTestDirs.contains(name)) {
          addViolation(
            rel,
            1,
            'Disallowed top-level directory "$name" in test/ '
            '(allowed: ${allowedTestDirs.join(', ')})',
          );
        }
      } else if (entity is File) {
        if (name.endsWith('.dart') && !allowedTestFiles.contains(name)) {
          addViolation(
            rel,
            1,
            'Disallowed top-level Dart file "$name" in test/ '
            '(allowed: ${allowedTestFiles.join(', ')})',
          );
        }
      }
    }
  }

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

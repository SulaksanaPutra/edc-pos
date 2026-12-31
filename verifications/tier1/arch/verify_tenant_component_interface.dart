import 'dart:io';

import '../lib/gate_utils.dart';

final RegExp _tenantCapabilityRx = RegExp(
  r'^lib/tenants/([^/]+)/(features/[^/]+/capabilities/)([^/]+_capability\.dart)$',
);
final RegExp _implementsRx = RegExp(r'\bclass\s+\w+[^{]*?\bimplements\s+([^{]+)\{');
final RegExp _buildMethodRx = RegExp(r'\bWidget\??\s+build\w*\s*\(');
final RegExp _publicClassRx = RegExp(r'\bclass\s+([A-Z]\w*)');

String _pascal(String snake) => snake
    .split('_')
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join();

Set<String> _contracts(String code) => <String>{
  for (final match in _implementsRx.allMatches(code))
    for (final name in match.group(1)!.split(',')) name.trim(),
};

Map<String, String>? _constructorInputs(String code, String className) {
  final declaration = RegExp(
    '(?:const\\s+)?\\b$className\\s*\\(([^)]*)\\)\\s*(?::[^;]*)?;',
  ).firstMatch(code);
  if (declaration == null) {
    return null;
  }
  final inputs = <String, String>{};
  for (final match in RegExp(r'(required\s+)?this\.(\w+)').allMatches(declaration.group(1)!)) {
    final name = match.group(2)!;
    final type = RegExp(
      '\\bfinal\\s+([^;=]+?)\\s+$name\\s*;',
    ).firstMatch(code)?.group(1)?.replaceAll(RegExp(r'\s+'), ' ');
    inputs[name] = '${match.group(1) == null ? 'optional' : 'required'} ${type ?? 'dynamic'}';
  }
  return inputs;
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final violations = <GateViolation>[];

  void report(String file, String message) =>
      violations.add(GateViolation(ruleId: 'ARCH-21', file: file, line: 1, message: message));

  Map<String, String> drawnWidgets(String rel, String raw) {
    final code = stripCommentsAndStrings(raw);
    final drawn = <String, String>{};
    for (final imp in extractImportDirectives(raw)) {
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target == null || !target.contains('/presentation/')) {
        continue;
      }
      final file = File('$root/$target');
      if (!file.existsSync()) {
        continue;
      }
      final source = stripCommentsAndStrings(file.readAsStringSync());
      for (final match in _publicClassRx.allMatches(source)) {
        final name = match.group(1)!;
        if (RegExp('\\b$name\\s*\\(').hasMatch(code)) {
          drawn[name] = source;
        }
      }
    }
    return drawn;
  }

  for (final file in listDartFiles(root, 'lib/tenants')) {
    final rel = toRelativePath(root, file.path);
    final path = _tenantCapabilityRx.firstMatch(rel);
    if (path == null) {
      continue;
    }
    final tenantId = path.group(1)!;
    final defaultRel = 'lib/${path.group(2)}${path.group(3)!.replaceFirst('${tenantId}_', '')}';
    final defaultFile = File('$root/$defaultRel');
    if (!defaultFile.existsSync()) {
      report(
        rel,
        'No default component at $defaultRel. A tenant can only replace one that exists.',
      );
      continue;
    }

    final tenantRaw = file.readAsStringSync();
    final defaultRaw = defaultFile.readAsStringSync();
    final tenantCode = stripCommentsAndStrings(tenantRaw);
    final defaultCode = stripCommentsAndStrings(defaultRaw);

    final expected = _contracts(defaultCode);
    final actual = _contracts(tenantCode);
    if (actual.length != expected.length || !actual.containsAll(expected)) {
      report(
        rel,
        'Must implement the same interface as $defaultRel: ${expected.join(', ')}. '
        'Found: ${actual.isEmpty ? 'none' : actual.join(', ')}.',
      );
    }

    if (!_buildMethodRx.hasMatch(defaultCode)) {
      continue;
    }
    final defaults = drawnWidgets(defaultRel, defaultRaw);
    final prefix = _pascal(tenantId);
    for (final MapEntry(key: name, value: source) in drawnWidgets(rel, tenantRaw).entries) {
      if (defaults.containsKey(name)) {
        continue;
      }
      final defaultName = name.startsWith(prefix) ? name.substring(prefix.length) : name;
      final defaultSource = defaults[defaultName];
      if (defaultSource == null) {
        report(
          rel,
          '$name does not replace a widget drawn by $defaultRel (${defaults.keys.join(', ')}).',
        );
        continue;
      }
      final wanted = _constructorInputs(defaultSource, defaultName);
      final found = _constructorInputs(source, name);
      final isSame =
          wanted != null &&
          found != null &&
          wanted.length == found.length &&
          wanted.entries.every((entry) => found[entry.key] == entry.value);
      if (!isSame) {
        report(rel, '$name must take the same inputs as $defaultName: $wanted. Found: $found.');
      }
    }
  }

  finishGate('ARCH-21', violations);
}

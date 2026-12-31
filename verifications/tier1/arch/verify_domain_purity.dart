import '../lib/gate_utils.dart';

const Set<String> _allowedLibraries = <String>{
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

const Set<String> _allowedPackages = <String>{'collection', 'equatable', 'meta', 'uuid'};

const List<String> _allowedLayers = <String>[
  'lib/core/constants/',
  'lib/core/time/',
  'lib/domain/',
  'lib/ports/',
];

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/ports')];
  final violations = <GateViolation>[];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    for (final imp in extractImportDirectives(file.readAsStringSync())) {
      final local = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      final isAllowed = local != null
          ? _allowedLayers.any(sharedLayerPath(local).startsWith)
          : _allowedLibraries.contains(imp.uri) ||
                _allowedPackages.any((name) => imp.uri.startsWith('package:$name/'));
      if (isAllowed) continue;
      violations.add(
        GateViolation(
          ruleId: 'ARCH-02',
          file: rel,
          line: imp.line,
          message:
              'Pure domain/ports layer cannot import ${local ?? imp.uri}; only pure Dart packages '
              'and lib/{domain,ports,core/constants,core/time} are allowed.',
        ),
      );
    }
  }

  finishGate('ARCH-02', violations);
}

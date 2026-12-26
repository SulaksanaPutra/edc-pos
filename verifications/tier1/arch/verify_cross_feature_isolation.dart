import '../lib/gate_utils.dart';

/// ARCH-04: Feature <A> must never import internals of feature <B>.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  String? featureOf(String rel) {
    final m = RegExp(r'^lib/features/([^/]+)/').firstMatch(rel);
    return m?.group(1);
  }

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final ownerFeature = featureOf(rel);
    if (ownerFeature == null) continue;

    for (final imp in extractImportDirectives(file.readAsStringSync())) {
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target == null) continue;
      final targetFeature = featureOf(target);
      if (targetFeature != null && targetFeature != ownerFeature) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-04',
            file: rel,
            line: imp.line,
            message: 'Cross-feature import forbidden ($ownerFeature -> $targetFeature): ${imp.uri}',
          ),
        );
      }
    }
  }

  finishGate('ARCH-04', violations);
}

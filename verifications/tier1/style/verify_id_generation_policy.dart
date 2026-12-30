import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/adapters')];
  final violations = <GateViolation>[];
  final insecureRandomRx = RegExp(r'\bRandom\s*\(');
  final secureRandomRx = RegExp(r'\bRandom\.secure\s*\(');
  final counterPadLeftRx = RegExp(r'\.toString\s*\(\s*\)\s*\.padLeft\s*\(');
  const allowedSecureRandomFiles = <String>{
    'lib/adapters/database/sqlcipher_key_store_adapter.dart',
  };

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final fileName = rel.split('/').last;
    if (fileName.startsWith('sandbox_') || fileName.startsWith('simulated_')) {
      continue;
    }

    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (insecureRandomRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-16',
            file: rel,
            line: i + 1,
            message: 'Insecure Random() forbidden in production domain/adapters (use package:uuid)',
          ),
        );
      }
      if (secureRandomRx.hasMatch(line) && !allowedSecureRandomFiles.contains(rel)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-16',
            file: rel,
            line: i + 1,
            message: 'Random.secure() restricted to cryptographic key generation adapters',
          ),
        );
      }
      if (counterPadLeftRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-16',
            file: rel,
            line: i + 1,
            message:
                'Counter .toString().padLeft() ID templates forbidden outside sandbox/simulated adapters',
          ),
        );
      }
    }
  }

  finishGate('STY-16', violations);
}

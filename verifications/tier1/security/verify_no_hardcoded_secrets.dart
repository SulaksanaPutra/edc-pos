import '../lib/gate_utils.dart';

/// SEC-03: Blocks hardcoded gateway API keys, raw SQLCipher passphrases, and private keys in lib/.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final secretPatterns = <(RegExp, String)>[
    (RegExp(r'\bxnd_(?:development|production)_[A-Za-z0-9]{10,}'), 'Hardcoded Xendit API key'),
    (RegExp(r'\bSB-Mid-(?:server|client)-[A-Za-z0-9_\-]{10,}'), 'Hardcoded Midtrans sandbox key'),
    (RegExp(r'\bMid-(?:server|client)-[A-Za-z0-9_\-]{10,}'), 'Hardcoded Midtrans production key'),
    (RegExp(r'\bsk_(?:live|test)_[A-Za-z0-9]{12,}'), 'Hardcoded Stripe/secret key'),
    (
      RegExp(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),
      'Hardcoded private key material',
    ),
    (
      RegExp(r'''PRAGMA\s+key\s*=\s*['"][^'"]+['"]''', caseSensitive: false),
      'Hardcoded SQLCipher PRAGMA key (must derive from Keystore)',
    ),
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = file.readAsStringSync().split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final (rx, reason) in secretPatterns) {
        if (rx.hasMatch(lines[i])) {
          violations.add(GateViolation(ruleId: 'SEC-03', file: rel, line: i + 1, message: reason));
        }
      }
    }
  }

  finishGate('SEC-03', violations);
}

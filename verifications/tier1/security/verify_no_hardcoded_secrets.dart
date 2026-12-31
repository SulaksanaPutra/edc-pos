import '../lib/gate_utils.dart';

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
    (
      RegExp(
        r'''\b\w*(?:secret|password|passphrase|apiKey|privateKey)\s*[:=]\s*['"][^'"\s$]{6,}['"]''',
        caseSensitive: false,
      ),
      'Hardcoded secret literal (provision it per device or inject it from configuration)',
    ),
    (
      RegExp(
        r'''['"](?:Bearer|Basic)\s+[A-Za-z0-9._~+/=\-]{6,}|['"](?:Bearer|Basic)\s*['"]\s*\+?\s*['"]''',
        caseSensitive: false,
      ),
      'Hardcoded authorization credential (inject the token at runtime)',
    ),
    (
      RegExp(
        r'''['"](?:proxy-)?(?:authorization|x-api-key|api-key|x-auth-token|x-access-token)['"]\s*\]?\s*[:=]\s*r?['"][^'"$]{6,}['"]''',
        caseSensitive: false,
      ),
      'Hardcoded credential header (inject the value at runtime)',
    ),
    (
      RegExp(
        r'''\b\w*(?:access|auth|bearer|refresh|api)_?token\s*[:=]\s*r?['"][^'"\s$]{6,}['"]''',
        caseSensitive: false,
      ),
      'Hardcoded token literal (inject the token at runtime)',
    ),
    (RegExp(r'\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}'), 'Hardcoded signed token'),
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final (rx, reason) in secretPatterns) {
      for (final match in rx.allMatches(source)) {
        violations.add(
          GateViolation(
            ruleId: 'SEC-03',
            file: rel,
            line: lineNumberAtOffset(source, match.start),
            message: reason,
          ),
        );
      }
    }
  }

  finishGate('SEC-03', violations);
}

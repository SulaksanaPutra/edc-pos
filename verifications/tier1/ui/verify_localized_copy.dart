import '../lib/gate_utils.dart';

const Set<String> _untranslatedTerms = <String>{
  'EDC',
  'ESC',
  'ID',
  'OP',
  'PAX',
  'PIN',
  'POS',
  'PREVIEW',
  'Printer',
  'QRIS',
  'RRN',
  'SKU',
};

const Set<String> _stagingOnlyText = <String>{
  'Chaos Console',
  'Chaos Fault Console',
  'STAGING: Fault Injection Active · Mock HAL',
};

const Map<String, Set<String>> _neverRenderedText = <String, Set<String>>{
  'lib/core/routing/payment_nav_guard.dart': <String>{'AUTHORIZING', 'COMPENSATING', 'IDLE'},
  'lib/features/boot_shift/presentation/bloc/peripheral_health_bloc.dart': <String>{
    r'EDC check failed: $error',
    'EDC stream interrupted',
    'Pending check',
  },
  'lib/features/boot_shift/presentation/bloc/peripheral_health_state.dart': <String>{
    'Bluetooth Timeout',
    'Lid Open',
    'Low Battery',
    'Paper OK',
    'Paper Out',
    'Pending check',
  },
  'lib/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart': <String>{
    r'SUPERVISOR_OVERRIDE_QR:${payload.nonce}',
  },
  'lib/features/boot_shift/presentation/bloc/pre_flight_integrity_bloc.dart': <String>{
    'Drift Exceeds Policy (>2.0s)',
    'Hardware Attested & Secure',
    'Hardware ID Mismatch Detected',
    'Hardware Key & ICCID Validated',
    'Monotonic Offset Verified',
    'No unfinished payments found',
    'Pre-flight integrity check failed unexpectedly.',
    'Security Violation: Tampered Device',
    r'$unresolvedCount Unconfirmed Payment(s) Found',
  },
  'lib/features/boot_shift/presentation/bloc/pre_flight_integrity_state.dart': <String>{
    'Checking',
    'Pending',
  },
  'lib/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart': <String>{
    r'Failed to lock order: $error',
    'Leg amount cannot be negative.',
  },
  'lib/features/register/presentation/bloc/cart_bloc.dart': <String>{
    'Cannot park an empty cart.',
    'Custom amount must be greater than zero.',
    'Held order not found.',
    'MDR basis points must be non-negative.',
    'This booking has no balance due.',
  },
};

final RegExp _interpolationRx = RegExp(r'\$\{[^}]*\}|\$\w+');
final RegExp _wordRx = RegExp(r"[A-Za-z][A-Za-z']+");
final RegExp _importLineRx = RegExp(r'^\s*(?:import|export|part)\b');
final RegExp _animationNoteRx = RegExp(r'\banimationDescription\s*=>\s*$');

bool _isExcluded(String relPath) =>
    relPath.contains('/chaos_console/') || relPath.endsWith('_event.dart');

bool _isUserFacing(String literal) {
  final text = literal.replaceAll(_interpolationRx, ' ').trim();
  final words = _wordRx
      .allMatches(text)
      .map((m) => m.group(0)!)
      .where((word) => !_untranslatedTerms.contains(word))
      .toList(growable: false);
  if (words.isEmpty) {
    return false;
  }
  final startsUpperCase = words.first[0].toUpperCase() == words.first[0];
  final isSentence = words.length > 1 && RegExp(r"[A-Za-z][.,]? +[A-Za-z']").hasMatch(text);
  final isIdentifier =
      RegExp(r'^\[?[A-Z0-9_\-]+\]?$').hasMatch(text) && text.contains(RegExp('[_-]'));
  return (startsUpperCase || isSentence) && !isIdentifier;
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final files = <String, String>{
    for (final file in listDartFiles(root, 'lib/features'))
      if (toRelativePath(root, file.path).contains('/presentation/'))
        toRelativePath(root, file.path): file.readAsStringSync(),
    for (final dir in const <String>['lib/core/routing', 'lib/core/ui'])
      for (final file in listDartFiles(root, dir))
        toRelativePath(root, file.path): file.readAsStringSync(),
  };

  for (final entry in files.entries) {
    if (_isExcluded(entry.key)) {
      continue;
    }
    final source = stripDartCommentsPreservingLines(entry.value);
    final internalSpans = <({String body, int offset})>[
      ...findBalancedConstructorSpans(source, 'assert'),
      ...findBalancedConstructorSpans(source, 'RegExp'),
    ];
    for (final match in dartStringLiteralRx.allMatches(source)) {
      final lineStart = source.lastIndexOf('\n', match.start == 0 ? 0 : match.start - 1) + 1;
      final before = source.substring(lineStart, match.start);
      final literal = match.group(1) ?? match.group(2) ?? '';
      final isInternal = internalSpans.any(
        (span) =>
            match.start >= span.offset &&
            match.start < source.indexOf('(', span.offset) + span.body.length + 1,
      );
      if (isInternal ||
          (_neverRenderedText[entry.key]?.contains(literal) ?? false) ||
          (entry.key == 'lib/core/ui/primitives/pos_animated_vectors.dart' &&
              _animationNoteRx.hasMatch(before)) ||
          _stagingOnlyText.contains(literal) ||
          _importLineRx.hasMatch(before) ||
          isTechnicalLiteral(source, match.start) ||
          !_isUserFacing(literal)) {
        continue;
      }
      violations.add(
        GateViolation(
          ruleId: 'UI-27',
          file: entry.key,
          line: lineNumberAtOffset(source, match.start),
          message:
              'Hardcoded user-facing text "$literal". Add it to lib/core/copy/strings/ and read '
              'it with context.strings.',
        ),
      );
    }
  }

  finishGate('UI-27', violations);
}

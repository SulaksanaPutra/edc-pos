import '../lib/gate_utils.dart';

const Set<String> _untranslatedTerms = <String>{
  'BCA',
  'EDC',
  'EMV',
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
  'Rp',
  'SKU',
};

const Set<String> _stagingOnlyText = <String>{
  'Chaos Console',
  'Chaos Fault Console',
  'STAGING: Fault Injection Active · Mock HAL',
};

const Set<String> _internalTextFiles = <String>{
  'lib/core/routing/payment_nav_guard.dart',
  'lib/core/routing/router.dart',
  'lib/core/ui/primitives/pos_animated_vectors.dart',
  'lib/core/ui/tenant_setup_required_app.dart',
  'lib/features/boot_shift/presentation/bloc/peripheral_health_bloc.dart',
  'lib/features/boot_shift/presentation/bloc/peripheral_health_state.dart',
  'lib/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart',
  'lib/features/boot_shift/presentation/bloc/pre_flight_integrity_bloc.dart',
  'lib/features/boot_shift/presentation/bloc/pre_flight_integrity_state.dart',
  'lib/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart',
  'lib/features/register/presentation/bloc/cart_bloc.dart',
};

final RegExp _literalRx = RegExp(
  r"(?<![\\\w])'((?:[^'\\\n]|\\.)*)'"
  r'|"((?:[^"\\\n]|\\.)*)"',
);
final RegExp _interpolationRx = RegExp(r'\$\{[^}]*\}|\$\w+');
final RegExp _wordRx = RegExp(r"[A-Za-z][A-Za-z']+");
final RegExp _importLineRx = RegExp(r'^\s*(?:import|export|part)\b');
final RegExp _technicalPrefixRx = RegExp(
  r'(?:\bKey\(|ValueKey<String>\(|\bRegExp\(|\bdebugPrint\(|\bdebugLabel:|\bStateError\(|'
  r'\bArgumentError\(|\bcontains\(|\bstartsWith\(|\bendsWith\(|\bfontFamily:|\bcase|==|!=)\s*$',
);

bool _isExcluded(String relPath) =>
    relPath.contains('/chaos_console/') ||
    relPath.endsWith('_event.dart') ||
    _internalTextFiles.contains(relPath);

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
  final isIdentifier = RegExp(r'^[A-Z0-9_\-]+$').hasMatch(text) && text.contains(RegExp('[_-]'));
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
    final assertions = findBalancedConstructorSpans(source, 'assert');
    for (final match in _literalRx.allMatches(source)) {
      final lineStart = source.lastIndexOf('\n', match.start == 0 ? 0 : match.start - 1) + 1;
      final before = source.substring(lineStart, match.start);
      final context = source.substring(match.start < 80 ? 0 : match.start - 80, match.start);
      final literal = match.group(1) ?? match.group(2) ?? '';
      final isAssertion = assertions.any(
        (span) =>
            match.start >= span.offset &&
            match.start < span.offset + span.body.length + 'assert('.length + 1,
      );
      if (isAssertion ||
          _stagingOnlyText.contains(literal) ||
          _importLineRx.hasMatch(before) ||
          _technicalPrefixRx.hasMatch(context) ||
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

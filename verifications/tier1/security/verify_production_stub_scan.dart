import '../lib/gate_utils.dart';

/// SEC-05: Fails if lib/ contains TODO, FIXME, UnimplementedError, placeholder stub throws,
/// or hardcoded domain entity fixtures inside production adapters (`lib/adapters/**`,
/// excluding `simulated_*`, `sandbox_*`, `fake_*`, and `mock_*` files).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final stubPatterns = <(RegExp, String)>[
    (RegExp(r'(?://|/\*).*?\b(?:TODO|FIXME)\b'), 'Unresolved TODO/FIXME marker in lib/'),
    (RegExp(r'\bUnimplementedError\s*\('), 'UnimplementedError stub in lib/'),
    (
      RegExp(r'''throw\s+['"]not implemented['"]''', caseSensitive: false),
      'Placeholder throw stub in lib/',
    ),
  ];
  final hardcodedAdapterFixtureRx = RegExp(
    r'(?:\bconst\s+(?:Booking|AppliedCoupon|CatalogItem|Order|OrderLineItem|TransactionHistoryEntry)\s*\(|\bconst\s+Map<[^>]*\b(?:Booking|AppliedCoupon|CatalogItem|Order|OrderLineItem|TransactionHistoryEntry)\b)',
  );
  final simulatedAdapterFileRx = RegExp(r'/(?:simulated|sandbox|fake|mock)_[^/]+\.dart$');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final isProdAdapter = rel.startsWith('lib/adapters/') && !simulatedAdapterFileRx.hasMatch(rel);
    final lines = file.readAsStringSync().split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final (rx, reason) in stubPatterns) {
        if (rx.hasMatch(lines[i])) {
          violations.add(GateViolation(ruleId: 'SEC-05', file: rel, line: i + 1, message: reason));
        }
      }
      if (isProdAdapter && hardcodedAdapterFixtureRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'SEC-05',
            file: rel,
            line: i + 1,
            message:
                'Hardcoded domain entity fixture in production adapter "$rel". '
                'Move demo/fallback fixtures to test fakes or simulator servers.',
          ),
        );
      }
    }
  }

  finishGate('SEC-05', violations);
}

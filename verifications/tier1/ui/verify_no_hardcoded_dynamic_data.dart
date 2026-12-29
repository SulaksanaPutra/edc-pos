import '../lib/gate_utils.dart';

/// UI-15: Bans hardcoded dynamic data in `lib/features/**/presentation/**` (excluding `chaos_console/`):
/// 1. Bans hardcoded formatted IDR price literals (`Rp 28.000`, `Rp 108.780`, etc.) in widgets;
///    prices must come from `CurrencyText(amountMinor: ...)` or `IdrFormatter.format(...)`.
/// 2. Bans hardcoded `CatalogCategory` presentation maps (`CatalogCategory.values`,
///    `CatalogCategory.*` switch branches, `_iconForCategory`, `_toneForCategory`, `_labelForCategory`)
///    in presentation widgets.
/// 3. Bans constructing domain entities (`CatalogItem(`, `Order(`, `OrderLineItem(`,
///    `TransactionHistoryEntry(`) inside presentation widgets.
/// 4. Bans `dummy`/`mock`/`fixture`/`sample` data literals or identifiers in presentation code
///    outside `chaos_console/`.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  final formattedIdrRx = RegExp(r'Rp\s+\d{1,3}(?:\.\d{3})+');
  final categoryHelperRx = RegExp(r'\b_(?:icon|tone|color|label)ForCategory\b');
  final categoryValuesRx = RegExp(r'\bCatalogCategory\.values\b');
  final categoryCaseRx = RegExp(r'\bCatalogCategory\.\w+\s*=>');
  final domainEntityCtorRx = RegExp(
    r'(?<![A-Za-z0-9_.])(?:CatalogItem|Order|OrderLineItem|TransactionHistoryEntry|Booking|AppliedCoupon)\s*\(',
  );
  final mockIdentifierRx = RegExp(
    r'\b(?:dummy|mock|fixture|sample)[A-Za-z0-9_]*\b',
    caseSensitive: false,
  );
  final mockStringRx = RegExp(
    r'''['"](?:[^'"]*(?:Dummy Store|Kopi Susu|Oat Milk|Butter Croissant|MOCK_)[^'"]*)['"]''',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel.contains('/chaos_console/')) {
      continue;
    }
    final isPresentation = rel.contains('/presentation/');
    if (!isPresentation) {
      continue;
    }
    final isWidget = rel.contains('/presentation/widgets/');

    final raw = file.readAsStringSync();
    final clean = stripCommentsAndStrings(raw);
    final noComments = stripDartCommentsPreservingLines(raw);

    if (isWidget) {
      for (final m in formattedIdrRx.allMatches(noComments)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(noComments, m.start),
            message:
                'Hardcoded formatted price literal "${m.group(0)}" found in widget. '
                'Render dynamic prices via CurrencyText(amountMinor: ...) or IdrFormatter.format(...).',
          ),
        );
      }

      for (final m in categoryHelperRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Hardcoded category UI mapping "${m.group(0)}" is banned in widgets. '
                'Drive icons, tones, and labels from dynamic data instead.',
          ),
        );
      }

      for (final m in categoryValuesRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Do not iterate CatalogCategory.values directly in widgets to generate UI chips/tags. '
                'Drive categories from dynamic catalog data.',
          ),
        );
      }

      for (final m in categoryCaseRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Hardcoded CatalogCategory switch branch found in widget. '
                'Do not map enum categories to static icons, colors, or labels in the UI layer.',
          ),
        );
      }

      for (final m in domainEntityCtorRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Do not construct domain entities directly inside presentation widgets. '
                'Pass dynamic data from BLoC/Cubit state.',
          ),
        );
      }
    }

    for (final m in mockIdentifierRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-15',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Forbidden mock/dummy/sample/fixture identifier "${m.group(0)}" in presentation layer. '
              'Dynamic data must not come from hardcoded fixtures.',
        ),
      );
    }

    for (final m in mockStringRx.allMatches(noComments)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-15',
          file: rel,
          line: lineNumberAtOffset(noComments, m.start),
          message:
              'Forbidden hardcoded sample data string in presentation layer. '
              'Dynamic data must come from repositories/BLoC state.',
        ),
      );
    }
  }

  finishGate('UI-15', violations);
}

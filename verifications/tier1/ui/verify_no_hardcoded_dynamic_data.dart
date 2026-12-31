import 'dart:io';

import '../lib/gate_utils.dart';

final RegExp _mockNameRx = RegExp(r'\\?"(?:name|storeName)\\?"\s*:\s*\\?"([^"\\{]+)');

Set<String> _mockBackendNames(String root) {
  final file = File('$root/tools/mockoon/bff_mockoon.json');
  if (!file.existsSync()) return const <String>{};
  return _mockNameRx
      .allMatches(file.readAsStringSync())
      .map((m) => m.group(1)!.trim())
      .where((name) => name.contains(' '))
      .toSet();
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = <File>[
    ...listDartFiles(root, 'lib/features'),
    ...listDartFiles(
      root,
      'lib/tenants',
    ).where((f) => !sharedLayerPath(toRelativePath(root, f.path)).startsWith('lib/features/')),
    ...listDartFiles(root, 'lib/core/capabilities'),
    ...listDartFiles(root, 'lib/core/ui'),
    ...listDartFiles(root, 'lib/core/routing'),
  ];
  final violations = <GateViolation>[];

  final formattedPriceRx = RegExp(r'(?:Rp\s*|[€£¥]|\\\$)\d+(?:[.,]\d+)*');
  final categoryHelperRx = RegExp(r'\b_(?:icon|tone|color|label)ForCategory\b');
  final categoryValuesRx = RegExp(r'\bCatalogCategory\.values\b');
  final categoryCaseRx = RegExp(r'\bCatalogCategory\.\w+\s*=>');
  final records = recordClassNames(root).join('|');
  final domainEntityCtorRx = RegExp('(?<![A-Za-z0-9_.])(?:$records)(?:\\.fromJson)?\\s*\\(');
  final staticMoneyLiteralRx = RegExp(
    r'\b(?:static\s+)?const\s+(?:List<[^>]+>\s+[A-Za-z0-9_]+\s*=\s*)?<[^>]+>\s*\[[^\]]*\b(?:priceMinor|unitPriceMinor|amountMinor|totalMinor|subtotalMinor)\s*:\s*\d+',
    dotAll: true,
  );
  final mockIdentifierRx = RegExp(
    r'\b(?:dummy|mock|fixture|sample)[A-Za-z0-9_]*\b',
    caseSensitive: false,
  );
  final sampleNames = <String>{
    'Dummy Store',
    'Kopi Susu',
    'Oat Milk',
    'Butter Croissant',
    'MOCK_',
    ..._mockBackendNames(root),
  }.map(RegExp.escape).join('|');
  final mockStringRx = RegExp('[\'"](?:[^\'"]*(?:$sampleNames)[^\'"]*)[\'"]');
  final hardcodedDefaultIdRx = RegExp(
    r'''\b(?:this\.|String\s+)(?:terminalId|storeId|operatorId|shiftId|branchCode)\s*=\s*['"][^'"]+['"]''',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final baseName = rel.split('/').last;
    if (rel.contains('/chaos_console/') ||
        baseName.startsWith('simulated_') ||
        baseName.startsWith('sandbox_')) {
      continue;
    }
    final isTenantCustom = rel.startsWith('lib/tenants/') && rel.contains('/custom/');
    final isCapabilities = rel.startsWith('lib/core/capabilities/');
    final isCoreUi = rel.startsWith('lib/core/ui/') || rel.startsWith('lib/core/routing/');
    final isPresentation =
        rel.contains('/presentation/') || isTenantCustom || isCapabilities || isCoreUi;
    if (!isPresentation) {
      continue;
    }
    final isWidget =
        rel.contains('/presentation/widgets/') ||
        rel.contains('/presentation/screens/') ||
        isTenantCustom ||
        isCoreUi;

    final raw = file.readAsStringSync();
    final clean = stripCommentsAndStrings(raw);
    final noComments = stripDartCommentsPreservingLines(raw);

    if (isWidget) {
      for (final m in formattedPriceRx.allMatches(noComments)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(noComments, m.start),
            message:
                'Hardcoded formatted price literal "${m.group(0)}" found in widget. '
                'Render dynamic prices via PosCurrencyText(amountMinor: ...) or context.formatMoney(...).',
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

      if (!rel.startsWith('lib/core/routing/hosts/')) {
        for (final m in domainEntityCtorRx.allMatches(clean)) {
          violations.add(
            GateViolation(
              ruleId: 'UI-15',
              file: rel,
              line: lineNumberAtOffset(clean, m.start),
              message:
                  'Do not construct domain entities directly inside presentation widgets. '
                  'Pass dynamic data from BLoC state.',
            ),
          );
        }
      }

      for (final m in staticMoneyLiteralRx.allMatches(noComments)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(noComments, m.start),
            message:
                'Hardcoded const list with monetary field literals detected in UI/tenant layer. '
                'Load dynamic records from a port/BFF adapter instead.',
          ),
        );
      }
    }

    if (!isCoreUi) {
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

      for (final m in hardcodedDefaultIdRx.allMatches(noComments)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-15',
            file: rel,
            line: lineNumberAtOffset(noComments, m.start),
            message:
                'Forbidden hardcoded default runtime ID "${m.group(0)}". '
                'Require callers and tests to pass dynamic IDs explicitly.',
          ),
        );
      }
    }
  }

  finishGate('UI-15', violations);
}

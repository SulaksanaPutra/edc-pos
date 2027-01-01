import 'dart:convert';
import 'dart:io';

import '../lib/gate_utils.dart';

const Set<String> _settingsFactories = <String>{
  'lib/domain/value_objects/currency.dart',
  'lib/domain/entities/store_money_settings.dart',
  'lib/domain/entities/tax_rule.dart',
};

const String _currencyCodes =
    'IDR|USD|EUR|GBP|JPY|SGD|MYR|THB|VND|PHP|AUD|NZD|CNY|HKD|TWD|KRW|INR|CAD|CHF|AED|SAR';

const String _otherCurrencyCodes =
    'AFN|ALL|AMD|ANG|AOA|ARS|AWG|AZN|BAM|BBD|BDT|BGN|BHD|BIF|BMD|BND|BOB|BRL|BSD|BTN|BWP|BYN|BZD|'
    'CDF|CLP|COP|CRC|CUP|CVE|CZK|DJF|DKK|DOP|DZD|EGP|ERN|ETB|FJD|FKP|GEL|GHS|GIP|GMD|GNF|GTQ|GYD|'
    'HNL|HTG|HUF|ILS|IQD|IRR|ISK|JMD|JOD|KES|KGS|KHR|KMF|KPW|KWD|KYD|KZT|LAK|LBP|LKR|LRD|LSL|LYD|'
    'MAD|MDL|MGA|MKD|MMK|MNT|MOP|MRU|MUR|MVR|MWK|MXN|MZN|NAD|NGN|NIO|NOK|NPR|OMR|PAB|PEN|PGK|PKR|'
    'PLN|PYG|QAR|RON|RSD|RUB|RWF|SBD|SCR|SDG|SEK|SHP|SLE|SOS|SRD|SSP|STN|SVC|SYP|SZL|TJS|TMT|TND|'
    'TOP|TRY|TTD|TZS|UAH|UGX|UYU|UZS|VES|VUV|WST|XAF|XCD|XOF|XPF|YER|ZAR|ZMW|ZWL';

final RegExp _literalRx = RegExp(
  r"'''[\s\S]*?'''|"
  r'"""[\s\S]*?"""|'
  r"'(?:\\.|[^'\\\n])*'|"
  r'"(?:\\.|[^"\\\n])*"',
);

final List<(RegExp, String)> _literalRules = <(RegExp, String)>[
  (RegExp('\\b(?:$_currencyCodes)\\b'), 'Currency code'),
  (RegExp('^r?["\']+(?:$_otherCurrencyCodes)["\']+\$'), 'Currency code'),
  (RegExp(r'\bRp\b|\p{Sc}(?<!\$)|\\\$\s*\d', unicode: true), 'Currency symbol'),
  (RegExp(r'\b(?:PPN|VAT|GST)\b|\b[Tt]ax\s*\(?\d'), 'Tax name or rate'),
];

final List<(RegExp, String)> _codeRules = <(RegExp, String)>[
  (
    RegExp(
      r'\b\w*(?:[tT]ax(?:Rate|Percent|BasisPoints)|ppn\w*|(?:(?<![A-Za-z])vat|Vat)(?![a-z])\w*|'
      r'[cC]ashRounding(?:Step|Increment|Abs)|'
      r'[qQ]uickCash|[dD]enominations|[aA]mountPresets|[pP]resetsMinor|offlineMax\w*Minor|[dD]efaultFloat)\w*'
      r'\s*[=:]\s*(?:const\s+)?(?:Money\s*\(\s*)?(?:<\w+>\s*)?[\[{]?\s*[1-9]',
    ),
    'Tax, rounding, cash suggestion, float, or offline limit value',
  ),
  (
    RegExp(
      r'\b(?:currency|currencyCode|moneySettings|terminalConfig\?\.\w*Minor)\s*\?\?=?(?!\s*this\.)',
    ),
    'Fallback for missing store money settings',
  ),
];

final RegExp _factoryRx = RegExp(r'(?<![\w.])(?:Currency|TaxRule|StoreMoneySettings)\s*\(');

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  void report(String file, int line, String message) =>
      violations.add(GateViolation(ruleId: 'FIN-12', file: file, line: line, message: message));

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final literal in _literalRx.allMatches(source)) {
      for (final (rx, label) in _literalRules) {
        final m = rx.firstMatch(literal.group(0)!);
        if (m != null) {
          report(
            rel,
            lineNumberAtOffset(source, literal.start + m.start),
            '$label "${m.group(0)}" is hardcoded; read it from the store settings sent by the backend.',
          );
        }
      }
    }

    final code = stripCommentsAndStrings(file.readAsStringSync());
    for (final (rx, label) in _codeRules) {
      for (final m in rx.allMatches(code)) {
        report(
          rel,
          lineNumberAtOffset(code, m.start),
          '$label "${m.group(0)}" is hardcoded; use StoreMoneySettings from the backend.',
        );
      }
    }
    if (!_settingsFactories.contains(rel) && !rel.startsWith('lib/adapters/database/')) {
      for (final m in _factoryRx.allMatches(code)) {
        report(
          rel,
          lineNumberAtOffset(code, m.start),
          'Store money settings must not be built here; they come from the backend or its local copy.',
        );
      }
    }
  }

  _verifyAppGate(root, report);
  _verifyMockBackend(root, report);
  _verifySimulator(root, report);
  finishGate('FIN-12', violations);
}

void _verifyAppGate(String root, void Function(String, int, String) report) {
  const rel = 'lib/core/ui/app.dart';
  final file = File('$root/$rel');
  if (file.existsSync() &&
      !stripCommentsAndStrings(file.readAsStringSync()).contains('StoreSettingsGate(')) {
    report(rel, 1, 'PosApp must wrap its screens in StoreSettingsGate to block sales.');
  }
}

void _verifyMockBackend(String root, void Function(String, int, String) report) {
  const rel = 'tools/mockoon/bff_mockoon.json';
  final file = File('$root/$rel');
  if (!file.existsSync()) return;
  final document = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  final routes = (document['routes']! as List<Object?>).cast<Map<String, Object?>>();
  final configs = <Map<String, Object?>>[
    for (final route in routes)
      if (route['endpoint'] == 'v1/terminal/config')
        ...(route['responses']! as List<Object?>).cast<Map<String, Object?>>(),
  ];
  if (configs.isEmpty) {
    report(rel, 1, 'The mock backend must serve v1/terminal/config.');
  }
  for (final response in configs) {
    final body = jsonDecode(response['body']! as String) as Map<String, Object?>;
    final settings = body['moneySettings'];
    final isComplete =
        settings is Map<String, Object?> &&
        settings['currency'] is Map<String, Object?> &&
        settings['tax'] is Map<String, Object?> &&
        settings['cashRoundingStepMinor'] is int;
    if (!isComplete) {
      report(rel, 1, 'Response "${response['label']}" is missing currency, tax, or rounding.');
    }
  }
}

void _verifySimulator(String root, void Function(String, int, String) report) {
  final dir = Directory('$root/tools/simulator');
  if (!dir.existsSync()) return;
  final rx = RegExp(
    '\\bRp\\b|\\b(?:$_currencyCodes)\\b|toLocaleString|'
    '["\'](?:$_otherCurrencyCodes)["\']',
  );
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => RegExp(r'\.(?:mjs|js|html)$').hasMatch(f.path));
  for (final file in files) {
    final source = file.readAsStringSync();
    for (final m in rx.allMatches(source)) {
      report(
        toRelativePath(root, file.path),
        lineNumberAtOffset(source, m.start),
        'Currency "${m.group(0)}" is hardcoded; format it with simMoney.',
      );
    }
  }
}

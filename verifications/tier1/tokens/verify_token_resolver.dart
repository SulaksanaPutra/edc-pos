import 'dart:io';

import '../lib/gate_utils.dart';

const String _tokensRel = 'lib/core/theme/tokens.dart';
const String _visualTypes =
    'double|num|Color|TextStyle|FontWeight|FontFeature|Radius|BorderRadius|EdgeInsets|'
    'EdgeInsetsGeometry|Duration|Curve|Cubic|BoxShadow|Offset|PosTypeStyle|PosPalette|'
    r'Pos\w+Scale';

String? _classBody(String code, String name) {
  final start = RegExp('\\bclass\\s+$name\\b[^{]*\\{').firstMatch(code);
  if (start == null) {
    return null;
  }
  var depth = 1;
  for (var i = start.end; i < code.length; i++) {
    if (code[i] == '{') depth++;
    if (code[i] == '}') depth--;
    if (depth == 0) {
      return code.substring(start.end, i);
    }
  }
  return null;
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  void report(String file, int line, String message) =>
      violations.add(GateViolation(ruleId: 'TOK-14', file: file, line: line, message: message));

  final tokensFile = File('$root/$_tokensRel');
  if (!tokensFile.existsSync()) {
    report(_tokensRel, 1, 'Missing design tokens.');
    finishGate('TOK-14', violations);
  }
  final tokens = stripCommentsAndStrings(tokensFile.readAsStringSync());
  final themeSource = listDartFiles(
    root,
    'lib/core/theme',
  ).map((file) => stripCommentsAndStrings(file.readAsStringSync())).join('\n');

  final tokenClasses = RegExp(r'\babstract\s+final\s+class\s+(\w+)')
      .allMatches(tokens)
      .map((match) => match.group(1)!)
      .where((name) => name != 'PosTokenResolver')
      .toList();
  final fixedRx = RegExp(r'\bstatic\s+(?:late\s+)?(?:const|final)\s+([\w<>?]+)\s+(\w+)\s*=');
  final getterRx = RegExp(r'\bstatic\s+[\w<>?]+\s+get\s+(\w+)\s*=>([^;]*);');
  for (final name in tokenClasses) {
    final body = _classBody(tokens, name) ?? '';
    for (final match in fixedRx.allMatches(body)) {
      if (match.group(1) != 'List<FontFeature>') {
        report(_tokensRel, 1, '$name.${match.group(2)} is fixed, so tenants cannot override it.');
      }
    }
    for (final match in getterRx.allMatches(body)) {
      if (RegExp(r'\d').hasMatch(match.group(2)!) ||
          !match.group(2)!.contains(RegExp('[A-Za-z]'))) {
        report(
          _tokensRel,
          1,
          '$name.${match.group(1)} has its own value. Read it from PosTokenResolver.',
        );
      }
    }
  }

  final fieldRx = RegExp(r'^\s*final\s+([\w<>?]+)\s+(\w+)\s*;', multiLine: true);
  for (final group in fieldRx.allMatches(_classBody(tokens, 'PosTokenSet') ?? '')) {
    final groupName = group.group(2)!;
    final groupBody = _classBody(themeSource, group.group(1)!) ?? '';
    for (final field in fieldRx.allMatches(groupBody)) {
      final name = field.group(2)!;
      if (!RegExp(
        '(?:PosTokenResolver\\s*\\.\\s*active|\\btokens)\\s*\\.\\s*$groupName\\s*\\.\\s*$name\\b',
      ).hasMatch(tokens)) {
        report(_tokensRel, 1, '${group.group(1)}.$name is not read by any token class.');
      }
    }
  }

  final activateRx = RegExp(r'\bPosTokenResolver\s*\.\s*activate\s*\(');
  final appRx = RegExp(r'\bPosApp\s*\(');
  final overrideRx = RegExp(r'\b(?:PosTokenSet|PosPalette)\s*\(');
  final facadeUse = '\\b(?:${tokenClasses.join('|')})\\s*\\.\\s*[a-z]\\w*';
  final cachedRx = RegExp(
    '(?:^|\\bstatic\\s+)(?:late\\s+)?final\\s+(?:[\\w<>?, ]+\\s+)?\\w+\\s*=[^;]*?$facadeUse',
    multiLine: true,
  );
  final ownTokenRx = RegExp(
    '(?:^|\\bstatic\\s+)(?:late\\s+)?(?:const|final)\\s+(?:$_visualTypes)\\??\\s+(\\w+)\\s*=',
    multiLine: true,
  );
  final untypedTokenRx = RegExp(
    '(?:^|\\bstatic\\s+)(?:late\\s+)?(?:const|final)\\s+(\\w+)\\s*=\\s*(?:const\\s+)?'
    '(?:(?:$_visualTypes)\\s*[.(]|Colors\\s*\\.|Curves\\s*\\.|\\d)',
    multiLine: true,
  );
  final ownTokenTypeRx = RegExp(
    r'\bclass\s+(\w+(?:Tokens?|TokenSet|Palette|Scale))\b|\bextends\s+(ThemeExtension)\b',
  );

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    int lineOf(RegExpMatch match) => lineNumberAtOffset(code, match.start);

    if (RegExp(r'^lib/main[^/]*\.dart$').hasMatch(rel)) {
      final app = appRx.firstMatch(code);
      final activation = activateRx.firstMatch(code);
      if (app != null && (activation == null || activation.start > app.start)) {
        report(rel, lineOf(app), 'Activate the tenant tokens before building PosApp.');
      }
      continue;
    }
    if (rel.startsWith('lib/core/theme/')) {
      continue;
    }

    for (final match in activateRx.allMatches(code)) {
      report(rel, lineOf(match), 'Only app entrypoints (lib/main*.dart) may activate tokens.');
    }
    for (final match in cachedRx.allMatches(code)) {
      report(rel, lineOf(match), 'Do not store a token value. Read it with a getter.');
    }

    final isTenant = rel.startsWith('lib/tenants/');
    if (!isTenant || !rel.endsWith('_profile.dart')) {
      for (final match in overrideRx.allMatches(code)) {
        report(rel, lineOf(match), 'Override tokens only in a tenant *_profile.dart.');
      }
    }
    if (!isTenant) {
      continue;
    }
    for (final match in <RegExpMatch>[
      ...ownTokenRx.allMatches(code),
      ...untypedTokenRx.allMatches(code),
    ]) {
      report(
        rel,
        lineOf(match),
        'Tenant token "${match.group(1)}" does not exist in PosTokenSet. Override an existing '
        'token, or add it to lib/core/theme/tokens.dart for every tenant first.',
      );
    }
    for (final match in ownTokenTypeRx.allMatches(code)) {
      report(
        rel,
        lineOf(match),
        'Tenants cannot define their own token type (${match.group(1) ?? match.group(2)}).',
      );
    }
  }

  finishGate('TOK-14', violations);
}

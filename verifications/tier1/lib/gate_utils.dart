import 'dart:io';

class GateViolation {
  GateViolation({
    required this.ruleId,
    required this.file,
    required this.line,
    required this.message,
  });

  final String ruleId;
  final String file;
  final int line;
  final String message;

  @override
  String toString() => '[$ruleId] $file:$line -> $message';
}

String resolveProjectRoot(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('--root=')) {
      return normalizePath(arg.substring('--root='.length));
    }
  }
  return normalizePath(Directory.current.path);
}

String normalizePath(String p) => p.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');

String toRelativePath(String root, String fullPath) {
  final normRoot = normalizePath(root);
  final normFull = normalizePath(fullPath);
  if (normFull.startsWith('$normRoot/')) {
    return normFull.substring(normRoot.length + 1);
  }
  return normFull;
}

const Set<String> repoExcludedDirNames = <String>{'build'};

List<File> listAllRepoDartFiles(
  String root, {
  bool includeGenerated = false,
  Set<String> excludedTopDirs = repoExcludedDirNames,
}) {
  final rootDir = Directory(root);
  if (!rootDir.existsSync()) return <File>[];
  final results = <File>[];

  void walk(Directory dir, {required bool isRoot}) {
    for (final entity in dir.listSync(followLinks: false)) {
      final p = normalizePath(entity.path);
      final name = p.split('/').last;
      if (entity is Directory) {
        if (name.startsWith('.')) continue;
        if (isRoot && excludedTopDirs.contains(name)) continue;
        walk(entity, isRoot: false);
      } else if (entity is File) {
        if (!p.endsWith('.dart')) continue;
        if (!includeGenerated && (p.endsWith('.g.dart') || p.endsWith('.freezed.dart'))) {
          continue;
        }
        results.add(entity);
      }
    }
  }

  walk(rootDir, isRoot: true);
  results.sort((a, b) => normalizePath(a.path).compareTo(normalizePath(b.path)));
  return results;
}

final RegExp _tenantMirroredDirRx = RegExp(r'^lib/((?:features|domain|ports|adapters)(?:/.*)?)$');
final RegExp _tenantLayerPathRx = RegExp(
  r'^lib/tenants/[^/]+/((?:features|domain|ports|adapters)/.*)$',
);

String sharedLayerPath(String relPath) {
  final match = _tenantLayerPathRx.firstMatch(relPath);
  return match == null ? relPath : 'lib/${match.group(1)}';
}

List<Directory> _withTenantMirrors(String root, String subDir) {
  final dirs = <Directory>[Directory('$root/$subDir')];
  final mirrored = _tenantMirroredDirRx.firstMatch(normalizePath(subDir))?.group(1);
  final tenantsDir = Directory('$root/lib/tenants');
  if (mirrored != null && tenantsDir.existsSync()) {
    for (final tenant in tenantsDir.listSync(followLinks: false).whereType<Directory>()) {
      dirs.add(Directory('${tenant.path}/$mirrored'));
    }
  }
  return dirs.where((dir) => dir.existsSync()).toList();
}

List<File> listDartFiles(String root, String subDir, {bool includeGenerated = false}) {
  final results = <File>[];
  for (final dir in _withTenantMirrors(root, subDir)) {
    for (final entity in dir.listSync(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final p = normalizePath(entity.path);
      if (!p.endsWith('.dart')) continue;
      if (!includeGenerated && (p.endsWith('.g.dart') || p.endsWith('.freezed.dart'))) {
        continue;
      }
      results.add(entity);
    }
  }
  results.sort((a, b) => normalizePath(a.path).compareTo(normalizePath(b.path)));
  return results;
}

String stripDartCommentsPreservingLines(String source) {
  final out = StringBuffer();
  var i = 0;
  final n = source.length;
  var inSingle = false;
  var inDouble = false;
  var inTripleSingle = false;
  var inTripleDouble = false;
  var isRaw = false;

  while (i < n) {
    final c = source[i];
    final next = i + 1 < n ? source[i + 1] : '';
    final next2 = i + 2 < n ? source[i + 2] : '';

    if (inTripleSingle) {
      if (c == "'" && next == "'" && next2 == "'") {
        out.write("'''");
        i += 3;
        inTripleSingle = false;
        isRaw = false;
        continue;
      }
      out.write(c);
      i++;
      continue;
    }

    if (inTripleDouble) {
      if (c == '"' && next == '"' && next2 == '"') {
        out.write('"""');
        i += 3;
        inTripleDouble = false;
        isRaw = false;
        continue;
      }
      out.write(c);
      i++;
      continue;
    }

    if (inSingle) {
      if (!isRaw && c == '\\' && i + 1 < n) {
        out.write(c);
        out.write(next);
        i += 2;
        continue;
      }
      if (c == "'") {
        inSingle = false;
        isRaw = false;
      }
      out.write(c);
      i++;
      continue;
    }

    if (inDouble) {
      if (!isRaw && c == '\\' && i + 1 < n) {
        out.write(c);
        out.write(next);
        i += 2;
        continue;
      }
      if (c == '"') {
        inDouble = false;
        isRaw = false;
      }
      out.write(c);
      i++;
      continue;
    }

    if (c == '/' && next == '/') {
      while (i < n && source[i] != '\n') {
        out.write(' ');
        i++;
      }
      continue;
    }
    if (c == '/' && next == '*') {
      out.write('  ');
      i += 2;
      while (i < n) {
        if (source[i] == '*' && i + 1 < n && source[i + 1] == '/') {
          out.write('  ');
          i += 2;
          break;
        }
        out.write(source[i] == '\n' ? '\n' : ' ');
        i++;
      }
      continue;
    }

    if (c == 'r' && (next == "'" || next == '"')) {
      isRaw = true;
      out.write(c);
      i++;
      continue;
    }
    if (c == "'" && next == "'" && next2 == "'") {
      inTripleSingle = true;
      out.write("'''");
      i += 3;
      continue;
    }
    if (c == '"' && next == '"' && next2 == '"') {
      inTripleDouble = true;
      out.write('"""');
      i += 3;
      continue;
    }
    if (c == "'") {
      inSingle = true;
      out.write(c);
      i++;
      continue;
    }
    if (c == '"') {
      inDouble = true;
      out.write(c);
      i++;
      continue;
    }

    out.write(c);
    i++;
  }
  return out.toString();
}

String stripDartStringsPreservingLines(String source) {
  final out = StringBuffer();
  var i = 0;
  final n = source.length;
  var inSingle = false;
  var inDouble = false;
  var isRaw = false;

  while (i < n) {
    final c = source[i];
    final next = i + 1 < n ? source[i + 1] : '';
    if (inSingle) {
      if (!isRaw && c == '\\' && i + 1 < n) {
        out.write('  ');
        i += 2;
        continue;
      }
      if (c == "'") {
        inSingle = false;
        isRaw = false;
        out.write(c);
      } else {
        out.write(c == '\n' ? '\n' : ' ');
      }
      i++;
      continue;
    }
    if (inDouble) {
      if (!isRaw && c == '\\' && i + 1 < n) {
        out.write('  ');
        i += 2;
        continue;
      }
      if (c == '"') {
        inDouble = false;
        isRaw = false;
        out.write(c);
      } else {
        out.write(c == '\n' ? '\n' : ' ');
      }
      i++;
      continue;
    }
    if (c == 'r' && (next == "'" || next == '"')) {
      isRaw = true;
      out.write(c);
      i++;
      continue;
    }
    if (c == "'") {
      inSingle = true;
      out.write(c);
      i++;
      continue;
    }
    if (c == '"') {
      inDouble = true;
      out.write(c);
      i++;
      continue;
    }
    out.write(c);
    i++;
  }
  return out.toString();
}

String stripCommentsAndStrings(String source) =>
    stripDartStringsPreservingLines(stripDartCommentsPreservingLines(source));

List<({String body, int offset})> findBalancedConstructorSpans(String code, String ctorName) {
  final results = <({String body, int offset})>[];
  final startRx = RegExp('\\b$ctorName\\s*\\(');
  for (final m in startRx.allMatches(code)) {
    var depth = 1;
    var i = m.end;
    while (i < code.length && depth > 0) {
      final ch = code[i];
      if (ch == '(') depth++;
      if (ch == ')') depth--;
      i++;
    }
    results.add((body: code.substring(m.end, i > m.end ? i - 1 : i), offset: m.start));
  }
  return results;
}

int matchingCloseIndex(String code, int openIndex) {
  const pairs = <String, String>{'(': ')', '[': ']', '{': '}'};
  final open = code[openIndex];
  final close = pairs[open]!;
  var depth = 0;
  for (var i = openIndex; i < code.length; i++) {
    if (code[i] == open) depth++;
    if (code[i] == close) {
      depth--;
      if (depth == 0) return i;
    }
  }
  return code.length;
}

int _expressionEnd(String code, int start) {
  var depth = 0;
  for (var i = start; i < code.length; i++) {
    final ch = code[i];
    if (ch == '(' || ch == '[' || ch == '{') depth++;
    if (ch == ')' || ch == ']' || ch == '}') depth--;
    if (depth < 0) return i;
    if (depth == 0 && (ch == ';' || ch == ',')) return i;
  }
  return code.length;
}

class DartFunction {
  DartFunction({
    required this.name,
    required this.params,
    required this.body,
    required this.offset,
    required this.bodyOffset,
  });

  final String name;
  final String params;
  final String body;
  final int offset;
  final int bodyOffset;

  int get bodyEnd => bodyOffset + body.length;
}

final RegExp _functionNameRx = RegExp(r'(?<![\w.$])([A-Za-z_]\w*)\s*(?:<[^<>()]*>)?\s*\(');
final RegExp _functionBodyStartRx = RegExp(r'\s*(?:async\*?|sync\*)?\s*(\{|=>)');
const Set<String> _controlKeywords = <String>{'if', 'for', 'while', 'switch', 'catch', 'assert'};

List<DartFunction> findFunctions(String strippedCode) {
  final results = <DartFunction>[];
  for (final m in _functionNameRx.allMatches(strippedCode)) {
    final name = m.group(1)!;
    if (_controlKeywords.contains(name)) continue;
    final openParen = m.end - 1;
    final closeParen = matchingCloseIndex(strippedCode, openParen);
    if (closeParen >= strippedCode.length) continue;
    final start = _functionBodyStartRx.matchAsPrefix(strippedCode, closeParen + 1);
    if (start == null) continue;
    final bodyStart = start.end;
    final bodyEnd = start.group(1) == '{'
        ? matchingCloseIndex(strippedCode, bodyStart - 1)
        : _expressionEnd(strippedCode, bodyStart);
    results.add(
      DartFunction(
        name: name,
        params: strippedCode.substring(openParen + 1, closeParen),
        body: strippedCode.substring(bodyStart, bodyEnd),
        offset: m.start,
        bodyOffset: bodyStart,
      ),
    );
  }
  return results;
}

String? topLevelNamedArg(String body, String argName) {
  var depth = 0;
  final rx = RegExp('\\b$argName\\s*:');
  var cursor = 0;
  for (final m in rx.allMatches(body)) {
    for (; cursor < m.start; cursor++) {
      final ch = body[cursor];
      if (ch == '(' || ch == '[' || ch == '{') depth++;
      if (ch == ')' || ch == ']' || ch == '}') depth--;
    }
    if (depth != 0) continue;
    return body.substring(m.end, _expressionEnd(body, m.end)).trim();
  }
  return null;
}

final RegExp dartStringLiteralRx = RegExp(
  r"(?<![\\\w])r?'((?:[^'\\\n]|\\.)*)'"
  r'|(?<![\\\w])r?"((?:[^"\\\n]|\\.)*)"',
);

final RegExp _technicalPrefixRx = RegExp(
  r'(?:\bKey\(|\bValueKey(?:<String>)?\(|\bRegExp\(|\bdebugPrint\(|\bdebugLabel:|\bStateError\(|'
  r'\bArgumentError\(|\bcontains\(|\bstartsWith\(|\bendsWith\(|\bfontFamily:|\bcase|==|!=)\s*$',
);

bool isTechnicalLiteral(String source, int literalStart) => _technicalPrefixRx.hasMatch(
  source.substring(literalStart < 80 ? 0 : literalStart - 80, literalStart),
);

final RegExp _classNameRx = RegExp(
  r'^(?:(?:abstract|base|final|sealed|interface)\s+)*class\s+([A-Z]\w*)',
  multiLine: true,
);
const Set<String> _coreRecordClasses = <String>{
  'AppliedCoupon',
  'Booking',
  'CatalogItem',
  'Order',
  'OrderLineItem',
  'TransactionHistoryEntry',
};
final RegExp _recordClassRx = RegExp(r'(?:Entry|Item|Record|Line)$');

Set<String> recordClassNames(String root) {
  Iterable<String> classesIn(String dir) => listDartFiles(root, dir).expand(
    (file) => _classNameRx
        .allMatches(stripCommentsAndStrings(file.readAsStringSync()))
        .map((m) => m.group(1)!),
  );
  return <String>{
    ..._coreRecordClasses,
    ...classesIn('lib/domain/entities'),
    for (final file in listDartFiles(root, 'lib/features'))
      if (file.path.contains('/application/') && !file.path.contains('/chaos_console/'))
        ..._classNameRx
            .allMatches(stripCommentsAndStrings(file.readAsStringSync()))
            .map((m) => m.group(1)!)
            .where(_recordClassRx.hasMatch),
  };
}

List<({String uri, int line})> extractImportDirectives(String source) {
  final clean = stripDartCommentsPreservingLines(source);
  final stmtRx = RegExp(r'^\s*(?:import|export|part(?!\s+of\b))\s+[^;]+;', multiLine: true);
  final quoteRx = RegExp(r'''['"]([^'"]+)['"]''');
  final results = <({String uri, int line})>[];
  for (final stmt in stmtRx.allMatches(clean)) {
    final line = lineNumberAtOffset(clean, stmt.start);
    for (final q in quoteRx.allMatches(stmt.group(0)!)) {
      results.add((uri: q.group(1)!, line: line));
    }
  }
  return results;
}

String? resolveLocalLibPath(String importerRelPath, String uri, {String packageName = 'pos'}) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:$packageName/')) {
    return 'lib/${uri.substring('package:$packageName/'.length)}';
  }
  if (uri.startsWith('package:')) return null;

  final parts = normalizePath(importerRelPath).split('/');
  parts.removeLast();
  for (final seg in uri.split('/')) {
    if (seg.isEmpty || seg == '.') continue;
    if (seg == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else {
      parts.add(seg);
    }
  }
  return parts.join('/');
}

String detectPackageName(String root) {
  final pubspec = File('$root/pubspec.yaml');
  if (!pubspec.existsSync()) return 'pos';
  final m = RegExp(
    r'^name:\s*([a-zA-Z0-9_]+)',
    multiLine: true,
  ).firstMatch(pubspec.readAsStringSync());
  return m?.group(1) ?? 'pos';
}

bool globMatch(String pattern, String path) {
  final normPattern = normalizePath(pattern);
  final normPath = normalizePath(path);
  final escaped = RegExp.escape(
    normPattern,
  ).replaceAll(r'\*\*/', '(?:.+/)?').replaceAll(r'\*\*', '.*').replaceAll(r'\*', '[^/]*');
  return RegExp('^$escaped\$').hasMatch(normPath);
}

int lineNumberAtOffset(String text, int offset) {
  var line = 1;
  final end = offset < text.length ? offset : text.length;
  for (var i = 0; i < end; i++) {
    if (text.codeUnitAt(i) == 10) line++;
  }
  return line;
}

Never finishGate(String ruleLabel, List<GateViolation> violations) {
  if (violations.isEmpty) {
    stdout.writeln('PASS [$ruleLabel]: 0 violations.');
    exit(0);
  }
  stderr.writeln('FAIL [$ruleLabel]: ${violations.length} violation(s) found:');
  for (final v in violations) {
    stderr.writeln('  - $v');
  }
  exit(1);
}

const Map<String, int> lowerTierRuleIds = <String, int>{'UI-01': 2, 'UI-02': 2, 'UI-06': 3};

class ChecklistCriterion {
  ChecklistCriterion({required this.id, required this.tier, required this.verifier});

  final String id;
  final int tier;
  final String verifier;
}

class ChecklistSpec {
  ChecklistSpec({
    required this.aspect,
    required this.pathTriggers,
    required this.criteria,
    this.specAnchor = '',
  });

  final String aspect;
  final List<String> pathTriggers;
  final List<ChecklistCriterion> criteria;
  final String specAnchor;
}

ChecklistSpec parseChecklistYaml(String content) {
  var aspect = '';
  var specAnchor = '';
  final triggers = <String>[];
  final criteria = <ChecklistCriterion>[];

  var section = '';
  String? curId;
  int? curTier;
  String? curVerifier;

  void flushCriterion() {
    if (curId != null) {
      if (curTier == null || (curVerifier ?? '').isEmpty) {
        throw FormatException('Rule $curId needs a numeric tier and a verifier.');
      }
      final expectedTier = lowerTierRuleIds[curId] ?? 1;
      if (curTier != expectedTier) {
        throw FormatException('Rule $curId must stay at tier $expectedTier, found $curTier.');
      }
      criteria.add(ChecklistCriterion(id: curId!, tier: curTier!, verifier: curVerifier!));
    }
    curId = null;
    curTier = null;
    curVerifier = null;
  }

  String unquote(String s) {
    final t = s.trim();
    if ((t.startsWith('"') && t.endsWith('"')) || (t.startsWith("'") && t.endsWith("'"))) {
      return t.substring(1, t.length - 1);
    }
    return t;
  }

  for (final rawLine in content.split('\n')) {
    final line = rawLine.trimRight();
    if (line.trim().isEmpty || line.trim().startsWith('#')) continue;

    if (line.startsWith('aspect:')) {
      aspect = unquote(line.substring('aspect:'.length));
      section = '';
      continue;
    }
    if (line.startsWith('spec_anchor:')) {
      specAnchor = unquote(line.substring('spec_anchor:'.length));
      section = '';
      continue;
    }
    if (line.startsWith('path_triggers:')) {
      section = 'path_triggers';
      continue;
    }
    if (line.startsWith('criteria:')) {
      section = 'criteria';
      continue;
    }

    if (section == 'path_triggers' && line.trimLeft().startsWith('- ')) {
      triggers.add(unquote(line.trimLeft().substring(2)));
      continue;
    }

    if (section == 'criteria') {
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('- id:')) {
        flushCriterion();
        curId = unquote(trimmed.substring('- id:'.length));
      } else if (trimmed.startsWith('tier:')) {
        curTier = int.tryParse(unquote(trimmed.substring('tier:'.length)));
      } else if (trimmed.startsWith('verifier:')) {
        curVerifier = unquote(trimmed.substring('verifier:'.length));
      }
    }
  }
  flushCriterion();
  if (aspect.isEmpty || triggers.isEmpty || criteria.isEmpty) {
    throw const FormatException('Checklist needs an aspect, path_triggers, and criteria.');
  }

  return ChecklistSpec(
    aspect: aspect,
    pathTriggers: triggers,
    criteria: criteria,
    specAnchor: specAnchor,
  );
}

import 'dart:io';

/// Shared zero-dependency utilities for all AegisTill Tier 1 verification gates.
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

/// Parses `--root=<path>` from CLI args; defaults to `Directory.current.path`.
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

/// Lists all `.dart` files under `root/subDir`, skipping generated `.g.dart` / `.freezed.dart`.
List<File> listDartFiles(
  String root,
  String subDir, {
  bool includeGenerated = false,
}) {
  final dir = Directory('$root/$subDir');
  if (!dir.existsSync()) return <File>[];
  final results = <File>[];
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final p = normalizePath(entity.path);
    if (!p.endsWith('.dart')) continue;
    if (!includeGenerated && (p.endsWith('.g.dart') || p.endsWith('.freezed.dart'))) {
      continue;
    }
    results.add(entity);
  }
  results.sort((a, b) => normalizePath(a.path).compareTo(normalizePath(b.path)));
  return results;
}

/// Strips `//` and `/* ... */` comments while preserving line numbers AND string literals
/// (so URLs like `https://...` inside strings are never truncated).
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

    // Outside strings: check comments first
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

    // Check start of raw or normal strings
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

/// Strips Dart string literal interiors while preserving line numbers (prevents FPs on docs/error strings).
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

/// Convenience helper: strips both comments AND string interiors while preserving exact line numbers.
String stripCommentsAndStrings(String source) =>
    stripDartStringsPreservingLines(stripDartCommentsPreservingLines(source));

/// Finds balanced `ConstructorName(...)` spans even when nested parentheses appear inside.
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

/// Extracts ALL Dart import/export/part URIs including conditional `if (...) '...'` branches.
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

/// Resolves a Dart import URI (package:aegistill_mpos/... or relative) to a repo-relative `lib/...` path.
/// Returns null for external packages or `dart:*` SDK imports.
String? resolveLocalLibPath(String importerRelPath, String uri, {String packageName = 'aegistill_mpos'}) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:$packageName/')) {
    return 'lib/${uri.substring('package:$packageName/'.length)}';
  }
  if (uri.startsWith('package:')) return null;

  // Relative path resolution
  final parts = normalizePath(importerRelPath).split('/');
  parts.removeLast(); // file name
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

/// Reads package name from pubspec.yaml if present, falling back to `aegistill_mpos`.
String detectPackageName(String root) {
  final pubspec = File('$root/pubspec.yaml');
  if (!pubspec.existsSync()) return 'aegistill_mpos';
  final m = RegExp(r'^name:\s*([a-zA-Z0-9_]+)', multiLine: true).firstMatch(pubspec.readAsStringSync());
  return m?.group(1) ?? 'aegistill_mpos';
}

/// Minimal glob matcher supporting `**` and `*` for checklist `path_triggers`.
bool globMatch(String pattern, String path) {
  final normPattern = normalizePath(pattern);
  final normPath = normalizePath(path);
  final escaped = RegExp.escape(normPattern)
      .replaceAll(r'\*\*/', '(?:.+/)?')
      .replaceAll(r'\*\*', '.*')
      .replaceAll(r'\*', '[^/]*');
  return RegExp('^$escaped\$').hasMatch(normPath);
}

/// Computes 1-based line number from a character offset in source text.
int lineNumberAtOffset(String text, int offset) {
  var line = 1;
  final end = offset < text.length ? offset : text.length;
  for (var i = 0; i < end; i++) {
    if (text.codeUnitAt(i) == 10) line++;
  }
  return line;
}

/// Prints violations and exits with code 1 if any exist, else prints PASS and exits 0.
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

/// Structured checklist entry parsed from `verifications/checklists/*.yaml`.
class ChecklistCriterion {
  ChecklistCriterion({
    required this.id,
    required this.tier,
    required this.verifier,
  });

  final String id;
  final int tier;
  final String verifier;
}

class ChecklistSpec {
  ChecklistSpec({
    required this.aspect,
    required this.pathTriggers,
    required this.criteria,
  });

  final String aspect;
  final List<String> pathTriggers;
  final List<ChecklistCriterion> criteria;
}

/// Zero-dependency parser for the structured checklist YAML schema.
ChecklistSpec parseChecklistYaml(String content) {
  var aspect = '';
  final triggers = <String>[];
  final criteria = <ChecklistCriterion>[];

  var section = '';
  String? curId;
  int? curTier;
  String? curVerifier;

  void flushCriterion() {
    if (curId != null && curTier != null && curVerifier != null) {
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
        curTier = int.tryParse(unquote(trimmed.substring('tier:'.length))) ?? 1;
      } else if (trimmed.startsWith('verifier:')) {
        curVerifier = unquote(trimmed.substring('verifier:'.length));
      }
    }
  }
  flushCriterion();

  return ChecklistSpec(aspect: aspect, pathTriggers: triggers, criteria: criteria);
}

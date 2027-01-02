import 'dart:io';

import '../lib/gate_utils.dart';

const String _ruleId = 'ARCH-22';

const Set<String> _documentedPaletteOverrides = <String>{'on-error', 'on-surface-variant'};

final RegExp _supersededHeaderRx = RegExp(
  r'(?:\*{0,2}Status:?\*{0,2}\s*(?:Superseded|Deprecated)|\[(?:Superseded|Deprecated)\])',
  caseSensitive: false,
);
final RegExp _markdownLinkRx = RegExp(r'\]\(([^)#]+)(?:#[^)]*)?\)');
final RegExp _specPrefixRx = RegExp(r'^(\d{2})\s*-');
final RegExp _yamlColorRx = RegExp(r'^\s{2}([a-z-]+):\s*"?(#[0-9A-Fa-f]{6})"?\s*$');
final RegExp _yamlFontRx = RegExp(r'^\s{4}fontFamily:\s*"([^"]+)"\s*$');
final RegExp _dartColorRx = RegExp(r'this\.(\w+)\s*=\s*const\s+Color\(0xFF([0-9A-Fa-f]{6})\)');
final RegExp _dartFontFallbackRx = RegExp(
  r"this\.(?:display|sans|mono)FontFallback\s*=\s*const\s*<String>\[\s*'([^']+)'\s*\]",
);
final RegExp _staleFontRx = RegExp(r'\b(?:Inter|JetBrainsMono)-[A-Za-z]+\.ttf\b');
final RegExp _screen06DarkRx = RegExp(
  r'Screen\s+06.{0,120}(?:dark[- ]mode|dark-or-high-contrast)',
  caseSensitive: false,
  dotAll: true,
);

String _kebabToCamel(String kebab) {
  final parts = kebab.split('-');
  if (parts.length <= 1) return kebab;
  final buf = StringBuffer(parts.first);
  for (var i = 1; i < parts.length; i++) {
    final p = parts[i];
    if (p.isEmpty) continue;
    buf
      ..write(p[0].toUpperCase())
      ..write(p.substring(1));
  }
  return buf.toString();
}

void _checkChecklistSpecAnchors(String root, List<GateViolation> violations) {
  final dir = Directory('$root/verifications/checklists');
  if (!dir.existsSync()) return;
  final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.yaml')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final spec = parseChecklistYaml(file.readAsStringSync());
    final anchor = spec.specAnchor.trim();
    if (anchor.isEmpty) {
      violations.add(
        GateViolation(
          ruleId: _ruleId,
          file: rel,
          line: 1,
          message: 'Checklist is missing spec_anchor.',
        ),
      );
      continue;
    }
    final targetPath = anchor.split('#').first.trim();
    if (targetPath.isEmpty || !File('$root/$targetPath').existsSync()) {
      violations.add(
        GateViolation(
          ruleId: _ruleId,
          file: rel,
          line: 1,
          message: 'spec_anchor points to missing file: $targetPath',
        ),
      );
    }
  }
}

void _checkSpecPrefixUniqueness(String root, List<GateViolation> violations) {
  final specsDir = Directory('$root/docs/specs');
  if (!specsDir.existsSync()) return;
  final byPrefix = <String, List<String>>{};
  final files = specsDir.listSync().whereType<File>().where((f) => f.path.endsWith('.md')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final name = rel.split('/').last;
    final match = _specPrefixRx.firstMatch(name);
    if (match == null) continue;
    byPrefix.putIfAbsent(match.group(1)!, () => <String>[]).add(rel);
  }
  for (final entry in byPrefix.entries) {
    if (entry.value.length <= 1) continue;
    violations.add(
      GateViolation(
        ruleId: _ruleId,
        file: entry.value.last,
        line: 1,
        message: 'Overlapping spec prefix ${entry.key}: ${entry.value.join(', ')}',
      ),
    );
  }
}

List<File> _checkDesignDocOverlap(String root, List<GateViolation> violations) {
  final designDir = Directory('$root/docs/design');
  if (!designDir.existsSync()) return <File>[];
  final files = designDir.listSync().whereType<File>().where((f) => f.path.endsWith('.md')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final active = <File>[];
  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = file.readAsStringSync().split('\n');
    final head = lines.take(10).join('\n');
    if (_supersededHeaderRx.hasMatch(head)) {
      final linkMatch = _markdownLinkRx.firstMatch(head);
      if (linkMatch != null) {
        final rawTarget = Uri.decodeComponent(linkMatch.group(1)!);
        final resolved = rawTarget.startsWith('/')
            ? rawTarget
            : '${file.parent.path}/$rawTarget';
        if (!File(resolved).existsSync()) {
          violations.add(
            GateViolation(
              ruleId: _ruleId,
              file: rel,
              line: 1,
              message: 'Superseded header links to missing replacement: $rawTarget',
            ),
          );
        }
      }
      continue;
    }
    active.add(file);
  }
  if (active.length > 1) {
    final names = active.map((f) => toRelativePath(root, f.path)).toList();
    for (final file in active.skip(1)) {
      violations.add(
        GateViolation(
          ruleId: _ruleId,
          file: toRelativePath(root, file.path),
          line: 1,
          message:
              'Multiple active design system docs in docs/design/: ${names.join(', ')}. '
              'Mark superseded docs with a Status: Superseded header within the first 10 lines.',
        ),
      );
    }
  }
  return active;
}

void _checkCanonicalDesignRules(
  String root,
  List<File> activeDesignDocs,
  List<GateViolation> violations,
) {
  final paletteFile = File('$root/lib/core/theme/pos_palette.dart');
  final tokensFile = File('$root/lib/core/theme/tokens.dart');
  final codeColors = <String, String>{};
  final codeFonts = <String>{};

  if (paletteFile.existsSync()) {
    for (final m in _dartColorRx.allMatches(paletteFile.readAsStringSync())) {
      codeColors[m.group(1)!] = '#${m.group(2)!.toUpperCase()}';
    }
  }
  if (tokensFile.existsSync()) {
    for (final m in _dartFontFallbackRx.allMatches(tokensFile.readAsStringSync())) {
      codeFonts.add(m.group(1)!);
    }
  }

  for (final doc in activeDesignDocs) {
    final rel = toRelativePath(root, doc.path);
    final content = doc.readAsStringSync();
    for (final m in _staleFontRx.allMatches(content)) {
      violations.add(
        GateViolation(
          ruleId: _ruleId,
          file: rel,
          line: lineNumberAtOffset(content, m.start),
          message: 'Active design doc references superseded font asset: ${m.group(0)}',
        ),
      );
    }
    for (final m in _screen06DarkRx.allMatches(content)) {
      violations.add(
        GateViolation(
          ruleId: _ruleId,
          file: rel,
          line: lineNumberAtOffset(content, m.start),
          message: 'Active design doc conflicts with light-mode Screen 06 rule (TOK-08).',
        ),
      );
    }

    final lines = content.split('\n');
    var section = '';
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line == 'colors:') {
        section = 'colors';
        continue;
      }
      if (line == 'typography:') {
        section = 'typography';
        continue;
      }
      if (line.startsWith('```')) {
        section = '';
        continue;
      }

      if (section == 'colors' && codeColors.isNotEmpty) {
        final m = _yamlColorRx.firstMatch(line);
        if (m == null) continue;
        final tokenName = m.group(1)!;
        final docHex = m.group(2)!.toUpperCase();
        if (_documentedPaletteOverrides.contains(tokenName)) continue;
        final camel = _kebabToCamel(tokenName);
        final codeHex = codeColors[camel];
        if (codeHex != null && codeHex != docHex) {
          violations.add(
            GateViolation(
              ruleId: _ruleId,
              file: rel,
              line: i + 1,
              message:
                  'Design doc color $tokenName ($docHex) drifts from PosPalette.$camel ($codeHex).',
            ),
          );
        }
      }

      if (section == 'typography' && codeFonts.isNotEmpty) {
        final m = _yamlFontRx.firstMatch(line);
        if (m == null) continue;
        final fontFamily = m.group(1)!;
        if (!codeFonts.contains(fontFamily)) {
          violations.add(
            GateViolation(
              ruleId: _ruleId,
              file: rel,
              line: i + 1,
              message:
                  'Design doc font "$fontFamily" is not configured in lib/core/theme/tokens.dart '
                  '(${codeFonts.join(', ')}).',
            ),
          );
        }
      }
    }
  }
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  _checkChecklistSpecAnchors(root, violations);
  _checkSpecPrefixUniqueness(root, violations);
  final activeDesignDocs = _checkDesignDocOverlap(root, violations);
  _checkCanonicalDesignRules(root, activeDesignDocs, violations);
  finishGate(_ruleId, violations);
}

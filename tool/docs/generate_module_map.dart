import 'dart:io';

const List<String> _layers = <String>[
  'adapters',
  'app',
  'core',
  'domain',
  'features',
  'ports',
];

void main(List<String> args) {
  final root = _norm(_arg(args, '--root=', Directory.current.path));
  final outPath = _arg(args, '--out=', '$root/docs/generated/module-map.md');
  final strict = args.contains('--strict');
  final pkg = _detectPackageName(root);
  final report = _analyzeGraph(root: root, packageName: pkg);
  final outFile = File(outPath);
  if (!outFile.parent.existsSync()) {
    outFile.parent.createSync(recursive: true);
  }
  outFile.writeAsStringSync(_renderMarkdown(report));
  stdout.writeln(
    'Generated Module Map (${report.fileCount} files, '
    '${report.violations.length} violation(s)) -> $outPath',
  );
  if (strict && report.violations.isNotEmpty) {
    exit(1);
  }
}

class _Violation {
  const _Violation(this.rule, this.file, this.line, this.message);

  final String rule;
  final String file;
  final int line;
  final String message;

  String get sortKey => '$rule|$file|${line.toString().padLeft(6, '0')}|$message';
}

class _Report {
  const _Report(this.fileCount, this.layerCounts, this.crossEdges, this.adj, this.violations);

  final int fileCount;
  final Map<String, int> layerCounts;
  final Map<String, int> crossEdges;
  final Map<String, List<String>> adj;
  final List<_Violation> violations;
}

_Report _analyzeGraph({required String root, required String packageName}) {
  final libDir = Directory('$root/lib');
  final files = <File>[];
  if (libDir.existsSync()) {
    for (final e in libDir.listSync(recursive: true, followLinks: false)) {
      if (e is! File) {
        continue;
      }
      final p = _norm(e.path);
      if (p.endsWith('.dart') && !p.endsWith('.g.dart') && !p.endsWith('.freezed.dart')) {
        files.add(e);
      }
    }
  }
  files.sort((a, b) => _norm(a.path).compareTo(_norm(b.path)));

  final layerCounts = <String, int>{};
  final crossEdges = <String, int>{};
  final graph = <String, Set<String>>{};
  final violations = <_Violation>[];

  for (final file in files) {
    final rel = _relPath(root, file.path);
    final srcLayer = _layerOf(rel);
    layerCounts[srcLayer] = (layerCounts[srcLayer] ?? 0) + 1;
    final targets = graph.putIfAbsent(rel, () => <String>{});

    for (final d in _extractImports(file.readAsStringSync())) {
      final target = _resolveLocal(rel, d.uri, packageName);
      if (target != null) {
        targets.add(target);
        final tgtLayer = _layerOf(target);
        if (srcLayer != tgtLayer) {
          final key = '$srcLayer|$tgtLayer';
          crossEdges[key] = (crossEdges[key] ?? 0) + 1;
        }
      }
      _checkRules(violations, rel, srcLayer, target, d.uri, d.line);
    }
  }

  _detectCycles(graph, violations);

  final adj = <String, List<String>>{};
  final nodes = graph.keys.toList()..sort();
  for (final n in nodes) {
    adj[n] = (graph[n] ?? const <String>{}).toList()..sort();
  }
  violations.sort((a, b) => a.sortKey.compareTo(b.sortKey));
  return _Report(files.length, layerCounts, crossEdges, adj, violations);
}

String _renderMarkdown(_Report r) {
  final out = StringBuffer()
    ..writeln('# Module Import Map (Generated)')
    ..writeln()
    ..writeln('> Generated deterministically by `tool/docs/generate_module_map.dart` (ADR-0005).')
    ..writeln()
    ..writeln('- **Source files scanned:** `${r.fileCount}`')
    ..writeln('- **Hexagonal layer violations:** `${r.violations.length}`')
    ..writeln()
    ..writeln('## Layer Summary')
    ..writeln()
    ..writeln('| Layer | File Count |')
    ..writeln('| --- | ---: |');

  final active = _layers.where((l) => (r.layerCounts[l] ?? 0) > 0).toList()..sort();
  for (final l in active) {
    out.writeln('| `$l` | ${r.layerCounts[l] ?? 0} |');
  }

  out
    ..writeln()
    ..writeln('## Cross-Layer Dependency Graph')
    ..writeln()
    ..writeln('```mermaid')
    ..writeln('flowchart LR');
  final edgeKeys = r.crossEdges.keys.toList()..sort();
  if (edgeKeys.isEmpty) {
    out.writeln('  none["No cross-layer edges"]');
  } else {
    for (final k in edgeKeys) {
      final p = k.split('|');
      out.writeln('  ${p[0]} -->|"${r.crossEdges[k] ?? 0}"| ${p[1]}');
    }
  }
  out
    ..writeln('```')
    ..writeln()
    ..writeln('## Cross-Layer Edges')
    ..writeln()
    ..writeln('| Source Layer | Target Layer | Imports |')
    ..writeln('| --- | --- | ---: |');
  for (final k in edgeKeys) {
    final p = k.split('|');
    out.writeln('| `${p[0]}` | `${p[1]}` | ${r.crossEdges[k] ?? 0} |');
  }

  out
    ..writeln()
    ..writeln('## Hexagonal Layer Violations')
    ..writeln();
  if (r.violations.isEmpty) {
    out.writeln('None detected.');
  } else {
    out
      ..writeln('| Rule | File | Line | Message |')
      ..writeln('| --- | --- | ---: | --- |');
    for (final v in r.violations) {
      out.writeln('| `${v.rule}` | `${v.file}` | ${v.line} | ${v.message} |');
    }
  }

  out
    ..writeln()
    ..writeln('## Module Adjacency (Lexicographical)')
    ..writeln();
  for (final e in r.adj.entries) {
    if (e.value.isNotEmpty) {
      out.writeln('- `${e.key}` -> ${e.value.map((t) => '`$t`').join(', ')}');
    }
  }
  return out.toString();
}

void _checkRules(
  List<_Violation> out,
  String src,
  String srcLayer,
  String? tgt,
  String uri,
  int line,
) {
  final toAdapters = tgt != null && tgt.startsWith('lib/adapters/');
  final toFeatures = tgt != null && tgt.startsWith('lib/features/');
  if (srcLayer == 'domain' &&
      (uri.startsWith('package:flutter/') ||
          uri.startsWith('package:drift/') ||
          uri.startsWith('package:dio/') ||
          toAdapters ||
          toFeatures)) {
    out.add(_Violation('ARCH-02', src, line, 'Domain must remain pure Dart: $uri'));
  }
  if (srcLayer == 'ports' && (uri.startsWith('package:flutter/') || toAdapters || toFeatures)) {
    out.add(_Violation('ARCH-02', src, line, 'Ports must remain pure Dart: $uri'));
  }
  if (src.startsWith('lib/core/ui/primitives/') &&
      (uri.startsWith('package:flutter_bloc/') ||
          uri.startsWith('package:get_it/') ||
          toFeatures ||
          toAdapters ||
          (tgt != null && tgt.startsWith('lib/ports/')))) {
    out.add(_Violation('ARCH-03', src, line, 'Core UI primitive must stay isolated: $uri'));
  }
  if (srcLayer == 'adapters' && (toFeatures || (tgt != null && tgt.startsWith('lib/core/ui/')))) {
    out.add(_Violation('ARCH-01', src, line, 'Adapter must not import UI/feature: $uri'));
  }
  if (srcLayer == 'features' && toAdapters) {
    out.add(_Violation('ARCH-01', src, line, 'Feature must depend on ports, not adapters: $uri'));
  }
  if (srcLayer == 'features' && toFeatures) {
    final sf = _featureOf(src);
    final tf = _featureOf(tgt);
    if (sf != null && tf != null && sf != tf) {
      out.add(_Violation('ARCH-04', src, line, 'Cross-feature import ($sf -> $tf): $uri'));
    }
  }
}

void _detectCycles(Map<String, Set<String>> graph, List<_Violation> out) {
  final state = <String, int>{};
  final stack = <String>[];
  final nodes = graph.keys.toList()..sort();

  void dfs(String node) {
    state[node] = 1;
    stack.add(node);
    final nextNodes = (graph[node] ?? const <String>{}).toList()..sort();
    for (final next in nextNodes) {
      if (!graph.containsKey(next)) {
        continue;
      }
      final st = state[next] ?? 0;
      if (st == 1) {
        final idx = stack.indexOf(next);
        final cycle = <String>[...stack.sublist(idx), next].join(' -> ');
        out.add(_Violation('ARCH-01', node, 1, 'Circular import detected: $cycle'));
      } else if (st == 0) {
        dfs(next);
      }
    }
    stack.removeLast();
    state[node] = 2;
  }

  for (final n in nodes) {
    if ((state[n] ?? 0) == 0) {
      dfs(n);
    }
  }
}

String _layerOf(String rel) {
  if (rel.startsWith('lib/domain/')) {
    return 'domain';
  }
  if (rel.startsWith('lib/ports/')) {
    return 'ports';
  }
  if (rel.startsWith('lib/core/')) {
    return 'core';
  }
  if (rel.startsWith('lib/adapters/')) {
    return 'adapters';
  }
  if (rel.startsWith('lib/features/')) {
    return 'features';
  }
  return 'app';
}

String? _featureOf(String rel) {
  if (!rel.startsWith('lib/features/')) {
    return null;
  }
  final parts = rel.split('/');
  return parts.length >= 4 ? parts[2] : null;
}

List<({String uri, int line})> _extractImports(String source) {
  final clean = _stripComments(source);
  final stmtRx = RegExp(r'^\s*(?:import|export|part(?!\s+of\b))\s+[^;]+;', multiLine: true);
  final quoteRx = RegExp('''['"]([^'"]+)['"]''');
  final results = <({String uri, int line})>[];
  for (final stmt in stmtRx.allMatches(clean)) {
    final body = stmt.group(0);
    if (body == null) {
      continue;
    }
    final line = _lineAt(clean, stmt.start);
    for (final q in quoteRx.allMatches(body)) {
      final uri = q.group(1);
      if (uri != null) {
        results.add((uri: uri, line: line));
      }
    }
  }
  return results;
}

String? _resolveLocal(String importer, String uri, String pkg) {
  if (uri.startsWith('dart:')) {
    return null;
  }
  if (uri.startsWith('package:$pkg/')) {
    return 'lib/${uri.substring('package:$pkg/'.length)}';
  }
  if (uri.startsWith('package:')) {
    return null;
  }
  final parts = _norm(importer).split('/')..removeLast();
  for (final seg in uri.split('/')) {
    if (seg.isEmpty || seg == '.') {
      continue;
    }
    if (seg == '..') {
      if (parts.isNotEmpty) {
        parts.removeLast();
      }
    } else {
      parts.add(seg);
    }
  }
  return parts.join('/');
}

String _stripComments(String src) {
  final out = StringBuffer();
  var i = 0;
  var inS = false;
  var inD = false;
  while (i < src.length) {
    final c = src[i];
    final n = i + 1 < src.length ? src[i + 1] : '';
    if (!inS && !inD && c == '/' && n == '/') {
      while (i < src.length && src[i] != '\n') {
        out.write(' ');
        i++;
      }
      continue;
    }
    if (!inS && !inD && c == '/' && n == '*') {
      out.write('  ');
      i += 2;
      while (i < src.length) {
        if (src[i] == '*' && i + 1 < src.length && src[i + 1] == '/') {
          out.write('  ');
          i += 2;
          break;
        }
        out.write(src[i] == '\n' ? '\n' : ' ');
        i++;
      }
      continue;
    }
    if (!inD && c == "'") {
      inS = !inS;
    }
    if (!inS && c == '"') {
      inD = !inD;
    }
    out.write(c);
    i++;
  }
  return out.toString();
}

int _lineAt(String text, int offset) {
  var line = 1;
  final end = offset < text.length ? offset : text.length;
  for (var i = 0; i < end; i++) {
    if (text.codeUnitAt(i) == 10) {
      line++;
    }
  }
  return line;
}

String _detectPackageName(String root) {
  final f = File('$root/pubspec.yaml');
  if (!f.existsSync()) {
    return 'aegistill_mpos';
  }
  return RegExp(r'^name:\s*([a-zA-Z0-9_]+)', multiLine: true)
          .firstMatch(f.readAsStringSync())
          ?.group(1) ??
      'aegistill_mpos';
}

String _arg(List<String> args, String prefix, String fallback) {
  for (final a in args) {
    if (a.startsWith(prefix)) {
      return a.substring(prefix.length);
    }
  }
  return fallback;
}

String _norm(String p) => p.replaceAll(r'\', '/').replaceAll(RegExp(r'/+$'), '');

String _relPath(String root, String full) {
  final r = _norm(root);
  final f = _norm(full);
  return f.startsWith('$r/') ? f.substring(r.length + 1) : f;
}

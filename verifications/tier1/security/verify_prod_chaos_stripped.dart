import 'dart:io';

import '../lib/gate_utils.dart';

/// SEC-01 (Tier 1): Transitive import graph check from lib/main_production.dart
/// confirming zero reachability to lib/features/chaos_console/ or
/// simulated/mock/sandbox/fake/stub adapters.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final entry = 'lib/main_production.dart';
  final violations = <GateViolation>[];

  if (!File('$root/$entry').existsSync()) {
    finishGate('SEC-01', violations);
  }

  // Build adjacency map for all Dart files under lib/
  final graph = <String, List<({String target, int line, String rawUri})>>{};
  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final edges = <({String target, int line, String rawUri})>[];
    for (final imp in extractImportDirectives(file.readAsStringSync())) {
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target != null) {
        edges.add((target: target, line: imp.line, rawUri: imp.uri));
      }
    }
    graph[rel] = edges;
  }

  final forbiddenRx = RegExp(
    r'(?:^lib/features/chaos_console/|'
    r'/(?:simulated|mock|sandbox|fake|stub)_[a-z0-9_]+\.dart$)',
  );
  final visited = <String>{entry};
  final queue = <({String node, List<String> chain})>[
    (node: entry, chain: [entry]),
  ];

  while (queue.isNotEmpty) {
    final current = queue.removeAt(0);
    final edges =
        graph[current.node] ??
        const <({String target, int line, String rawUri})>[];
    for (final edge in edges) {
      if (forbiddenRx.hasMatch(edge.target)) {
        final pathStr = [...current.chain, edge.target].join(' -> ');
        violations.add(
          GateViolation(
            ruleId: 'SEC-01',
            file: current.node,
            line: edge.line,
            message:
                'Production entrypoint transitively imports chaos/mock code: '
                '$pathStr',
          ),
        );
      } else if (!visited.contains(edge.target)) {
        visited.add(edge.target);
        queue.add((node: edge.target, chain: [...current.chain, edge.target]));
      }
    }
  }

  finishGate('SEC-01', violations);
}

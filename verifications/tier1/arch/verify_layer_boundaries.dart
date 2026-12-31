import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final graph = <String, Set<String>>{};

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final imports = extractImportDirectives(file.readAsStringSync());
    graph.putIfAbsent(rel, () => <String>{});

    for (final imp in imports) {
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target != null) {
        graph[rel]!.add(target);
      }
      final layer = sharedLayerPath(rel);
      final targetLayer = target == null ? null : sharedLayerPath(target);

      if (layer.startsWith('lib/adapters/')) {
        if (targetLayer != null &&
            (targetLayer.startsWith('lib/features/') || targetLayer.startsWith('lib/core/ui/'))) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-01',
              file: rel,
              line: imp.line,
              message: 'Adapter layer must not import UI/feature layer: ${imp.uri}',
            ),
          );
        }
      }
      if (layer.startsWith('lib/features/')) {
        if (targetLayer != null && targetLayer.startsWith('lib/adapters/')) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-01',
              file: rel,
              line: imp.line,
              message:
                  'Feature layer must depend on lib/ports/, never directly on lib/adapters/: ${imp.uri}',
            ),
          );
        }
      }
    }
  }

  final state = <String, int>{}; // 0=unvisited, 1=visiting, 2=done
  final stack = <String>[];

  void dfs(String node) {
    state[node] = 1;
    stack.add(node);
    for (final next in graph[node] ?? const <String>{}) {
      if (!graph.containsKey(next)) continue;
      final st = state[next] ?? 0;
      if (st == 1) {
        final idx = stack.indexOf(next);
        final cycle = [...stack.sublist(idx), next].join(' -> ');
        violations.add(
          GateViolation(
            ruleId: 'ARCH-01',
            file: node,
            line: 1,
            message: 'Circular import detected: $cycle',
          ),
        );
      } else if (st == 0) {
        dfs(next);
      }
    }
    stack.removeLast();
    state[node] = 2;
  }

  for (final node in graph.keys) {
    if ((state[node] ?? 0) == 0) dfs(node);
  }

  finishGate('ARCH-01', violations);
}

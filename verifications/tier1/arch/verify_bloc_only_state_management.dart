import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final cubitExtendsRx = RegExp(r'\bextends\s+Cubit\b');
  final controllerClassRx = RegExp(r'\bclass\s+\w*Controller\b');
  final setStateCallRx = RegExp(r'\bsetState\s*\(');
  final routeHostStateRx = RegExp(r'^\s*class\s+_\w*RouteHostState\b');
  final classDeclRx = RegExp(r'^\s*(?:abstract\s+)?(?:final\s+)?class\s+\w+');
  final blocUsageRx = RegExp(
    r'\b(?:BlocProvider|MultiBlocProvider|BlocBuilder|BlocListener|BlocConsumer)\b',
  );
  final blocTypeRx = RegExp(r'[A-Za-z0-9_]+Bloc\b');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final stripped = stripDartCommentsPreservingLines(file.readAsStringSync());
    final lines = stripped.split('\n');

    if (rel.endsWith('_cubit.dart')) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-10',
          file: rel,
          line: 1,
          message: 'Cubit files are disallowed; migrate *_cubit.dart to *_bloc.dart (ARCH-10).',
        ),
      );
    }

    final isFeatureApplication = RegExp(
      r'^lib/features/[^/]+/application/',
    ).hasMatch(sharedLayerPath(rel));
    final isAppMain = RegExp(r'^lib/main\w*\.dart$').hasMatch(rel);
    final isRouting = rel.startsWith('lib/core/routing/');

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (cubitExtendsRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-10',
            file: rel,
            line: i + 1,
            message: 'Use Bloc instead of Cubit for feature state management (ARCH-10).',
          ),
        );
      }
      if (isFeatureApplication && controllerClassRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-10',
            file: rel,
            line: i + 1,
            message:
                'Use Bloc instead of plain mutable *Controller classes in feature application/ (ARCH-10).',
          ),
        );
      }
      if (isAppMain && setStateCallRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-10',
            file: rel,
            line: i + 1,
            message: 'Use Bloc instead of setState in app entrypoints (ARCH-10).',
          ),
        );
      }
    }

    if (isRouting) {
      var inRouteHostState = false;
      var blockStartLine = 0;
      final blockLines = <String>[];

      void flushRouteHost() {
        if (!inRouteHostState) return;
        final hasBloc = blockLines.any((l) => blocUsageRx.hasMatch(l) || blocTypeRx.hasMatch(l));
        if (!hasBloc) {
          for (var j = 0; j < blockLines.length; j++) {
            if (setStateCallRx.hasMatch(blockLines[j])) {
              violations.add(
                GateViolation(
                  ruleId: 'ARCH-10',
                  file: rel,
                  line: blockStartLine + j + 1,
                  message:
                      'Route host uses setState without a Bloc; extract feature state into a Bloc (ARCH-10).',
                ),
              );
            }
          }
        }
        inRouteHostState = false;
        blockLines.clear();
      }

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (routeHostStateRx.hasMatch(line)) {
          flushRouteHost();
          inRouteHostState = true;
          blockStartLine = i;
          blockLines.add(line);
          continue;
        }
        if (inRouteHostState && classDeclRx.hasMatch(line)) {
          flushRouteHost();
          continue;
        }
        if (inRouteHostState) {
          blockLines.add(line);
        }
      }
      flushRouteHost();
    }
  }

  finishGate('ARCH-10', violations);
}

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  final stateClassRx = RegExp(
    r'\bclass\s+(SingleFlightNavGuard|SessionContext|AppRouteCoordinator|[A-Za-z0-9_]+(?:Coordinator|NavGuard|SessionContext))\b([^{]*)',
  );
  final duplicateSessionFieldRx = RegExp(
    r'^\s*(?:ShiftSession|Operator|TerminalConfig)\?\s+(?:activeShift|activeOperator|terminalConfig)\s*(?:;|=)',
  );

  for (final dir in const <String>['lib/core/routing', 'lib/core/utils']) {
    for (final file in listDartFiles(root, dir)) {
      final rel = toRelativePath(root, file.path);
      final stripped = stripDartCommentsPreservingLines(file.readAsStringSync());
      final lines = stripped.split('\n');

      var insideCoordinator = false;
      var braceDepth = 0;

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final match = stateClassRx.firstMatch(line);
        if (match != null) {
          final className = match.group(1)!;
          final headerTail = match.group(2) ?? '';
          if (!RegExp(r'\bextends\s+ChangeNotifier\b').hasMatch(headerTail)) {
            violations.add(
              GateViolation(
                ruleId: 'ARCH-12',
                file: rel,
                line: i + 1,
                message:
                    'App-wide/cross-route state class "$className" must extend ChangeNotifier (ARCH-12).',
              ),
            );
          }
          if (className == 'AppRouteCoordinator') {
            insideCoordinator = true;
            braceDepth = 0;
          }
        }

        if (insideCoordinator) {
          if (duplicateSessionFieldRx.hasMatch(line)) {
            violations.add(
              GateViolation(
                ruleId: 'ARCH-12',
                file: rel,
                line: i + 1,
                message:
                    'AppRouteCoordinator must not duplicate SessionContext fields; delegate to SessionContext (ARCH-12).',
              ),
            );
          }
          braceDepth += '{'.allMatches(line).length;
          braceDepth -= '}'.allMatches(line).length;
          if (line.contains('}') && braceDepth <= 0) {
            insideCoordinator = false;
          }
        }
      }
    }
  }

  finishGate('ARCH-12', violations);
}

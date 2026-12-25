import '../lib/gate_utils.dart';

/// STY-09: Requires `if (isClosed) return` (or `if (!isClosed)`) guard between an `await`
/// expression and a subsequent `emit(` inside async methods of `*_bloc.dart` / `*_cubit.dart`.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features').where((f) {
    final p = normalizePath(f.path);
    return p.endsWith('_bloc.dart') || p.endsWith('_cubit.dart');
  }).toList();

  final violations = <GateViolation>[];
  final awaitRx = RegExp(r'\bawait\b');
  final emitRx = RegExp(r'\bemit\s*\(');
  final closedGuardRx = RegExp(r'\bisClosed\b');
  final methodResetRx = RegExp(
    r'^\s*(Future|void|Stream|@override|[A-Za-z_][A-Za-z0-9_<>?]*\s+[a-z_][A-Za-z0-9_]*\s*\()',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    var sawAwaitSinceGuard = false;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (methodResetRx.hasMatch(line)) {
        sawAwaitSinceGuard = false;
      }
      if (closedGuardRx.hasMatch(line)) {
        sawAwaitSinceGuard = false;
      }
      if (emitRx.hasMatch(line) && sawAwaitSinceGuard) {
        violations.add(
          GateViolation(
            ruleId: 'STY-09',
            file: rel,
            line: i + 1,
            message:
                'emit() after await in BLoC/Cubit without an `isClosed` guard (add `if (isClosed) return;`).',
          ),
        );
        sawAwaitSinceGuard = false;
      }
      if (awaitRx.hasMatch(line)) {
        sawAwaitSinceGuard = true;
      }
    }
  }

  finishGate('STY-09', violations);
}

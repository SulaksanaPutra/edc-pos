import '../lib/gate_utils.dart';

/// STY-12: Prevents gateway adapters from calling `_resolveIdempotencyKey(` inside a request
/// body literal while also passing raw `idempotencyKey` to `_postPaymentAction` (which resolves
/// it a second time and generates mismatched header vs. body UUIDs on empty keys).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/adapters/gateway');
  final violations = <GateViolation>[];

  final bodyKeyResolveRx = RegExp(r"'idempotencyKey'\s*:\s*_resolveIdempotencyKey\(");

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (bodyKeyResolveRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'STY-12',
            file: rel,
            line: i + 1,
            message:
                'Resolve idempotencyKey once into a local variable and pass the same value to both header and body.',
          ),
        );
      }
    }
  }

  finishGate('STY-12', violations);
}

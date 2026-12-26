import '../lib/gate_utils.dart';

/// DB-02: Verifies CheckoutSagaCoordinator persists PaymentLeg(INITIATED) to WAL strictly before EDC/Gateway I/O.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/domain/usecases');
  final violations = <GateViolation>[];
  final walWriteRx = RegExp(r'\bwalRepository\.(?:insert|persist|record|write|save)\w*\s*\(');
  final externalIoRx = RegExp(
    r'\b(?:edcDriver|paymentGateway)\.(?:requestPayment|createQris|charge|authorize)\s*\(',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (!rel.contains('checkout_saga')) continue;
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');

    int? firstWalLine;
    int? firstIoLine;
    for (var i = 0; i < lines.length; i++) {
      if (firstWalLine == null && walWriteRx.hasMatch(lines[i])) firstWalLine = i + 1;
      if (firstIoLine == null && externalIoRx.hasMatch(lines[i])) firstIoLine = i + 1;
    }

    if (firstIoLine != null && (firstWalLine == null || firstWalLine > firstIoLine)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-02',
          file: rel,
          line: firstIoLine,
          message:
              'External EDC/Gateway I/O occurs before WAL persistence (WAL write must precede hardware/network I/O)',
        ),
      );
    }
  }

  finishGate('DB-02', violations);
}

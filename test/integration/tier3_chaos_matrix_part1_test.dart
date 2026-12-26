import 'package:aegistill_mpos/features/chaos_console/application/tier3_chaos_matrix_part1_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FM-01 through FM-09 pass with SUM(DR) == SUM(CR) ledger conservation', () {
    const runner = Tier3ChaosMatrixPart1Runner();
    final results = runner.runAll();

    expect(results.length, 9);
    for (final result in results) {
      expect(result.passed, isTrue, reason: result.failureModeId);
      expect(result.ledgerBalanced, isTrue, reason: result.failureModeId);
    }
  });
}

import 'package:aegistill_mpos/features/chaos_console/application/tier3_chaos_matrix_part2_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FM-10 through FM-19 pass with SUM(DR) == SUM(CR) ledger conservation', () {
    const runner = Tier3ChaosMatrixPart2Runner();
    final reports = runner.runAll();

    expect(reports.length, 10);
    for (final report in reports) {
      expect(report.passed, isTrue, reason: report.failureModeId);
      expect(report.ledgerBalanced, isTrue, reason: report.failureModeId);
    }
  });
}

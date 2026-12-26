import 'package:aegistill_mpos/features/supervisor_console/application/eod_reconciliation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = EodReconciliationEngine();

  test('computes per-rail 3-way matrix with N/A isolation and FM-19 missing RRNs', () {
    final rows = engine.reconcile(
      cardWalMinor: 300000,
      cardEdcMinor: 250000,
      cardAcquirerMinor: 250000,
      localCardRrns: const <String>{'RRN-01', 'RRN-02'},
      acquirerCardRrns: const <String>{'RRN-01'},
      qrisWalMinor: 120000,
      qrisAcquirerMinor: 120000,
      localQrisRrns: const <String>{'QR-01'},
      acquirerQrisRrns: const <String>{'QR-01'},
      cashWalMinor: 80000,
    );

    expect(rows[0].edcBatchMinor, 250000);
    expect(rows[0].varianceMinor, 50000);
    expect(rows[0].missingRrns, const <String>['RRN-02']);

    expect(rows[1].edcBatchMinor, isNull);
    expect(rows[1].varianceMinor, 0);

    expect(rows[2].edcBatchMinor, isNull);
    expect(rows[2].acquirerMinor, isNull);
    expect(engine.totalNetVarianceMinor(rows), 50000);
  });
}

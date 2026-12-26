import 'package:aegistill_mpos/features/supervisor_console/application/eod_rail_reconciliation.dart';

/// Pure-Dart per-rail 3-way EOD reconciliation engine & FM-19 diff builder (`#78`).
class EodReconciliationEngine {
  const EodReconciliationEngine();

  /// Computes per-rail 3-way rows without leaking Cash/QRIS totals into EDC Batch.
  List<EodRailReconciliation> reconcile({
    required int cardWalMinor,
    required int cardEdcMinor,
    required int cardAcquirerMinor,
    required Set<String> localCardRrns,
    required Set<String> acquirerCardRrns,
    required int qrisWalMinor,
    required int qrisAcquirerMinor,
    required Set<String> localQrisRrns,
    required Set<String> acquirerQrisRrns,
    required int cashWalMinor,
  }) {
    final missingCardRrns = <String>{
      ...localCardRrns.difference(acquirerCardRrns),
      ...acquirerCardRrns.difference(localCardRrns),
    }.toList()..sort();
    final missingQrisRrns = <String>{
      ...localQrisRrns.difference(acquirerQrisRrns),
      ...acquirerQrisRrns.difference(localQrisRrns),
    }.toList()..sort();

    return <EodRailReconciliation>[
      EodRailReconciliation(
        railLabel: 'EDC Card',
        localWalMinor: cardWalMinor,
        edcBatchMinor: cardEdcMinor,
        acquirerMinor: cardAcquirerMinor,
        missingRrns: missingCardRrns,
      ),
      EodRailReconciliation(
        railLabel: 'Dynamic QRIS / E-Wallet',
        localWalMinor: qrisWalMinor,
        edcBatchMinor: null,
        acquirerMinor: qrisAcquirerMinor,
        missingRrns: missingQrisRrns,
      ),
      EodRailReconciliation(
        railLabel: 'Cash',
        localWalMinor: cashWalMinor,
        edcBatchMinor: null,
        acquirerMinor: null,
        missingRrns: const <String>[],
      ),
    ];
  }

  /// Sum of absolute variances across all reconciled rails.
  int totalNetVarianceMinor(List<EodRailReconciliation> rows) {
    return rows.fold<int>(0, (sum, row) => sum + row.varianceMinor.abs());
  }
}

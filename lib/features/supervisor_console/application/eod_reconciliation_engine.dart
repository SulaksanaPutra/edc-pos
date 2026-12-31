import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/features/supervisor_console/application/eod_rail_reconciliation.dart';

final class EodReconciliationEngine {
  const EodReconciliationEngine();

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
        paymentMethod: PaymentMethodKind.edcCard,
        localWalMinor: cardWalMinor,
        edcBatchMinor: cardEdcMinor,
        acquirerMinor: cardAcquirerMinor,
        missingRrns: missingCardRrns,
      ),
      EodRailReconciliation(
        paymentMethod: PaymentMethodKind.qris,
        localWalMinor: qrisWalMinor,
        edcBatchMinor: null,
        acquirerMinor: qrisAcquirerMinor,
        missingRrns: missingQrisRrns,
      ),
      EodRailReconciliation(
        paymentMethod: PaymentMethodKind.cash,
        localWalMinor: cashWalMinor,
        edcBatchMinor: null,
        acquirerMinor: null,
        missingRrns: const <String>[],
      ),
    ];
  }

  int totalNetVarianceMinor(List<EodRailReconciliation> rows) {
    return rows.fold<int>(0, (sum, row) => sum + row.varianceMinor.abs());
  }
}

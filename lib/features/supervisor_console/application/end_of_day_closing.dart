import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals.dart';
import 'package:pos/features/supervisor_console/application/eod_reconciliation_engine.dart';

final class EndOfDayClosing {
  const EndOfDayClosing({required this.totals, required this.countedCash});

  final EndOfDayTotals totals;
  final Money countedCash;

  Money get _zero => Money.zero(countedCash.currency);

  Money get cashVariance => countedCash - totals.expectedCash;

  int get netRailVarianceMinor {
    const engine = EodReconciliationEngine();
    final terminalCard = totals.terminalCard ?? _zero;
    return engine.totalNetVarianceMinor(
      engine.reconcile(
        cardWalMinor: totals.cardSales.minor,
        cardEdcMinor: terminalCard.minor,
        cardAcquirerMinor: (totals.bankCard ?? _zero).minor,
        localCardRrns: const <String>{},
        acquirerCardRrns: const <String>{},
        qrisWalMinor: totals.digitalSales.minor,
        qrisAcquirerMinor: (totals.bankDigital ?? _zero).minor,
        localQrisRrns: const <String>{},
        acquirerQrisRrns: const <String>{},
        cashWalMinor: totals.cashSales.minor,
      ),
    );
  }

  bool get needsApproval =>
      !totals.hasAllSources || netRailVarianceMinor != 0 || !cashVariance.isZero;

  EodReconciliation toReconciliation({
    required ShiftSession shift,
    required int closedAtServerMs,
    StructuredReasonCode? reasonCode,
    String? supervisorId,
  }) {
    final terminalCard = totals.terminalCard ?? _zero;
    final bankCard = totals.bankCard ?? _zero;
    final bankDigital = totals.bankDigital ?? _zero;
    final cardVariance = totals.cardSales - bankCard;
    return EodReconciliation(
      id: 'eod-${shift.id}',
      shiftId: shift.id,
      batchNumber: shift.batchNumber,
      cardWalTotalMinor: totals.cardSales,
      cardEdcTotalMinor: terminalCard,
      cardAcquirerTotalMinor: bankCard,
      cardVarianceMinor: cardVariance.isZero ? totals.cardSales - terminalCard : cardVariance,
      qrisWalletWalTotalMinor: totals.digitalSales,
      qrisWalletAcquirerTotalMinor: bankDigital,
      qrisWalletVarianceMinor: totals.digitalSales - bankDigital,
      expectedCashMinor: totals.expectedCash,
      countedCashMinor: countedCash,
      cashVarianceMinor: cashVariance,
      overrideReasonCode: reasonCode,
      approvedBySupervisorId: supervisorId,
      auditPackHash: Sha256Hasher.digestHex(
        <Object>[
          shift.id,
          shift.batchNumber,
          totals.cardSales.minor,
          terminalCard.minor,
          bankCard.minor,
          totals.digitalSales.minor,
          bankDigital.minor,
          totals.expectedCash.minor,
          countedCash.minor,
          closedAtServerMs,
          for (final leg in totals.paidLegs) '${leg.id}:${leg.amountMinor.minor}',
        ].join('|'),
      ),
      closedAtServerMs: closedAtServerMs,
    );
  }
}

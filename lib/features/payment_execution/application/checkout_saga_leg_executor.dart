import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/features/payment_execution/application/code_payment_collector.dart';
import 'package:pos/features/payment_execution/application/split_payment_code.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class CheckoutSagaLegExecutor {
  CheckoutSagaLegExecutor({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required EdcDriverPort edcDriver,
    required DualClock dualClock,
    Duration codeTickInterval = const Duration(seconds: 1),
  }) : _edcDriver = edcDriver,
       _dualClock = dualClock,
       _codeCollector = CodePaymentCollector(
         walRepository: walRepository,
         paymentGateway: paymentGateway,
         dualClock: dualClock,
         tickInterval: codeTickInterval,
       );

  final EdcDriverPort _edcDriver;
  final DualClock _dualClock;
  final CodePaymentCollector _codeCollector;
  bool _isCardSaleRunning = false;

  void checkCode() => _codeCollector.requestCheck();

  Future<void> cancelPayment() async {
    _codeCollector.cancel();
    await _cancelCardSale();
  }

  Future<void> close() async {
    _codeCollector.close();
    await _cancelCardSale();
  }

  Future<void> _cancelCardSale() async {
    if (_isCardSaleRunning) await _edcDriver.cancelActiveSale();
  }

  Future<PaymentLeg> captureLeg({
    required PaymentLeg leg,
    required void Function(SplitPaymentCode code) onCode,
  }) async {
    if (leg.tenderType == TenderType.cash) {
      return PaymentLegFsm.applyTransition(
        leg: leg,
        next: PaymentLegState.paid,
        incomingSeq: leg.serverEventSeq + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      );
    }
    if (leg.tenderType == TenderType.edcCard) {
      EdcFrame? lastFrame;
      _isCardSaleRunning = true;
      try {
        await for (final frame in _edcDriver.startSale(
          idempotencyKey: leg.idempotencyKey,
          amountMinor: leg.amountMinor,
        )) {
          lastFrame = frame;
        }
      } finally {
        _isCardSaleRunning = false;
      }
      return PaymentLegFsm.applyTransition(
        leg: leg,
        next: switch (lastFrame?.phase) {
          EdcTerminalPhase.approved => PaymentLegState.paid,
          EdcTerminalPhase.declined ||
          EdcTerminalPhase.earlyChipPull ||
          EdcTerminalPhase.nfcClash => PaymentLegState.failed,
          EdcTerminalPhase.idle ||
          EdcTerminalPhase.waitingForCard ||
          EdcTerminalPhase.readingChip ||
          EdcTerminalPhase.authorizing ||
          EdcTerminalPhase.disconnected ||
          null => PaymentLegState.unknownTimeout,
        },
        incomingSeq: leg.serverEventSeq + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      ).copyWith(
        approvalCode: lastFrame?.approvalCode ?? leg.approvalCode,
        maskedPan: lastFrame?.maskedPan ?? leg.maskedPan,
        cardTokenHash: lastFrame?.cardTokenHash ?? leg.cardTokenHash,
      );
    }
    return _codeCollector.collect(leg: leg, onCode: onCode);
  }
}

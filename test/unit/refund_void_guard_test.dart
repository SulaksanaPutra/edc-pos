import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/fsm/refund_void_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ShiftSession buildShift(BatchStatus batchStatus) {
    return ShiftSession(
      id: '01950000-0000-7000-8000-000000000010',
      terminalId: 'TERM-01',
      batchNumber: 1,
      batchStatus: batchStatus,
      ownerOperatorId: '01950000-0000-7000-8000-000000000011',
      activeOperatorId: '01950000-0000-7000-8000-000000000011',
      openingFloatMinor: 500000,
      status: ShiftStatus.open,
      openedAtServerMs: 1735000000000,
      openedAtMonotonicMs: 1000,
    );
  }

  PaymentLeg buildLeg(PaymentLegState state) {
    return PaymentLeg(
      id: '01950000-0000-7000-8000-000000000020',
      orderId: '01950000-0000-7000-8000-000000000030',
      legIndex: 0,
      idempotencyKey: '01950000-0000-7000-8000-000000000021',
      tenderType: TenderType.edcCard,
      amountMinor: 100000,
      fsmState: state,
      fsmRank: state.rank,
      serverEventSeq: 2,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
  }

  Order buildOrder({int refundableRemainingMinor = 100000}) {
    return Order(
      id: '01950000-0000-7000-8000-000000000030',
      receiptNumber: 'RCP-0001',
      shiftId: '01950000-0000-7000-8000-000000000010',
      operatorId: '01950000-0000-7000-8000-000000000011',
      subtotalMinor: 100000,
      discountMode: DiscountMode.none,
      discountMinor: 0,
      netTaxableMinor: 100000,
      taxMinor: 0,
      cashRoundingMinor: 0,
      mdrMinor: 0,
      totalMinor: 100000,
      refundableRemainingMinor: refundableRemainingMinor,
      status: OrderStatus.paid,
      version: 1,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
  }

  group('RefundVoidGuard mutual exclusion (FIN-07)', () {
    test('exposes Void only when batch is OPEN and Refund only when SETTLED', () {
      expect(
        RefundVoidGuard.allowedActionForBatch(BatchStatus.open),
        equals(ReversalAction.voidTransaction),
      );
      expect(
        RefundVoidGuard.isActionEnabled(
          batchStatus: BatchStatus.open,
          action: ReversalAction.voidTransaction,
        ),
        isTrue,
      );
      expect(
        RefundVoidGuard.isActionEnabled(
          batchStatus: BatchStatus.open,
          action: ReversalAction.issueRefund,
        ),
        isFalse,
      );

      expect(
        RefundVoidGuard.allowedActionForBatch(BatchStatus.settled),
        equals(ReversalAction.issueRefund),
      );
      expect(
        RefundVoidGuard.isActionEnabled(
          batchStatus: BatchStatus.settled,
          action: ReversalAction.issueRefund,
        ),
        isTrue,
      );
      expect(
        RefundVoidGuard.isActionEnabled(
          batchStatus: BatchStatus.settled,
          action: ReversalAction.voidTransaction,
        ),
        isFalse,
      );
    });

    test('allows Void on PAID leg in OPEN batch and rejects in SETTLED batch', () {
      final openOk = RefundVoidGuard.validateVoid(
        shift: buildShift(BatchStatus.open),
        leg: buildLeg(PaymentLegState.paid),
      );
      expect(openOk.isAllowed, isTrue);

      final settledBlocked = RefundVoidGuard.validateVoid(
        shift: buildShift(BatchStatus.settled),
        leg: buildLeg(PaymentLegState.settled),
      );
      expect(settledBlocked.isAllowed, isFalse);
      expect(settledBlocked.errorCode, equals('ERR_VOID_BATCH_SETTLED'));
    });

    test('validates post-settlement Refund bounds on SETTLED legs', () {
      final settledShift = buildShift(BatchStatus.settled);
      final settledLeg = buildLeg(PaymentLegState.settled);
      final order = buildOrder(refundableRemainingMinor: 60000);

      final openBlocked = RefundVoidGuard.validateRefund(
        shift: buildShift(BatchStatus.open),
        leg: settledLeg,
        order: order,
        refundAmountMinor: 50000,
      );
      expect(openBlocked.isAllowed, isFalse);
      expect(openBlocked.errorCode, equals('ERR_REFUND_BATCH_OPEN'));

      final nonPositive = RefundVoidGuard.validateRefund(
        shift: settledShift,
        leg: settledLeg,
        order: order,
        refundAmountMinor: 0,
      );
      expect(nonPositive.isAllowed, isFalse);
      expect(nonPositive.errorCode, equals('ERR_REFUND_AMOUNT_NON_POSITIVE'));

      final exceeds = RefundVoidGuard.validateRefund(
        shift: settledShift,
        leg: settledLeg,
        order: order,
        refundAmountMinor: 60001,
      );
      expect(exceeds.isAllowed, isFalse);
      expect(exceeds.errorCode, equals('ERR_REFUND_EXCEEDS_REMAINING'));

      final valid = RefundVoidGuard.validateRefund(
        shift: settledShift,
        leg: settledLeg,
        order: order,
        refundAmountMinor: 60000,
      );
      expect(valid.isAllowed, isTrue);
    });
  });
}

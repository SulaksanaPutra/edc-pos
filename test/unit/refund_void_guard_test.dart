import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/refund_void_guard.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  ShiftSession buildShift(BatchStatus batchStatus) {
    return ShiftSession(
      id: '01950000-0000-7000-8000-000000000010',
      terminalId: 'TERM-01',
      batchNumber: 1,
      batchStatus: batchStatus,
      ownerOperatorId: '01950000-0000-7000-8000-000000000011',
      activeOperatorId: '01950000-0000-7000-8000-000000000011',
      openingFloatMinor: const Money(500000, idr),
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
      amountMinor: const Money(100000, idr),
      fsmState: state,
      fsmRank: state.rank,
      serverEventSeq: 2,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
  }

  Order buildOrder({int refundableRemainingMinor = 100000}) {
    return Order(
      tax: idrTax,
      id: '01950000-0000-7000-8000-000000000030',
      receiptNumber: 'RCP-0001',
      shiftId: '01950000-0000-7000-8000-000000000010',
      operatorId: '01950000-0000-7000-8000-000000000011',
      subtotalMinor: const Money(100000, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: const Money(100000, idr),
      taxMinor: zeroIdr,
      cashRoundingMinor: zeroIdr,
      mdrMinor: zeroIdr,
      totalMinor: const Money(100000, idr),
      refundableRemainingMinor: Money(refundableRemainingMinor, idr),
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
        refundAmountMinor: const Money(50000, idr),
      );
      expect(openBlocked.isAllowed, isFalse);
      expect(openBlocked.errorCode, equals('ERR_REFUND_BATCH_OPEN'));

      final nonPositive = RefundVoidGuard.validateRefund(
        shift: settledShift,
        leg: settledLeg,
        order: order,
        refundAmountMinor: zeroIdr,
      );
      expect(nonPositive.isAllowed, isFalse);
      expect(nonPositive.errorCode, equals('ERR_REFUND_AMOUNT_NON_POSITIVE'));

      final exceeds = RefundVoidGuard.validateRefund(
        shift: settledShift,
        leg: settledLeg,
        order: order,
        refundAmountMinor: const Money(60001, idr),
      );
      expect(exceeds.isAllowed, isFalse);
      expect(exceeds.errorCode, equals('ERR_REFUND_EXCEEDS_REMAINING'));

      final valid = RefundVoidGuard.validateRefund(
        shift: settledShift,
        leg: settledLeg,
        order: order,
        refundAmountMinor: const Money(60000, idr),
      );
      expect(valid.isAllowed, isTrue);
    });
  });
}

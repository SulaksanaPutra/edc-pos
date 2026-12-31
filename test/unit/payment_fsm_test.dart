import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/fsm_transition_exception.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  const expectedMatrix = <PaymentLegState, Set<PaymentLegState>>{
    PaymentLegState.initiated: <PaymentLegState>{PaymentLegState.inFlight, PaymentLegState.expired},
    PaymentLegState.inFlight: <PaymentLegState>{
      PaymentLegState.held,
      PaymentLegState.unknownTimeout,
      PaymentLegState.paid,
      PaymentLegState.failed,
      PaymentLegState.expired,
    },
    PaymentLegState.held: <PaymentLegState>{
      PaymentLegState.paid,
      PaymentLegState.compensating,
      PaymentLegState.reversed,
    },
    PaymentLegState.unknownTimeout: <PaymentLegState>{
      PaymentLegState.paid,
      PaymentLegState.compensating,
      PaymentLegState.reversed,
      PaymentLegState.failed,
      PaymentLegState.expired,
    },
    PaymentLegState.compensating: <PaymentLegState>{
      PaymentLegState.reversed,
      PaymentLegState.failed,
    },
    PaymentLegState.paid: <PaymentLegState>{PaymentLegState.settled, PaymentLegState.reversed},
    PaymentLegState.settled: <PaymentLegState>{},
    PaymentLegState.reversed: <PaymentLegState>{},
    PaymentLegState.failed: <PaymentLegState>{},
    PaymentLegState.expired: <PaymentLegState>{},
  };

  PaymentLeg buildLeg({required PaymentLegState state, int seq = 1}) {
    return PaymentLeg(
      id: '01950000-0000-7000-8000-000000000001',
      orderId: '01950000-0000-7000-8000-000000000002',
      legIndex: 0,
      idempotencyKey: '01950000-0000-7000-8000-000000000003',
      tenderType: TenderType.edcCard,
      amountMinor: const Money(50000, idr),
      fsmState: state,
      fsmRank: state.rank,
      serverEventSeq: seq,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
  }

  group('PaymentLegFsm full transition matrix (FIN-04)', () {
    test('matches all 100 (current, next) cells when batch is OPEN', () {
      for (final current in PaymentLegState.values) {
        final allowed = expectedMatrix[current] ?? const <PaymentLegState>{};
        expect(PaymentLegFsm.permittedNextStates(current), equals(allowed));
        for (final next in PaymentLegState.values) {
          final expected = allowed.contains(next);
          final actual = PaymentLegFsm.canTransition(
            current: current,
            next: next,
            currentSeq: 1,
            incomingSeq: 2,
            batchStatus: BatchStatus.open,
          );
          expect(
            actual,
            equals(expected),
            reason: '${current.wireValue} -> ${next.wireValue} (OPEN)',
          );
        }
      }
    });

    test('rejects PAID -> REVERSED when batch is SETTLED or null', () {
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.paid,
          next: PaymentLegState.reversed,
          currentSeq: 2,
          incomingSeq: 3,
          batchStatus: BatchStatus.settled,
        ),
        isFalse,
      );
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.paid,
          next: PaymentLegState.reversed,
          currentSeq: 2,
          incomingSeq: 3,
        ),
        isFalse,
      );
      expect(
        () => PaymentLegFsm.assertTransition(
          current: PaymentLegState.paid,
          next: PaymentLegState.reversed,
          currentSeq: 2,
          incomingSeq: 3,
          batchStatus: BatchStatus.settled,
        ),
        throwsA(isA<FsmTransitionException>()),
      );
    });

    test('rejects all terminal exits (rank >= 100)', () {
      const terminals = <PaymentLegState>[
        PaymentLegState.settled,
        PaymentLegState.reversed,
        PaymentLegState.failed,
        PaymentLegState.expired,
      ];
      for (final terminal in terminals) {
        expect(terminal.rank, equals(100));
        for (final next in PaymentLegState.values) {
          expect(
            PaymentLegFsm.canTransition(
              current: terminal,
              next: next,
              currentSeq: 1,
              incomingSeq: 99,
              batchStatus: BatchStatus.open,
            ),
            isFalse,
          );
        }
      }
    });

    test('rejects stale/out-of-order incomingSeq <= currentSeq', () {
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.inFlight,
          next: PaymentLegState.paid,
          currentSeq: 5,
          incomingSeq: 5,
        ),
        isFalse,
      );
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.inFlight,
          next: PaymentLegState.paid,
          currentSeq: 5,
          incomingSeq: 4,
        ),
        isFalse,
      );
    });

    test('rejects regressive IN_FLIGHT/UNKNOWN_TIMEOUT/HELD after PAID', () {
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.paid,
          next: PaymentLegState.inFlight,
          currentSeq: 3,
          incomingSeq: 4,
          batchStatus: BatchStatus.open,
        ),
        isFalse,
      );
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.paid,
          next: PaymentLegState.unknownTimeout,
          currentSeq: 3,
          incomingSeq: 4,
          batchStatus: BatchStatus.open,
        ),
        isFalse,
      );
      expect(
        PaymentLegFsm.canTransition(
          current: PaymentLegState.paid,
          next: PaymentLegState.held,
          currentSeq: 3,
          incomingSeq: 4,
          batchStatus: BatchStatus.open,
        ),
        isFalse,
      );
    });

    test('applyTransition returns updated leg with new rank and seq', () {
      final leg = buildLeg(state: PaymentLegState.initiated);
      final updated = PaymentLegFsm.applyTransition(
        leg: leg,
        next: PaymentLegState.inFlight,
        incomingSeq: 2,
        updatedAtServerMs: 1735000001000,
      );
      expect(updated.fsmState, equals(PaymentLegState.inFlight));
      expect(updated.fsmRank, equals(10));
      expect(updated.serverEventSeq, equals(2));
      expect(updated.updatedAtServerMs, equals(1735000001000));
      expect(leg.fsmState, equals(PaymentLegState.initiated));
    });
  });
}

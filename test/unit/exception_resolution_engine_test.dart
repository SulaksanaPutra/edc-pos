import 'package:aegistill_mpos/features/supervisor_console/application/exception_resolution_engine.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/exception_resolution_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'ExceptionResolutionEngine enforces supervisor ID, reason code, and lateQris double-payment guard',
    () {
      final missingSup = ExceptionResolutionEngine.evaluateResolution(
        type: ExceptionResolutionType.pendingAutoReversal,
        supervisorOperatorId: '',
        structuredReasonCode: 'RETRY_REVERSAL',
        originalIdempotencyKey: 'idem-68',
      );
      expect(missingSup.allowed, isFalse);
      expect(missingSup.errorCode, 'ERR_SUPERVISOR_REQUIRED');

      final doublePayBlocked = ExceptionResolutionEngine.evaluateResolution(
        type: ExceptionResolutionType.lateQris,
        supervisorOperatorId: 'SUP-01',
        structuredReasonCode: 'LATE_QRIS_ATTACH',
        originalIdempotencyKey: 'idem-qris',
        attachToOrder: true,
        targetOrderHasPaidOrSettledLeg: true,
      );
      expect(doublePayBlocked.allowed, isFalse);
      expect(doublePayBlocked.errorCode, 'ERR_DOUBLE_PAYMENT_GUARD');

      final retryAllowed = ExceptionResolutionEngine.evaluateResolution(
        type: ExceptionResolutionType.stuckCompensation,
        supervisorOperatorId: 'SUP-01',
        structuredReasonCode: 'RETRY_COMPENSATION',
        originalIdempotencyKey: 'idem-leg-1',
      );
      expect(retryAllowed.allowed, isTrue);
      expect(retryAllowed.requiresBalancedOffsettingJournal, isTrue);
      expect(retryAllowed.reusedIdempotencyKey, 'idem-leg-1');

      final eodAck = ExceptionResolutionEngine.evaluateResolution(
        type: ExceptionResolutionType.eodMismatch,
        supervisorOperatorId: 'SUP-01',
        structuredReasonCode: 'EOD_VARIANCE_APPROVED',
        originalIdempotencyKey: 'idem-eod',
      );
      expect(eodAck.allowed, isTrue);
      expect(eodAck.requiresBalancedOffsettingJournal, isFalse);
    },
  );
}

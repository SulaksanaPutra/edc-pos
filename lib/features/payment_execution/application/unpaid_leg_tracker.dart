import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class UnpaidLegTracker {
  UnpaidLegTracker({required WalRepositoryPort walRepository, required DualClock clock})
    : _walRepository = walRepository,
      _clock = clock;

  final WalRepositoryPort _walRepository;
  final DualClock _clock;
  void Function(Object error, StackTrace stackTrace)? onError;
  PaymentLeg? leg;

  Future<void> saveReference(String? gatewayIntentId) async {
    final updated = leg?.copyWith(gatewayIntentId: gatewayIntentId);
    if (updated == null || gatewayIntentId == null) {
      return;
    }
    leg = updated;
    await _update(updated);
  }

  Future<void> closeIfUnpaid(PaymentLegState result) async {
    final unpaid = leg;
    if (unpaid == null || (result != PaymentLegState.failed && result != PaymentLegState.expired)) {
      return;
    }
    leg = null;
    await _update(
      PaymentLegFsm.applyTransition(
        leg: unpaid,
        next: result,
        incomingSeq: unpaid.serverEventSeq + 1,
        updatedAtServerMs: _clock.serverSyncedMs,
      ),
    );
  }

  Future<void> _update(PaymentLeg leg) async {
    try {
      await _walRepository.updatePaymentLeg(leg);
    } on Object catch (error, stackTrace) {
      onError?.call(error, stackTrace);
    }
  }
}

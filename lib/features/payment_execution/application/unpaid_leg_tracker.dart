import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/ledger/unpaid_code_canceller.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class UnpaidLegTracker {
  UnpaidLegTracker({required WalRepositoryPort walRepository, required DualClock clock})
    : _walRepository = walRepository,
      _clock = clock;

  final WalRepositoryPort _walRepository;
  final DualClock _clock;
  void Function(Object error, StackTrace stackTrace)? onError;
  PaymentLeg? leg;
  String? _cancellingKey;

  bool isCancelling(String idempotencyKey) => _cancellingKey == idempotencyKey;

  Future<void> saveReference(String? gatewayIntentId) async {
    final updated = leg?.copyWith(gatewayIntentId: gatewayIntentId);
    if (updated == null || gatewayIntentId == null) {
      return;
    }
    leg = updated;
    await _guard(_walRepository.updatePaymentLeg(updated));
  }

  Future<void> closeIfUnpaid(PaymentLegState result) async {
    final unpaid = leg;
    if (unpaid == null || (result != PaymentLegState.failed && result != PaymentLegState.expired)) {
      return;
    }
    leg = null;
    await _guard(
      SinglePaymentCompleter(_walRepository).closeUnpaidLeg(
        PaymentLegFsm.applyTransition(
          leg: unpaid,
          next: result,
          incomingSeq: unpaid.serverEventSeq + 1,
          updatedAtServerMs: _clock.serverSyncedMs,
        ),
      ),
    );
  }

  Future<GatewayPaymentResult> cancelCode(PaymentGatewayPort paymentGateway) async {
    final unpaid = leg;
    if (unpaid == null) {
      return const GatewayPaymentResult(state: PaymentLegState.failed, serverEventSeq: 0);
    }
    _cancellingKey = unpaid.idempotencyKey;
    var result = const GatewayPaymentResult(
      state: PaymentLegState.unknownTimeout,
      serverEventSeq: 0,
    );
    try {
      result = await UnpaidCodeCanceller(
        walRepository: _walRepository,
        paymentGateway: paymentGateway,
      ).cancel(unpaid);
    } on Object catch (error, stackTrace) {
      onError?.call(error, stackTrace);
    }
    if (result.state != PaymentLegState.failed) {
      _cancellingKey = null;
    }
    await closeIfUnpaid(result.state);
    return result;
  }

  Future<void> _guard(Future<void> save) async {
    try {
      await save;
    } on Object catch (error, stackTrace) {
      onError?.call(error, stackTrace);
    }
  }
}

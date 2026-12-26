import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_engine.dart';
import 'package:aegistill_mpos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:equatable/equatable.dart';

/// Immutable state for `CheckoutSagaBloc` (`#45`).
final class CheckoutSagaState extends Equatable {
  const CheckoutSagaState({
    this.status = CheckoutSagaStatus.idle,
    this.order,
    this.legs = const <PaymentLeg>[],
    this.activeLegIndex = 0,
    this.ledgerEntries = const <LedgerEntry>[],
    this.lastLedgerHash = LedgerJournalEngine.genesisHash,
    this.rejectedEventCount = 0,
    this.errorMessage,
  });

  final CheckoutSagaStatus status;
  final Order? order;
  final List<PaymentLeg> legs;
  final int activeLegIndex;
  final List<LedgerEntry> ledgerEntries;
  final String lastLedgerHash;
  final int rejectedEventCount;
  final String? errorMessage;

  int get paidTotalMinor => legs
      .where((leg) => leg.fsmState == PaymentLegState.paid)
      .fold<int>(0, (sum, leg) => sum + leg.amountMinor);

  bool get isFullyPaid {
    final currentOrder = order;
    if (currentOrder == null || legs.isEmpty) {
      return false;
    }
    return legs.every((leg) => leg.fsmState == PaymentLegState.paid) &&
        paidTotalMinor == currentOrder.totalMinor;
  }

  CheckoutSagaState copyWith({
    CheckoutSagaStatus? status,
    Order? order,
    List<PaymentLeg>? legs,
    int? activeLegIndex,
    List<LedgerEntry>? ledgerEntries,
    String? lastLedgerHash,
    int? rejectedEventCount,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CheckoutSagaState(
      status: status ?? this.status,
      order: order ?? this.order,
      legs: legs ?? this.legs,
      activeLegIndex: activeLegIndex ?? this.activeLegIndex,
      ledgerEntries: ledgerEntries ?? this.ledgerEntries,
      lastLedgerHash: lastLedgerHash ?? this.lastLedgerHash,
      rejectedEventCount: rejectedEventCount ?? this.rejectedEventCount,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    order,
    legs,
    activeLegIndex,
    ledgerEntries,
    lastLedgerHash,
    rejectedEventCount,
    errorMessage,
  ];
}

import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/application/split_payment_code.dart';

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
    this.paymentCode,
  });

  final CheckoutSagaStatus status;
  final Order? order;
  final List<PaymentLeg> legs;
  final int activeLegIndex;
  final List<LedgerEntry> ledgerEntries;
  final String lastLedgerHash;
  final int rejectedEventCount;
  final Notice? errorMessage;
  final SplitPaymentCode? paymentCode;

  int get paidTotalMinor => legs
      .where((leg) => leg.fsmState == PaymentLegState.paid)
      .fold<int>(0, (sum, leg) => sum + leg.amountMinor.minor);

  bool get canStart =>
      (status == CheckoutSagaStatus.ready || status == CheckoutSagaStatus.failed) &&
      legs.isNotEmpty &&
      legs.every((leg) => leg.fsmState == PaymentLegState.initiated || leg.fsmState.isCollected);

  bool get isSafeToStartOver => legs.every(
    (leg) => switch (leg.fsmState) {
      PaymentLegState.initiated ||
      PaymentLegState.failed ||
      PaymentLegState.expired ||
      PaymentLegState.reversed => true,
      PaymentLegState.inFlight ||
      PaymentLegState.held ||
      PaymentLegState.unknownTimeout ||
      PaymentLegState.compensating ||
      PaymentLegState.paid ||
      PaymentLegState.settled => false,
    },
  );

  bool get isFullyPaid {
    final currentOrder = order;
    if (currentOrder == null || legs.isEmpty) {
      return false;
    }
    return legs.every((leg) => leg.fsmState == PaymentLegState.paid) &&
        paidTotalMinor == currentOrder.totalMinor.minor;
  }

  CheckoutSagaState copyWith({
    CheckoutSagaStatus? status,
    Order? order,
    List<PaymentLeg>? legs,
    int? activeLegIndex,
    List<LedgerEntry>? ledgerEntries,
    String? lastLedgerHash,
    int? rejectedEventCount,
    Notice? errorMessage,
    bool clearErrorMessage = false,
    SplitPaymentCode? paymentCode,
    bool clearPaymentCode = false,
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
      paymentCode: clearPaymentCode ? null : (paymentCode ?? this.paymentCode),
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
    paymentCode,
  ];
}

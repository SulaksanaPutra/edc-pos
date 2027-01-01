import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

final class SplitPaymentCode extends Equatable {
  const SplitPaymentCode({
    required this.tenderType,
    required this.amount,
    required this.value,
    required this.remainingTtlMs,
    required this.canCheckStatus,
    this.bank,
    this.isCancelling = false,
  });

  final TenderType tenderType;
  final Money amount;
  final String value;
  final String? bank;
  final int remainingTtlMs;
  final bool canCheckStatus;
  final bool isCancelling;

  @override
  List<Object?> get props => <Object?>[
    tenderType,
    amount,
    value,
    bank,
    remainingTtlMs,
    canCheckStatus,
    isCancelling,
  ];
}

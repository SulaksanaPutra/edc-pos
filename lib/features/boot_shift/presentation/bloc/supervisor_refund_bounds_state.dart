import 'package:equatable/equatable.dart';

final class SupervisorRefundBounds extends Equatable {
  const SupervisorRefundBounds({required this.maxRefundableMinor, int? initialAmountMinor})
    : assert(maxRefundableMinor > 0, 'maxRefundableMinor must be positive'),
      initialAmountMinor = initialAmountMinor ?? maxRefundableMinor;

  final int maxRefundableMinor;
  final int initialAmountMinor;

  bool isWithinBounds(int amountMinor) => amountMinor > 0 && amountMinor <= maxRefundableMinor;

  @override
  List<Object?> get props => <Object?>[maxRefundableMinor, initialAmountMinor];
}

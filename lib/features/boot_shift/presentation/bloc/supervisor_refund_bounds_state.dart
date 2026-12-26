import 'package:equatable/equatable.dart';

/// Optional integer IDR refund bounds for `SupervisorElevationModal`.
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

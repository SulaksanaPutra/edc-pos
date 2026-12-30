import 'package:equatable/equatable.dart';

final class PaymentRailAvailability extends Equatable {
  const PaymentRailAvailability({required this.visible, required this.enabled, this.subtitle});

  static const PaymentRailAvailability hidden = PaymentRailAvailability(
    visible: false,
    enabled: false,
  );

  static const PaymentRailAvailability available = PaymentRailAvailability(
    visible: true,
    enabled: true,
  );

  final bool visible;
  final bool enabled;
  final String? subtitle;

  @override
  List<Object?> get props => <Object?>[visible, enabled, subtitle];
}

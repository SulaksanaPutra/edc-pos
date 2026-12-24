import 'package:equatable/equatable.dart';

/// Pure domain cart line item handed from register to payment execution.
final class CheckoutCartLine extends Equatable {
  const CheckoutCartLine({
    required this.id,
    required this.sku,
    required this.name,
    required this.unitPriceMinor,
    required this.quantity,
    this.catalogItemId,
    this.customNote,
  });

  final String id;
  final String? catalogItemId;
  final String sku;
  final String name;
  final int unitPriceMinor;
  final int quantity;
  final String? customNote;

  int get lineTotalMinor => unitPriceMinor * quantity;

  @override
  List<Object?> get props => <Object?>[
    id,
    catalogItemId,
    sku,
    name,
    unitPriceMinor,
    quantity,
    customNote,
  ];
}

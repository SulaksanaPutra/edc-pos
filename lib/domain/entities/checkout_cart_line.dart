import 'package:equatable/equatable.dart';
import 'package:pos/domain/value_objects/money.dart';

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
  final Money unitPriceMinor;
  final int quantity;
  final String? customNote;

  Money get lineTotalMinor => unitPriceMinor * quantity;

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

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class BookingLineItem extends Equatable {
  const BookingLineItem({
    required this.sku,
    required this.name,
    required this.unitPriceMinor,
    required this.quantity,
    this.catalogItemId,
    this.customNote,
  });

  factory BookingLineItem.fromJson(Map<String, Object?> json, Currency currency) {
    final sku = _optNonEmptyString(json, 'sku') ?? 'BOOKING-ITEM';
    final name = _req<String>(json, 'name').trim();
    if (name.isEmpty) {
      throw const FormatException('Missing or invalid name');
    }
    final unitPriceMinor = _req<int>(json, 'unitPriceMinor');
    final quantity = _opt<int>(json, 'quantity') ?? 1;
    if (unitPriceMinor < 0 || quantity <= 0) {
      throw const FormatException('Invalid unitPriceMinor or quantity');
    }
    return BookingLineItem(
      sku: sku,
      name: name,
      unitPriceMinor: Money(unitPriceMinor, currency),
      quantity: quantity,
      catalogItemId: _optNonEmptyString(json, 'catalogItemId'),
      customNote: _optNonEmptyString(json, 'customNote'),
    );
  }

  final String? catalogItemId;
  final String sku;
  final String name;
  final Money unitPriceMinor;
  final int quantity;
  final String? customNote;

  Money get lineTotalMinor => unitPriceMinor * quantity;

  Map<String, Object?> toJson() => <String, Object?>{
    'catalogItemId': catalogItemId,
    'sku': sku,
    'name': name,
    'unitPriceMinor': unitPriceMinor.minor,
    'quantity': quantity,
    'customNote': customNote,
  };

  @override
  List<Object?> get props => <Object?>[
    catalogItemId,
    sku,
    name,
    unitPriceMinor,
    quantity,
    customNote,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

T? _opt<T>(Map<String, Object?> json, String key) => json[key] == null ? null : _req<T>(json, key);

String? _optNonEmptyString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

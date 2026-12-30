import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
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

  factory BookingLineItem.fromJson(Map<String, Object?> json) {
    final sku = _optionalString(json, 'sku') ?? 'BOOKING-ITEM';
    final name = _requireString(json, 'name');
    final unitPriceMinor = _requireInt(json, 'unitPriceMinor');
    final quantity = _optionalInt(json, 'quantity') ?? 1;
    return BookingLineItem(
      sku: sku,
      name: name,
      unitPriceMinor: Money(unitPriceMinor >= 0 ? unitPriceMinor : 0),
      quantity: quantity > 0 ? quantity : 1,
      catalogItemId: _optionalString(json, 'catalogItemId'),
      customNote: _optionalString(json, 'customNote'),
    );
  }

  final String? catalogItemId;
  final String sku;
  final String name;
  final Money unitPriceMinor;
  final int quantity;
  final String? customNote;

  Money get lineTotalMinor => unitPriceMinor * quantity;

  static String _requireString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    throw FormatException('Missing or invalid $key');
  }

  static String? _optionalString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  static int _requireInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int) {
      return value;
    }
    throw FormatException('Missing or invalid $key');
  }

  static int? _optionalInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int) {
      return value;
    }
    return null;
  }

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

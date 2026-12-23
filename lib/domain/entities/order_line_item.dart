import 'package:equatable/equatable.dart';

class OrderLineItem extends Equatable {
  const OrderLineItem({
    required this.id,
    required this.orderId,
    required this.sku,
    required this.name,
    required this.unitPriceMinor,
    required this.quantity,
    required this.lineTotalMinor,
    this.catalogItemId,
    this.customNote,
  });

  factory OrderLineItem.fromJson(Map<String, Object?> json) {
    return OrderLineItem(
      id: _req<String>(json, 'id'),
      orderId: _req<String>(json, 'orderId'),
      catalogItemId: json['catalogItemId'] as String?,
      sku: _req<String>(json, 'sku'),
      name: _req<String>(json, 'name'),
      unitPriceMinor: _req<int>(json, 'unitPriceMinor'),
      quantity: _req<int>(json, 'quantity'),
      lineTotalMinor: _req<int>(json, 'lineTotalMinor'),
      customNote: json['customNote'] as String?,
    );
  }

  final String id;
  final String orderId;
  final String? catalogItemId;
  final String sku;
  final String name;
  final int unitPriceMinor;
  final int quantity;
  final int lineTotalMinor;
  final String? customNote;

  OrderLineItem copyWith({
    String? id,
    String? orderId,
    String? catalogItemId,
    String? sku,
    String? name,
    int? unitPriceMinor,
    int? quantity,
    int? lineTotalMinor,
    String? customNote,
  }) {
    return OrderLineItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      catalogItemId: catalogItemId ?? this.catalogItemId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      quantity: quantity ?? this.quantity,
      lineTotalMinor: lineTotalMinor ?? this.lineTotalMinor,
      customNote: customNote ?? this.customNote,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'orderId': orderId,
      'catalogItemId': catalogItemId,
      'sku': sku,
      'name': name,
      'unitPriceMinor': unitPriceMinor,
      'quantity': quantity,
      'lineTotalMinor': lineTotalMinor,
      'customNote': customNote,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      orderId,
      catalogItemId,
      sku,
      name,
      unitPriceMinor,
      quantity,
      lineTotalMinor,
      customNote,
    ];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

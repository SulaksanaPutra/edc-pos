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

  factory OrderLineItem.fromJson(Map<String, dynamic> json) {
    return OrderLineItem(
      id: json['id'] as String,
      orderId: json['orderId'] as String,
      catalogItemId: json['catalogItemId'] as String?,
      sku: json['sku'] as String,
      name: json['name'] as String,
      unitPriceMinor: json['unitPriceMinor'] as int,
      quantity: json['quantity'] as int,
      lineTotalMinor: json['lineTotalMinor'] as int,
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

  Map<String, dynamic> toJson() {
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
  List<Object?> get props => <Object?>[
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

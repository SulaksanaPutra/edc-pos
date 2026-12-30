import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/value_objects/money.dart';

final class Order extends Equatable {
  const Order({
    required this.id,
    required this.receiptNumber,
    required this.shiftId,
    required this.operatorId,
    required this.subtotalMinor,
    required this.discountMode,
    required this.discountMinor,
    required this.netTaxableMinor,
    required this.taxMinor,
    required this.cashRoundingMinor,
    required this.mdrMinor,
    required this.totalMinor,
    required this.refundableRemainingMinor,
    required this.status,
    required this.version,
    required this.createdAtServerMs,
    required this.updatedAtServerMs,
    this.note,
  });

  factory Order.fromJson(Map<String, Object?> json) {
    return Order(
      id: _req<String>(json, 'id'),
      receiptNumber: _req<String>(json, 'receiptNumber'),
      shiftId: _req<String>(json, 'shiftId'),
      operatorId: _req<String>(json, 'operatorId'),
      note: json['note'] as String?,
      subtotalMinor: Money(_req<int>(json, 'subtotalMinor')),
      discountMode: DiscountMode.fromWireValue(_req<String>(json, 'discountMode')),
      discountMinor: Money(_req<int>(json, 'discountMinor')),
      netTaxableMinor: Money(_req<int>(json, 'netTaxableMinor')),
      taxMinor: Money(_req<int>(json, 'taxMinor')),
      cashRoundingMinor: Money(_req<int>(json, 'cashRoundingMinor')),
      mdrMinor: Money(_req<int>(json, 'mdrMinor')),
      totalMinor: Money(_req<int>(json, 'totalMinor')),
      refundableRemainingMinor: Money(_req<int>(json, 'refundableRemainingMinor')),
      status: OrderStatus.fromWireValue(_req<String>(json, 'status')),
      version: _req<int>(json, 'version'),
      createdAtServerMs: _req<int>(json, 'createdAtServerMs'),
      updatedAtServerMs: _req<int>(json, 'updatedAtServerMs'),
    );
  }

  final String id;
  final String receiptNumber;
  final String shiftId;
  final String operatorId;
  final String? note;
  final Money subtotalMinor;
  final DiscountMode discountMode;
  final Money discountMinor;
  final Money netTaxableMinor;
  final Money taxMinor;
  final Money cashRoundingMinor;
  final Money mdrMinor;
  final Money totalMinor;
  final Money refundableRemainingMinor;
  final OrderStatus status;
  final int version;
  final int createdAtServerMs;
  final int updatedAtServerMs;

  Order copyWith({
    String? id,
    String? receiptNumber,
    String? shiftId,
    String? operatorId,
    String? note,
    Money? subtotalMinor,
    DiscountMode? discountMode,
    Money? discountMinor,
    Money? netTaxableMinor,
    Money? taxMinor,
    Money? cashRoundingMinor,
    Money? mdrMinor,
    Money? totalMinor,
    Money? refundableRemainingMinor,
    OrderStatus? status,
    int? version,
    int? createdAtServerMs,
    int? updatedAtServerMs,
  }) {
    return Order(
      id: id ?? this.id,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      shiftId: shiftId ?? this.shiftId,
      operatorId: operatorId ?? this.operatorId,
      note: note ?? this.note,
      subtotalMinor: subtotalMinor ?? this.subtotalMinor,
      discountMode: discountMode ?? this.discountMode,
      discountMinor: discountMinor ?? this.discountMinor,
      netTaxableMinor: netTaxableMinor ?? this.netTaxableMinor,
      taxMinor: taxMinor ?? this.taxMinor,
      cashRoundingMinor: cashRoundingMinor ?? this.cashRoundingMinor,
      mdrMinor: mdrMinor ?? this.mdrMinor,
      totalMinor: totalMinor ?? this.totalMinor,
      refundableRemainingMinor: refundableRemainingMinor ?? this.refundableRemainingMinor,
      status: status ?? this.status,
      version: version ?? this.version,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      updatedAtServerMs: updatedAtServerMs ?? this.updatedAtServerMs,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'receiptNumber': receiptNumber,
      'shiftId': shiftId,
      'operatorId': operatorId,
      'note': note,
      'subtotalMinor': subtotalMinor.minor,
      'discountMode': discountMode.wireValue,
      'discountMinor': discountMinor.minor,
      'netTaxableMinor': netTaxableMinor.minor,
      'taxMinor': taxMinor.minor,
      'cashRoundingMinor': cashRoundingMinor.minor,
      'mdrMinor': mdrMinor.minor,
      'totalMinor': totalMinor.minor,
      'refundableRemainingMinor': refundableRemainingMinor.minor,
      'status': status.wireValue,
      'version': version,
      'createdAtServerMs': createdAtServerMs,
      'updatedAtServerMs': updatedAtServerMs,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      receiptNumber,
      shiftId,
      operatorId,
      note,
      subtotalMinor,
      discountMode,
      discountMinor,
      netTaxableMinor,
      taxMinor,
      cashRoundingMinor,
      mdrMinor,
      totalMinor,
      refundableRemainingMinor,
      status,
      version,
      createdAtServerMs,
      updatedAtServerMs,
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

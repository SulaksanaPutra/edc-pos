import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:equatable/equatable.dart';

class Order extends Equatable {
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

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      receiptNumber: json['receiptNumber'] as String,
      shiftId: json['shiftId'] as String,
      operatorId: json['operatorId'] as String,
      note: json['note'] as String?,
      subtotalMinor: json['subtotalMinor'] as int,
      discountMode: DiscountMode.fromWireValue(json['discountMode'] as String),
      discountMinor: json['discountMinor'] as int,
      netTaxableMinor: json['netTaxableMinor'] as int,
      taxMinor: json['taxMinor'] as int,
      cashRoundingMinor: json['cashRoundingMinor'] as int,
      mdrMinor: json['mdrMinor'] as int,
      totalMinor: json['totalMinor'] as int,
      refundableRemainingMinor: json['refundableRemainingMinor'] as int,
      status: OrderStatus.fromWireValue(json['status'] as String),
      version: json['version'] as int,
      createdAtServerMs: json['createdAtServerMs'] as int,
      updatedAtServerMs: json['updatedAtServerMs'] as int,
    );
  }

  final String id;
  final String receiptNumber;
  final String shiftId;
  final String operatorId;
  final String? note;
  final int subtotalMinor;
  final DiscountMode discountMode;
  final int discountMinor;
  final int netTaxableMinor;
  final int taxMinor;
  final int cashRoundingMinor;
  final int mdrMinor;
  final int totalMinor;
  final int refundableRemainingMinor;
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
    int? subtotalMinor,
    DiscountMode? discountMode,
    int? discountMinor,
    int? netTaxableMinor,
    int? taxMinor,
    int? cashRoundingMinor,
    int? mdrMinor,
    int? totalMinor,
    int? refundableRemainingMinor,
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

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'id': id,
      'receiptNumber': receiptNumber,
      'shiftId': shiftId,
      'operatorId': operatorId,
      'note': note,
      'subtotalMinor': subtotalMinor,
      'discountMode': discountMode.wireValue,
      'discountMinor': discountMinor,
      'netTaxableMinor': netTaxableMinor,
      'taxMinor': taxMinor,
      'cashRoundingMinor': cashRoundingMinor,
      'mdrMinor': mdrMinor,
      'totalMinor': totalMinor,
      'refundableRemainingMinor': refundableRemainingMinor,
      'status': status.wireValue,
      'version': version,
      'createdAtServerMs': createdAtServerMs,
      'updatedAtServerMs': updatedAtServerMs,
    };
  }

  @override
  List<Object?> get props => <Object?>[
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

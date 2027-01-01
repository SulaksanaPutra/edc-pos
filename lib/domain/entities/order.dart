import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/value_objects/currency.dart';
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
    required this.tax,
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
    this.heldCoupon,
    this.heldBooking,
    this.resellerId,
    this.resellerBooking,
    this.depositPaidMinor,
  }) : assert(
         (shiftId == null) != (resellerId == null),
         'An order belongs to either a shift or a reseller.',
       );

  factory Order.fromJson(Map<String, Object?> json, Currency currency) {
    final heldCoupon = _opt<Map<String, Object?>>(json, 'heldCoupon');
    final heldBooking = _opt<Map<String, Object?>>(json, 'heldBooking');
    final resellerBooking = _opt<Map<String, Object?>>(json, 'resellerBooking');
    final depositPaidMinor = _opt<int>(json, 'depositPaidMinor');
    final shiftId = _opt<String>(json, 'shiftId');
    final resellerId = _opt<String>(json, 'resellerId');
    if ((shiftId == null) == (resellerId == null)) {
      throw const FormatException('An order needs either a shiftId or a resellerId');
    }
    return Order(
      id: _req<String>(json, 'id'),
      receiptNumber: _req<String>(json, 'receiptNumber'),
      shiftId: shiftId,
      resellerId: resellerId,
      resellerBooking: resellerBooking == null
          ? null
          : ResellerBookingRequest.fromJson(resellerBooking, currency),
      operatorId: _req<String>(json, 'operatorId'),
      note: json['note'] as String?,
      heldCoupon: heldCoupon == null ? null : AppliedCoupon.fromJson(heldCoupon, currency),
      heldBooking: heldBooking == null ? null : Booking.fromJson(heldBooking, currency),
      subtotalMinor: Money(_req<int>(json, 'subtotalMinor'), currency),
      discountMode: DiscountMode.fromWireValue(_req<String>(json, 'discountMode')),
      discountMinor: Money(_req<int>(json, 'discountMinor'), currency),
      netTaxableMinor: Money(_req<int>(json, 'netTaxableMinor'), currency),
      tax: TaxRule.fromJson(_req<Map<String, Object?>>(json, 'tax')),
      taxMinor: Money(_req<int>(json, 'taxMinor'), currency),
      cashRoundingMinor: Money(_req<int>(json, 'cashRoundingMinor'), currency),
      mdrMinor: Money(_req<int>(json, 'mdrMinor'), currency),
      depositPaidMinor: depositPaidMinor == null ? null : Money(depositPaidMinor, currency),
      totalMinor: Money(_req<int>(json, 'totalMinor'), currency),
      refundableRemainingMinor: Money(_req<int>(json, 'refundableRemainingMinor'), currency),
      status: OrderStatus.fromWireValue(_req<String>(json, 'status')),
      version: _req<int>(json, 'version'),
      createdAtServerMs: _req<int>(json, 'createdAtServerMs'),
      updatedAtServerMs: _req<int>(json, 'updatedAtServerMs'),
    );
  }

  final String id;
  final String receiptNumber;
  final String? shiftId;
  final String? resellerId;
  final ResellerBookingRequest? resellerBooking;
  final String operatorId;
  final String? note;
  final AppliedCoupon? heldCoupon;
  final Booking? heldBooking;
  final Money subtotalMinor;
  final DiscountMode discountMode;
  final Money discountMinor;
  final Money netTaxableMinor;
  final TaxRule tax;
  final Money taxMinor;
  final Money cashRoundingMinor;
  final Money mdrMinor;
  final Money? depositPaidMinor;
  final Money totalMinor;
  final Money refundableRemainingMinor;
  final OrderStatus status;
  final int version;
  final int createdAtServerMs;
  final int updatedAtServerMs;

  Order copyWith({
    String? id,
    String? receiptNumber,
    String? operatorId,
    String? note,
    AppliedCoupon? heldCoupon,
    Booking? heldBooking,
    Money? subtotalMinor,
    DiscountMode? discountMode,
    Money? discountMinor,
    Money? netTaxableMinor,
    TaxRule? tax,
    Money? taxMinor,
    Money? cashRoundingMinor,
    Money? mdrMinor,
    Money? depositPaidMinor,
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
      shiftId: shiftId,
      resellerId: resellerId,
      resellerBooking: resellerBooking,
      operatorId: operatorId ?? this.operatorId,
      note: note ?? this.note,
      heldCoupon: heldCoupon ?? this.heldCoupon,
      heldBooking: heldBooking ?? this.heldBooking,
      subtotalMinor: subtotalMinor ?? this.subtotalMinor,
      discountMode: discountMode ?? this.discountMode,
      discountMinor: discountMinor ?? this.discountMinor,
      netTaxableMinor: netTaxableMinor ?? this.netTaxableMinor,
      tax: tax ?? this.tax,
      taxMinor: taxMinor ?? this.taxMinor,
      cashRoundingMinor: cashRoundingMinor ?? this.cashRoundingMinor,
      mdrMinor: mdrMinor ?? this.mdrMinor,
      depositPaidMinor: depositPaidMinor ?? this.depositPaidMinor,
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
      'resellerId': resellerId,
      'resellerBooking': resellerBooking?.toJson(),
      'operatorId': operatorId,
      'note': note,
      'heldCoupon': heldCoupon?.toJson(),
      'heldBooking': heldBooking?.toJson(),
      'subtotalMinor': subtotalMinor.minor,
      'discountMode': discountMode.wireValue,
      'discountMinor': discountMinor.minor,
      'netTaxableMinor': netTaxableMinor.minor,
      'tax': tax.toJson(),
      'taxMinor': taxMinor.minor,
      'cashRoundingMinor': cashRoundingMinor.minor,
      'mdrMinor': mdrMinor.minor,
      'depositPaidMinor': depositPaidMinor?.minor,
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
      resellerId,
      resellerBooking,
      operatorId,
      note,
      heldCoupon,
      heldBooking,
      subtotalMinor,
      discountMode,
      discountMinor,
      netTaxableMinor,
      tax,
      taxMinor,
      cashRoundingMinor,
      mdrMinor,
      depositPaidMinor,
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

T? _opt<T>(Map<String, Object?> json, String key) => json[key] == null ? null : _req<T>(json, key);

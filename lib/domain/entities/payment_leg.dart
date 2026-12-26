import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:equatable/equatable.dart';

class PaymentLeg extends Equatable {
  const PaymentLeg({
    required this.id,
    required this.orderId,
    required this.legIndex,
    required this.idempotencyKey,
    required this.tenderType,
    required this.amountMinor,
    required this.fsmState,
    required this.fsmRank,
    required this.serverEventSeq,
    required this.createdAtServerMs,
    required this.updatedAtServerMs,
    this.cashTenderedMinor,
    this.cashChangeMinor,
    this.edcReference,
    this.approvalCode,
    this.maskedPan,
    this.cardTokenHash,
    this.gatewayIntentId,
    this.batchId,
    this.printCount = 0,
    this.expiresAtMonotonicMs,
  });

  factory PaymentLeg.fromJson(Map<String, Object?> json) {
    return PaymentLeg(
      id: _req<String>(json, 'id'),
      orderId: _req<String>(json, 'orderId'),
      legIndex: _req<int>(json, 'legIndex'),
      idempotencyKey: _req<String>(json, 'idempotencyKey'),
      tenderType: TenderType.fromWireValue(_req<String>(json, 'tenderType')),
      amountMinor: _req<int>(json, 'amountMinor'),
      cashTenderedMinor: json['cashTenderedMinor'] as int?,
      cashChangeMinor: json['cashChangeMinor'] as int?,
      fsmState: PaymentLegState.fromWireValue(_req<String>(json, 'fsmState')),
      fsmRank: _req<int>(json, 'fsmRank'),
      serverEventSeq: _req<int>(json, 'serverEventSeq'),
      edcReference: json['edcReference'] as String?,
      approvalCode: json['approvalCode'] as String?,
      maskedPan: json['maskedPan'] as String?,
      cardTokenHash: json['cardTokenHash'] as String?,
      gatewayIntentId: json['gatewayIntentId'] as String?,
      batchId: json['batchId'] as String?,
      printCount: (json['printCount'] as int?) ?? 0,
      expiresAtMonotonicMs: json['expiresAtMonotonicMs'] as int?,
      createdAtServerMs: _req<int>(json, 'createdAtServerMs'),
      updatedAtServerMs: _req<int>(json, 'updatedAtServerMs'),
    );
  }

  final String id;
  final String orderId;
  final int legIndex;
  final String idempotencyKey;
  final TenderType tenderType;
  final int amountMinor;
  final int? cashTenderedMinor;
  final int? cashChangeMinor;
  final PaymentLegState fsmState;
  final int fsmRank;
  final int serverEventSeq;
  final String? edcReference;
  final String? approvalCode;
  final String? maskedPan;
  final String? cardTokenHash;
  final String? gatewayIntentId;
  final String? batchId;
  final int printCount;
  final int? expiresAtMonotonicMs;
  final int createdAtServerMs;
  final int updatedAtServerMs;

  PaymentLeg copyWith({
    String? id,
    String? orderId,
    int? legIndex,
    String? idempotencyKey,
    TenderType? tenderType,
    int? amountMinor,
    int? cashTenderedMinor,
    int? cashChangeMinor,
    PaymentLegState? fsmState,
    int? fsmRank,
    int? serverEventSeq,
    String? edcReference,
    String? approvalCode,
    String? maskedPan,
    String? cardTokenHash,
    String? gatewayIntentId,
    String? batchId,
    int? printCount,
    int? expiresAtMonotonicMs,
    int? createdAtServerMs,
    int? updatedAtServerMs,
  }) {
    return PaymentLeg(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      legIndex: legIndex ?? this.legIndex,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      tenderType: tenderType ?? this.tenderType,
      amountMinor: amountMinor ?? this.amountMinor,
      cashTenderedMinor: cashTenderedMinor ?? this.cashTenderedMinor,
      cashChangeMinor: cashChangeMinor ?? this.cashChangeMinor,
      fsmState: fsmState ?? this.fsmState,
      fsmRank: fsmRank ?? this.fsmRank,
      serverEventSeq: serverEventSeq ?? this.serverEventSeq,
      edcReference: edcReference ?? this.edcReference,
      approvalCode: approvalCode ?? this.approvalCode,
      maskedPan: maskedPan ?? this.maskedPan,
      cardTokenHash: cardTokenHash ?? this.cardTokenHash,
      gatewayIntentId: gatewayIntentId ?? this.gatewayIntentId,
      batchId: batchId ?? this.batchId,
      printCount: printCount ?? this.printCount,
      expiresAtMonotonicMs: expiresAtMonotonicMs ?? this.expiresAtMonotonicMs,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      updatedAtServerMs: updatedAtServerMs ?? this.updatedAtServerMs,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'orderId': orderId,
      'legIndex': legIndex,
      'idempotencyKey': idempotencyKey,
      'tenderType': tenderType.wireValue,
      'amountMinor': amountMinor,
      'cashTenderedMinor': cashTenderedMinor,
      'cashChangeMinor': cashChangeMinor,
      'fsmState': fsmState.wireValue,
      'fsmRank': fsmRank,
      'serverEventSeq': serverEventSeq,
      'edcReference': edcReference,
      'approvalCode': approvalCode,
      'maskedPan': maskedPan,
      'cardTokenHash': cardTokenHash,
      'gatewayIntentId': gatewayIntentId,
      'batchId': batchId,
      'printCount': printCount,
      'expiresAtMonotonicMs': expiresAtMonotonicMs,
      'createdAtServerMs': createdAtServerMs,
      'updatedAtServerMs': updatedAtServerMs,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      orderId,
      legIndex,
      idempotencyKey,
      tenderType,
      amountMinor,
      cashTenderedMinor,
      cashChangeMinor,
      fsmState,
      fsmRank,
      serverEventSeq,
      edcReference,
      approvalCode,
      maskedPan,
      cardTokenHash,
      gatewayIntentId,
      batchId,
      printCount,
      expiresAtMonotonicMs,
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

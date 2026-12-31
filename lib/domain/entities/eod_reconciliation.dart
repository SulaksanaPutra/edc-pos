import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class EodReconciliation extends Equatable {
  const EodReconciliation({
    required this.id,
    required this.shiftId,
    required this.batchNumber,
    required this.cardWalTotalMinor,
    required this.cardEdcTotalMinor,
    required this.cardAcquirerTotalMinor,
    required this.cardVarianceMinor,
    required this.qrisWalletWalTotalMinor,
    required this.qrisWalletAcquirerTotalMinor,
    required this.qrisWalletVarianceMinor,
    required this.expectedCashMinor,
    required this.countedCashMinor,
    required this.cashVarianceMinor,
    required this.auditPackHash,
    required this.closedAtServerMs,
    this.overrideReasonCode,
    this.approvedBySupervisorId,
  });

  factory EodReconciliation.fromJson(Map<String, Object?> json, Currency currency) {
    final rawReason = json['overrideReasonCode'] as String?;
    return EodReconciliation(
      id: _req<String>(json, 'id'),
      shiftId: _req<String>(json, 'shiftId'),
      batchNumber: _req<int>(json, 'batchNumber'),
      cardWalTotalMinor: Money(_req<int>(json, 'cardWalTotalMinor'), currency),
      cardEdcTotalMinor: Money(_req<int>(json, 'cardEdcTotalMinor'), currency),
      cardAcquirerTotalMinor: Money(_req<int>(json, 'cardAcquirerTotalMinor'), currency),
      cardVarianceMinor: Money(_req<int>(json, 'cardVarianceMinor'), currency),
      qrisWalletWalTotalMinor: Money(_req<int>(json, 'qrisWalletWalTotalMinor'), currency),
      qrisWalletAcquirerTotalMinor: Money(
        _req<int>(json, 'qrisWalletAcquirerTotalMinor'),
        currency,
      ),
      qrisWalletVarianceMinor: Money(_req<int>(json, 'qrisWalletVarianceMinor'), currency),
      expectedCashMinor: Money(_req<int>(json, 'expectedCashMinor'), currency),
      countedCashMinor: Money(_req<int>(json, 'countedCashMinor'), currency),
      cashVarianceMinor: Money(_req<int>(json, 'cashVarianceMinor'), currency),
      overrideReasonCode: rawReason == null ? null : StructuredReasonCode.fromWireValue(rawReason),
      approvedBySupervisorId: json['approvedBySupervisorId'] as String?,
      auditPackHash: _req<String>(json, 'auditPackHash'),
      closedAtServerMs: _req<int>(json, 'closedAtServerMs'),
    );
  }

  final String id;
  final String shiftId;
  final int batchNumber;
  final Money cardWalTotalMinor;
  final Money cardEdcTotalMinor;
  final Money cardAcquirerTotalMinor;
  final Money cardVarianceMinor;
  final Money qrisWalletWalTotalMinor;
  final Money qrisWalletAcquirerTotalMinor;
  final Money qrisWalletVarianceMinor;
  final Money expectedCashMinor;
  final Money countedCashMinor;
  final Money cashVarianceMinor;
  final StructuredReasonCode? overrideReasonCode;
  final String? approvedBySupervisorId;
  final String auditPackHash;
  final int closedAtServerMs;

  EodReconciliation copyWith({
    String? id,
    String? shiftId,
    int? batchNumber,
    Money? cardWalTotalMinor,
    Money? cardEdcTotalMinor,
    Money? cardAcquirerTotalMinor,
    Money? cardVarianceMinor,
    Money? qrisWalletWalTotalMinor,
    Money? qrisWalletAcquirerTotalMinor,
    Money? qrisWalletVarianceMinor,
    Money? expectedCashMinor,
    Money? countedCashMinor,
    Money? cashVarianceMinor,
    StructuredReasonCode? overrideReasonCode,
    String? approvedBySupervisorId,
    String? auditPackHash,
    int? closedAtServerMs,
  }) {
    return EodReconciliation(
      id: id ?? this.id,
      shiftId: shiftId ?? this.shiftId,
      batchNumber: batchNumber ?? this.batchNumber,
      cardWalTotalMinor: cardWalTotalMinor ?? this.cardWalTotalMinor,
      cardEdcTotalMinor: cardEdcTotalMinor ?? this.cardEdcTotalMinor,
      cardAcquirerTotalMinor: cardAcquirerTotalMinor ?? this.cardAcquirerTotalMinor,
      cardVarianceMinor: cardVarianceMinor ?? this.cardVarianceMinor,
      qrisWalletWalTotalMinor: qrisWalletWalTotalMinor ?? this.qrisWalletWalTotalMinor,
      qrisWalletAcquirerTotalMinor:
          qrisWalletAcquirerTotalMinor ?? this.qrisWalletAcquirerTotalMinor,
      qrisWalletVarianceMinor: qrisWalletVarianceMinor ?? this.qrisWalletVarianceMinor,
      expectedCashMinor: expectedCashMinor ?? this.expectedCashMinor,
      countedCashMinor: countedCashMinor ?? this.countedCashMinor,
      cashVarianceMinor: cashVarianceMinor ?? this.cashVarianceMinor,
      overrideReasonCode: overrideReasonCode ?? this.overrideReasonCode,
      approvedBySupervisorId: approvedBySupervisorId ?? this.approvedBySupervisorId,
      auditPackHash: auditPackHash ?? this.auditPackHash,
      closedAtServerMs: closedAtServerMs ?? this.closedAtServerMs,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'shiftId': shiftId,
      'batchNumber': batchNumber,
      'cardWalTotalMinor': cardWalTotalMinor.minor,
      'cardEdcTotalMinor': cardEdcTotalMinor.minor,
      'cardAcquirerTotalMinor': cardAcquirerTotalMinor.minor,
      'cardVarianceMinor': cardVarianceMinor.minor,
      'qrisWalletWalTotalMinor': qrisWalletWalTotalMinor.minor,
      'qrisWalletAcquirerTotalMinor': qrisWalletAcquirerTotalMinor.minor,
      'qrisWalletVarianceMinor': qrisWalletVarianceMinor.minor,
      'expectedCashMinor': expectedCashMinor.minor,
      'countedCashMinor': countedCashMinor.minor,
      'cashVarianceMinor': cashVarianceMinor.minor,
      'overrideReasonCode': overrideReasonCode?.wireValue,
      'approvedBySupervisorId': approvedBySupervisorId,
      'auditPackHash': auditPackHash,
      'closedAtServerMs': closedAtServerMs,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      shiftId,
      batchNumber,
      cardWalTotalMinor,
      cardEdcTotalMinor,
      cardAcquirerTotalMinor,
      cardVarianceMinor,
      qrisWalletWalTotalMinor,
      qrisWalletAcquirerTotalMinor,
      qrisWalletVarianceMinor,
      expectedCashMinor,
      countedCashMinor,
      cashVarianceMinor,
      overrideReasonCode,
      approvedBySupervisorId,
      auditPackHash,
      closedAtServerMs,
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

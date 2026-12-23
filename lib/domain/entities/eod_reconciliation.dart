import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:equatable/equatable.dart';

class EodReconciliation extends Equatable {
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

  factory EodReconciliation.fromJson(Map<String, dynamic> json) {
    final rawReason = json['overrideReasonCode'] as String?;
    return EodReconciliation(
      id: json['id'] as String,
      shiftId: json['shiftId'] as String,
      batchNumber: json['batchNumber'] as int,
      cardWalTotalMinor: json['cardWalTotalMinor'] as int,
      cardEdcTotalMinor: json['cardEdcTotalMinor'] as int,
      cardAcquirerTotalMinor: json['cardAcquirerTotalMinor'] as int,
      cardVarianceMinor: json['cardVarianceMinor'] as int,
      qrisWalletWalTotalMinor: json['qrisWalletWalTotalMinor'] as int,
      qrisWalletAcquirerTotalMinor: json['qrisWalletAcquirerTotalMinor'] as int,
      qrisWalletVarianceMinor: json['qrisWalletVarianceMinor'] as int,
      expectedCashMinor: json['expectedCashMinor'] as int,
      countedCashMinor: json['countedCashMinor'] as int,
      cashVarianceMinor: json['cashVarianceMinor'] as int,
      overrideReasonCode: rawReason == null ? null : StructuredReasonCode.fromWireValue(rawReason),
      approvedBySupervisorId: json['approvedBySupervisorId'] as String?,
      auditPackHash: json['auditPackHash'] as String,
      closedAtServerMs: json['closedAtServerMs'] as int,
    );
  }

  final String id;
  final String shiftId;
  final int batchNumber;
  final int cardWalTotalMinor;
  final int cardEdcTotalMinor;
  final int cardAcquirerTotalMinor;
  final int cardVarianceMinor;
  final int qrisWalletWalTotalMinor;
  final int qrisWalletAcquirerTotalMinor;
  final int qrisWalletVarianceMinor;
  final int expectedCashMinor;
  final int countedCashMinor;
  final int cashVarianceMinor;
  final StructuredReasonCode? overrideReasonCode;
  final String? approvedBySupervisorId;
  final String auditPackHash;
  final int closedAtServerMs;

  EodReconciliation copyWith({
    String? id,
    String? shiftId,
    int? batchNumber,
    int? cardWalTotalMinor,
    int? cardEdcTotalMinor,
    int? cardAcquirerTotalMinor,
    int? cardVarianceMinor,
    int? qrisWalletWalTotalMinor,
    int? qrisWalletAcquirerTotalMinor,
    int? qrisWalletVarianceMinor,
    int? expectedCashMinor,
    int? countedCashMinor,
    int? cashVarianceMinor,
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

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'id': id,
      'shiftId': shiftId,
      'batchNumber': batchNumber,
      'cardWalTotalMinor': cardWalTotalMinor,
      'cardEdcTotalMinor': cardEdcTotalMinor,
      'cardAcquirerTotalMinor': cardAcquirerTotalMinor,
      'cardVarianceMinor': cardVarianceMinor,
      'qrisWalletWalTotalMinor': qrisWalletWalTotalMinor,
      'qrisWalletAcquirerTotalMinor': qrisWalletAcquirerTotalMinor,
      'qrisWalletVarianceMinor': qrisWalletVarianceMinor,
      'expectedCashMinor': expectedCashMinor,
      'countedCashMinor': countedCashMinor,
      'cashVarianceMinor': cashVarianceMinor,
      'overrideReasonCode': overrideReasonCode?.wireValue,
      'approvedBySupervisorId': approvedBySupervisorId,
      'auditPackHash': auditPackHash,
      'closedAtServerMs': closedAtServerMs,
    };
  }

  @override
  List<Object?> get props => <Object?>[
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

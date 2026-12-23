import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:equatable/equatable.dart';

class LedgerEntry extends Equatable {
  const LedgerEntry({
    required this.id,
    required this.journalBatchId,
    required this.orderId,
    required this.paymentLegId,
    required this.accountCode,
    required this.debitMinor,
    required this.creditMinor,
    required this.entryType,
    required this.entryHash,
    required this.createdAtServerMs,
  });

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      id: json['id'] as String,
      journalBatchId: json['journalBatchId'] as String,
      orderId: json['orderId'] as String,
      paymentLegId: json['paymentLegId'] as String,
      accountCode: AccountCode.fromCode(json['accountCode'] as String),
      debitMinor: json['debitMinor'] as int,
      creditMinor: json['creditMinor'] as int,
      entryType: LedgerEntryType.fromWireValue(json['entryType'] as String),
      entryHash: json['entryHash'] as String,
      createdAtServerMs: json['createdAtServerMs'] as int,
    );
  }

  final String id;
  final String journalBatchId;
  final String orderId;
  final String paymentLegId;
  final AccountCode accountCode;
  final int debitMinor;
  final int creditMinor;
  final LedgerEntryType entryType;
  final String entryHash;
  final int createdAtServerMs;

  LedgerEntry copyWith({
    String? id,
    String? journalBatchId,
    String? orderId,
    String? paymentLegId,
    AccountCode? accountCode,
    int? debitMinor,
    int? creditMinor,
    LedgerEntryType? entryType,
    String? entryHash,
    int? createdAtServerMs,
  }) {
    return LedgerEntry(
      id: id ?? this.id,
      journalBatchId: journalBatchId ?? this.journalBatchId,
      orderId: orderId ?? this.orderId,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      accountCode: accountCode ?? this.accountCode,
      debitMinor: debitMinor ?? this.debitMinor,
      creditMinor: creditMinor ?? this.creditMinor,
      entryType: entryType ?? this.entryType,
      entryHash: entryHash ?? this.entryHash,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'id': id,
      'journalBatchId': journalBatchId,
      'orderId': orderId,
      'paymentLegId': paymentLegId,
      'accountCode': accountCode.code,
      'debitMinor': debitMinor,
      'creditMinor': creditMinor,
      'entryType': entryType.wireValue,
      'entryHash': entryHash,
      'createdAtServerMs': createdAtServerMs,
    };
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    journalBatchId,
    orderId,
    paymentLegId,
    accountCode,
    debitMinor,
    creditMinor,
    entryType,
    entryHash,
    createdAtServerMs,
  ];
}

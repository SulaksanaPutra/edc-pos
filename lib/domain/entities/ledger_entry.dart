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

  factory LedgerEntry.fromJson(Map<String, Object?> json) {
    return LedgerEntry(
      id: _req<String>(json, 'id'),
      journalBatchId: _req<String>(json, 'journalBatchId'),
      orderId: _req<String>(json, 'orderId'),
      paymentLegId: _req<String>(json, 'paymentLegId'),
      accountCode: AccountCode.fromCode(_req<String>(json, 'accountCode')),
      debitMinor: _req<int>(json, 'debitMinor'),
      creditMinor: _req<int>(json, 'creditMinor'),
      entryType: LedgerEntryType.fromWireValue(_req<String>(json, 'entryType')),
      entryHash: _req<String>(json, 'entryHash'),
      createdAtServerMs: _req<int>(json, 'createdAtServerMs'),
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

  Map<String, Object?> toJson() {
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
  List<Object?> get props {
    return <Object?>[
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
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

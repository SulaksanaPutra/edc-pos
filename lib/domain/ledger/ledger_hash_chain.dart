import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/ledger/ledger_batch_result.dart';
import 'package:pos/domain/ledger/ledger_entry_id_factory.dart';
import 'package:pos/domain/ledger/ledger_line_spec.dart';
import 'package:pos/domain/ledger/ledger_verification_result.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class LedgerHashChain {
  const LedgerHashChain._();

  static const String genesisHash =
      '0000000000000000000000000000000000000000000000000000000000000000';

  static AccountCode assetAccountForTender(TenderType tenderType) {
    return switch (tenderType) {
      TenderType.cash => AccountCode.cash,
      TenderType.edcCard ||
      TenderType.qris ||
      TenderType.virtualAccount => AccountCode.merchantClearing,
    };
  }

  static List<Money> allocateProRataTax({
    required Money totalTaxMinor,
    required List<Money> legAmountsMinor,
  }) {
    if (totalTaxMinor.isNegative) {
      throw ArgumentError.value(totalTaxMinor, 'totalTaxMinor', 'must be non-negative');
    }
    if (totalTaxMinor.isZero) {
      return List<Money>.unmodifiable(
        List<Money>.filled(legAmountsMinor.length, Money.zero(totalTaxMinor.currency)),
      );
    }
    return MoneyRounding.allocateByWeights(
      totalTaxMinor,
      legAmountsMinor.map((Money amount) => amount.minor).toList(growable: false),
    );
  }

  static String computeEntryHash({
    required String previousHash,
    required String id,
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required AccountCode accountCode,
    required Money debitMinor,
    required Money creditMinor,
    required LedgerEntryType entryType,
    required int createdAtServerMs,
  }) {
    final fields = <String>[
      previousHash,
      id,
      journalBatchId,
      orderId,
      paymentLegId,
      accountCode.wireValue,
      debitMinor.currency.code,
      debitMinor.minor.toString(),
      creditMinor.minor.toString(),
      entryType.wireValue,
      createdAtServerMs.toString(),
    ];
    final canonical = fields.map((String field) => '${field.length}:$field').join('|');
    return Sha256Hasher.digestHex(canonical);
  }

  static LedgerVerificationResult verifyLedger(
    List<LedgerEntry> entries, {
    required Currency currency,
    String initialPreviousHash = genesisHash,
    bool verifyHashChain = true,
  }) {
    var totalDebit = Money.zero(currency);
    var totalCredit = Money.zero(currency);
    var expectedPrevHash = initialPreviousHash;
    final errors = <String>[];

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isDebitOnly = entry.debitMinor.isPositive && entry.creditMinor.isZero;
      final isCreditOnly = entry.creditMinor.isPositive && entry.debitMinor.isZero;
      if (!isDebitOnly && !isCreditOnly) {
        errors.add('Entry ${entry.id} at index $i violates single-sided DR/CR invariant');
      }
      totalDebit += entry.debitMinor;
      totalCredit += entry.creditMinor;

      if (verifyHashChain) {
        final expectedHash = computeEntryHash(
          previousHash: expectedPrevHash,
          id: entry.id,
          journalBatchId: entry.journalBatchId,
          orderId: entry.orderId,
          paymentLegId: entry.paymentLegId,
          accountCode: entry.accountCode,
          debitMinor: entry.debitMinor,
          creditMinor: entry.creditMinor,
          entryType: entry.entryType,
          createdAtServerMs: entry.createdAtServerMs,
        );
        if (entry.entryHash != expectedHash) {
          errors.add('Hash mismatch at index $i (entry ${entry.id})');
        }
        expectedPrevHash = entry.entryHash;
      }
    }

    if (totalDebit != totalCredit) {
      errors.add(
        'Zero-sum conservation violated: totalDebit=$totalDebit != totalCredit=$totalCredit',
      );
    }

    return LedgerVerificationResult(
      isValid: errors.isEmpty,
      totalDebitMinor: totalDebit,
      totalCreditMinor: totalCredit,
      entryCount: entries.length,
      errors: errors,
    );
  }

  static LedgerBatchResult commitBatch({
    required LedgerEntryIdFactory idFactory,
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required String previousHash,
    required int createdAtServerMs,
    required List<LedgerLineSpec> lines,
  }) {
    if (lines.isEmpty) {
      throw ArgumentError.value(lines, 'lines', 'journal batch must contain at least one line');
    }

    final currency = lines.first.debitMinor.currency;
    var totalDebit = Money.zero(currency);
    var totalCredit = Money.zero(currency);
    var currentHash = previousHash;
    final entries = <LedgerEntry>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final isDebitOnly = line.debitMinor.isPositive && line.creditMinor.isZero;
      final isCreditOnly = line.creditMinor.isPositive && line.debitMinor.isZero;
      if (!isDebitOnly && !isCreditOnly) {
        throw ArgumentError.value(
          line,
          'lines[$i]',
          'each ledger line must be strictly single-sided (debitMinor > 0 XOR creditMinor > 0)',
        );
      }

      totalDebit += line.debitMinor;
      totalCredit += line.creditMinor;

      final entryId = idFactory(journalBatchId: journalBatchId, lineIndex: i);
      final resolvedOrderId = line.orderId ?? orderId;
      final resolvedLegId = line.paymentLegId ?? paymentLegId;
      final entryHash = computeEntryHash(
        previousHash: currentHash,
        id: entryId,
        journalBatchId: journalBatchId,
        orderId: resolvedOrderId,
        paymentLegId: resolvedLegId,
        accountCode: line.accountCode,
        debitMinor: line.debitMinor,
        creditMinor: line.creditMinor,
        entryType: line.entryType,
        createdAtServerMs: createdAtServerMs,
      );

      entries.add(
        LedgerEntry(
          id: entryId,
          journalBatchId: journalBatchId,
          orderId: resolvedOrderId,
          paymentLegId: resolvedLegId,
          accountCode: line.accountCode,
          debitMinor: line.debitMinor,
          creditMinor: line.creditMinor,
          entryType: line.entryType,
          entryHash: entryHash,
          createdAtServerMs: createdAtServerMs,
        ),
      );
      currentHash = entryHash;
    }

    if (totalDebit != totalCredit) {
      throw StateError(
        'Unbalanced ledger batch $journalBatchId: '
        'totalDebit=$totalDebit != totalCredit=$totalCredit',
      );
    }

    return LedgerBatchResult(entries: entries, lastHash: currentHash, currency: currency);
  }
}

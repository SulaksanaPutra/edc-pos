import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_batch_result.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_entry_id_factory.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_line_spec.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_verification_result.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';

/// Deterministic SHA-256 hash-chaining and zero-sum conservation verifier.
final class LedgerHashChain {
  const LedgerHashChain._();

  /// Canonical 64-zero genesis hash anchoring the first entry in a ledger chain.
  static const String genesisHash =
      '0000000000000000000000000000000000000000000000000000000000000000';

  /// Resolves the canonical asset account for a [tenderType].
  static AccountCode assetAccountForTender(TenderType tenderType) {
    return switch (tenderType) {
      TenderType.cash => AccountCode.cash,
      TenderType.edcCard ||
      TenderType.qris ||
      TenderType.ewallet ||
      TenderType.loyaltyWallet => AccountCode.merchantClearing,
    };
  }

  /// Allocates [totalTaxMinor] proportionally across [legAmountsMinor] using
  /// the Hare-Niemeyer largest-remainder method so `SUM(parts) == totalTaxMinor`.
  static List<int> allocateProRataTax({
    required int totalTaxMinor,
    required List<int> legAmountsMinor,
  }) {
    if (totalTaxMinor < 0) {
      throw ArgumentError.value(totalTaxMinor, 'totalTaxMinor', 'must be non-negative');
    }
    if (totalTaxMinor == 0) {
      return List<int>.unmodifiable(List<int>.filled(legAmountsMinor.length, 0));
    }
    return IdrRounding.allocateByWeights(totalTaxMinor, legAmountsMinor);
  }

  /// Computes the deterministic SHA-256 digest over [previousHash] and
  /// length-prefixed canonical ordered [LedgerEntry] fields.
  static String computeEntryHash({
    required String previousHash,
    required String id,
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required AccountCode accountCode,
    required int debitMinor,
    required int creditMinor,
    required LedgerEntryType entryType,
    required int createdAtServerMs,
  }) {
    final fields = <String>[
      previousHash,
      id,
      journalBatchId,
      orderId,
      paymentLegId,
      accountCode.code,
      debitMinor.toString(),
      creditMinor.toString(),
      entryType.wireValue,
      createdAtServerMs.toString(),
    ];
    final canonical = fields.map((String field) => '${field.length}:$field').join('|');
    return Sha256Hasher.digestHex(canonical);
  }

  /// Verifies zero-sum conservation (`SUM(debit) == SUM(credit)`) and
  /// single-sided entry invariants across [entries], plus optional SHA-256
  /// hash-chain integrity starting from [initialPreviousHash].
  static LedgerVerificationResult verifyLedger(
    List<LedgerEntry> entries, {
    String initialPreviousHash = genesisHash,
    bool verifyHashChain = true,
  }) {
    var totalDebit = 0;
    var totalCredit = 0;
    var expectedPrevHash = initialPreviousHash;
    final errors = <String>[];

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isDebitOnly = entry.debitMinor > 0 && entry.creditMinor == 0;
      final isCreditOnly = entry.creditMinor > 0 && entry.debitMinor == 0;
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

  /// Commits a balanced list of [LedgerLineSpec] entries into a hash-chained batch.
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

    var totalDebit = 0;
    var totalCredit = 0;
    var currentHash = previousHash;
    final entries = <LedgerEntry>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final isDebitOnly = line.debitMinor > 0 && line.creditMinor == 0;
      final isCreditOnly = line.creditMinor > 0 && line.debitMinor == 0;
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

    return LedgerBatchResult(entries: entries, lastHash: currentHash);
  }
}

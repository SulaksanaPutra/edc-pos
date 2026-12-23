import 'dart:math';

import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_engine.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Sha256Hasher', () {
    test('matches FIPS 180-4 canonical test vectors', () {
      expect(
        Sha256Hasher.digestHex(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        Sha256Hasher.digestHex('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });
  });

  group('LedgerJournalEngine conservation & hash-chain PBT', () {
    const engine = LedgerJournalEngine();

    test('maintains zero-sum conservation and valid SHA-256 chain over 500 random operations', () {
      final rng = Random(42);
      final ledger = <LedgerEntry>[];
      var lastHash = LedgerJournalEngine.genesisHash;
      var serverMs = 1735000000000;

      for (var i = 0; i < 500; i++) {
        serverMs += 1000;
        final batchId = 'batch-$i';
        final orderId = 'ord-$i';
        final legId = 'leg-$i';
        final tender = TenderType.values[rng.nextInt(TenderType.values.length)];
        final amount = 1000 + rng.nextInt(2500000);
        final tax = (amount * 11) ~/ 111;
        final mdr = tender == TenderType.cash ? 0 : (amount * 7) ~/ 1000;
        final rounding = tender == TenderType.cash ? rng.nextInt(51) - 25 : 0;

        final sale = engine.buildCompleteSaleBatch(
          journalBatchId: batchId,
          orderId: orderId,
          paymentLegId: legId,
          tenderType: tender,
          captureAmountMinor: amount,
          taxMinor: tax,
          mdrMinor: mdr,
          cashRoundingMinor: rounding,
          previousHash: lastHash,
          createdAtServerMs: serverMs,
        );
        expect(sale.isBalanced, isTrue);
        ledger.addAll(sale.entries);
        lastHash = sale.lastHash;

        if (i % 7 == 0) {
          final voidBatch = engine.buildVoidMirrorBatch(
            journalBatchId: '$batchId-void',
            originalEntries: sale.entries,
            previousHash: lastHash,
            createdAtServerMs: serverMs + 100,
          );
          expect(voidBatch.isBalanced, isTrue);
          ledger.addAll(voidBatch.entries);
          lastHash = voidBatch.lastHash;
        } else if (i % 11 == 0) {
          final refundAmount = max(1, amount ~/ 2);
          final taxAdj = min(refundAmount, tax ~/ 2);
          final refundBatch = engine.buildRefundBatch(
            journalBatchId: '$batchId-refund',
            orderId: orderId,
            paymentLegId: legId,
            tenderType: tender,
            refundAmountMinor: refundAmount,
            taxAdjustmentMinor: taxAdj,
            previousHash: lastHash,
            createdAtServerMs: serverMs + 200,
          );
          expect(refundBatch.isBalanced, isTrue);
          ledger.addAll(refundBatch.entries);
          lastHash = refundBatch.lastHash;
        } else if (i % 13 == 0) {
          final hold = engine.buildHoldBatch(
            journalBatchId: '$batchId-hold',
            orderId: orderId,
            paymentLegId: '$legId-h',
            amountMinor: amount,
            previousHash: lastHash,
            createdAtServerMs: serverMs + 300,
          );
          ledger.addAll(hold.entries);
          lastHash = hold.lastHash;

          final commitOrRelease = i.isEven
              ? engine.buildHoldCommitBatch(
                  journalBatchId: '$batchId-commit',
                  orderId: orderId,
                  paymentLegId: '$legId-h',
                  amountMinor: amount,
                  previousHash: lastHash,
                  createdAtServerMs: serverMs + 400,
                )
              : engine.buildReleaseHoldBatch(
                  journalBatchId: '$batchId-release',
                  orderId: orderId,
                  paymentLegId: '$legId-h',
                  amountMinor: amount,
                  previousHash: lastHash,
                  createdAtServerMs: serverMs + 400,
                );
          ledger.addAll(commitOrRelease.entries);
          lastHash = commitOrRelease.lastHash;
        }
      }

      final verification = LedgerJournalEngine.verifyLedger(ledger);
      expect(verification.isValid, isTrue, reason: verification.errors.join('; '));
      expect(verification.netDeltaMinor, 0);
      expect(verification.entryCount, ledger.length);
    });

    test('detects single-byte tamper in entry amount or hash chain', () {
      final batch = engine.buildCaptureBatch(
        journalBatchId: 'batch-tamper',
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        tenderType: TenderType.cash,
        amountMinor: 50000,
        previousHash: LedgerJournalEngine.genesisHash,
        createdAtServerMs: 1735000000000,
      );

      expect(LedgerJournalEngine.verifyLedger(batch.entries).isValid, isTrue);

      final tampered = <LedgerEntry>[
        batch.entries[0].copyWith(debitMinor: 50001),
        batch.entries[1],
      ];
      final result = LedgerJournalEngine.verifyLedger(tampered);
      expect(result.isValid, isFalse);
      expect(result.errors.length, greaterThanOrEqualTo(2));
    });

    test('allocates pro-rata tax without losing a single Rupiah', () {
      final parts = LedgerJournalEngine.allocateProRataTax(
        totalTaxMinor: 1000,
        legAmountsMinor: const <int>[33333, 33333, 33334],
      );
      expect(parts.reduce((int a, int b) => a + b), 1000);
      expect(LedgerJournalEngine.assetAccountForTender(TenderType.cash), AccountCode.cash);
      expect(
        LedgerJournalEngine.assetAccountForTender(TenderType.qris),
        AccountCode.merchantClearing,
      );
    });
  });
}

import 'package:glados/glados.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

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

    final config = ExploreConfig(numRuns: 200);

    Glados<List<int>>(any.list(any.intInRange(1000, 2500000)), config).test(
      'maintains zero-sum conservation and valid SHA-256 chain across generated operation sequences',
      (List<int> amounts) {
        final ledger = <LedgerEntry>[];
        var lastHash = LedgerJournalEngine.genesisHash;
        var serverMs = 1735000000000;

        for (var i = 0; i < amounts.length; i++) {
          serverMs += 1000;
          final rawAmount = amounts[i];
          final batchId = 'batch-$i';
          final orderId = 'ord-$i';
          final legId = 'leg-$i';
          final tender = TenderType.values[rawAmount % TenderType.values.length];
          final amount = rawAmount;
          final tax = (amount * 11) ~/ 111;
          final mdr = tender == TenderType.cash ? 0 : (amount * 7) ~/ 1000;
          final rounding = tender == TenderType.cash ? (rawAmount % 51) - 25 : 0;

          final sale = engine.buildCompleteSaleBatch(
            cashRoundingStep: idrStoreMoney.cashRoundingStep,
            journalBatchId: batchId,
            orderId: orderId,
            paymentLegId: legId,
            tenderType: tender,
            captureAmountMinor: Money(amount, idr),
            taxMinor: Money(tax, idr),
            mdrMinor: Money(mdr, idr),
            cashRoundingMinor: Money(rounding, idr),
            previousHash: lastHash,
            createdAtServerMs: serverMs,
          );
          expect(sale.isBalanced, isTrue);
          ledger.addAll(sale.entries);
          lastHash = sale.lastHash;

          final op = rawAmount % 10;
          if (op == 0) {
            final voidBatch = engine.buildVoidMirrorBatch(
              journalBatchId: '$batchId-void',
              originalEntries: sale.entries,
              previousHash: lastHash,
              createdAtServerMs: serverMs + 100,
            );
            expect(voidBatch.isBalanced, isTrue);
            ledger.addAll(voidBatch.entries);
            lastHash = voidBatch.lastHash;
          } else if (op == 1) {
            final halfAmount = amount ~/ 2;
            final refundAmount = halfAmount < 1 ? 1 : halfAmount;
            final halfTax = tax ~/ 2;
            final taxAdj = halfTax > refundAmount ? refundAmount : halfTax;
            final refundBatch = engine.buildRefundBatch(
              journalBatchId: '$batchId-refund',
              orderId: orderId,
              paymentLegId: legId,
              sourceAccount: LedgerJournalEngine.assetAccountForTender(tender),
              refundAmountMinor: Money(refundAmount, idr),
              taxAdjustmentMinor: Money(taxAdj, idr),
              previousHash: lastHash,
              createdAtServerMs: serverMs + 200,
            );
            expect(refundBatch.isBalanced, isTrue);
            ledger.addAll(refundBatch.entries);
            lastHash = refundBatch.lastHash;
          } else if (op == 2) {
            final hold = engine.buildHoldBatch(
              journalBatchId: '$batchId-hold',
              orderId: orderId,
              paymentLegId: '$legId-h',
              amountMinor: Money(amount, idr),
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
                    amountMinor: Money(amount, idr),
                    previousHash: lastHash,
                    createdAtServerMs: serverMs + 400,
                  )
                : engine.buildReleaseHoldBatch(
                    journalBatchId: '$batchId-release',
                    orderId: orderId,
                    paymentLegId: '$legId-h',
                    amountMinor: Money(amount, idr),
                    previousHash: lastHash,
                    createdAtServerMs: serverMs + 400,
                  );
            ledger.addAll(commitOrRelease.entries);
            lastHash = commitOrRelease.lastHash;
          }
        }

        final verification = LedgerJournalEngine.verifyLedger(currency: idr, ledger);
        expect(verification.isValid, isTrue, reason: verification.errors.join('; '));
        expect(verification.netDeltaMinor, zeroIdr);
        expect(verification.entryCount, ledger.length);
      },
    );

    test('detects single-byte tamper in entry amount or hash chain', () {
      final batch = engine.buildCaptureBatch(
        journalBatchId: 'batch-tamper',
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        tenderType: TenderType.cash,
        amountMinor: const Money(50000, idr),
        previousHash: LedgerJournalEngine.genesisHash,
        createdAtServerMs: 1735000000000,
      );

      expect(LedgerJournalEngine.verifyLedger(currency: idr, batch.entries).isValid, isTrue);

      final tampered = <LedgerEntry>[
        batch.entries[0].copyWith(debitMinor: const Money(50001, idr)),
        batch.entries[1],
      ];
      final result = LedgerJournalEngine.verifyLedger(currency: idr, tampered);
      expect(result.isValid, isFalse);
      expect(result.errors.length, greaterThanOrEqualTo(2));
    });

    test('allocates pro-rata tax without losing a single Rupiah', () {
      final parts = LedgerJournalEngine.allocateProRataTax(
        totalTaxMinor: const Money(1000, idr),
        legAmountsMinor: const <Money>[Money(33333, idr), Money(33333, idr), Money(33334, idr)],
      );
      expect(parts.reduce((Money a, Money b) => a + b), const Money(1000, idr));
      expect(LedgerJournalEngine.assetAccountForTender(TenderType.cash), AccountCode.cash);
      expect(
        LedgerJournalEngine.assetAccountForTender(TenderType.qris),
        AccountCode.merchantClearing,
      );
    });
  });
}

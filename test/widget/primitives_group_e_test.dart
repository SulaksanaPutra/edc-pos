import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_countdown_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_ledger_table.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_qr_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sampleHash = '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';

  const sampleRows = <AegisLedgerEntryRow>[
    AegisLedgerEntryRow(
      sequence: 1,
      debitAccount: '1020-MERCHANT_CLEARING',
      creditAccount: '4010-GROSS_SALES',
      amountMinor: 150000,
      status: 'COMMITTED',
      cryptographicHash: sampleHash,
    ),
    AegisLedgerEntryRow(
      sequence: 2,
      debitAccount: '1020-MERCHANT_CLEARING',
      creditAccount: '2010-TAX_PAYABLE',
      amountMinor: 16500,
      status: 'COMMITTED',
      cryptographicHash: sampleHash,
    ),
  ];

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AegisTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AegisSpacing.lg),
            child: child,
          ),
        ),
      ),
    );
  }

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('AegisQrCanvas', () {
    testWidgets('renders quiet-zone border, preset sizes, shield badge, and expired mask', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            children: <Widget>[
              AegisQrCanvas(data: '00020101021226590014COM.AEGISTILL', showCenterShieldBadge: true),
              SizedBox(height: AegisSpacing.lg),
              AegisQrCanvas(
                data: 'https://receipt.aegistill.id/r/202612011001',
                sizeVariant: AegisQrSizeVariant.receipt,
                isExpired: true,
              ),
            ],
          ),
        ),
      );

      expect(find.byKey(const ValueKey<String>('aegis-qr-quiet-zone')), findsNWidgets(2));
      expect(find.byKey(const ValueKey<String>('aegis-qr-shield-badge')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('aegis-qr-expired-overlay')), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
    });
  });

  group('AegisCountdownBadge', () {
    testWidgets('formats monotonic milliseconds in pill and hero variants with tabular figures', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            children: <Widget>[
              AegisCountdownBadge(
                remainingMs: 282000,
                prefix: 'Expires in ',
                tone: AegisCountdownTone.warning,
                icon: Icons.timer_outlined,
              ),
              SizedBox(height: AegisSpacing.md),
              AegisCountdownBadge(
                remainingMs: 13320000,
                prefix: 'TTL: ',
                suffix: ' left',
                tone: AegisCountdownTone.info,
              ),
              SizedBox(height: AegisSpacing.md),
              AegisCountdownBadge(
                remainingMs: 30000,
                variant: AegisCountdownVariant.hero,
                tone: AegisCountdownTone.critical,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Expires in 04:42'), findsOneWidget);
      expect(find.text('TTL: 3h 42m left'), findsOneWidget);
      expect(find.text('00:30'), findsOneWidget);
      expect(AegisCountdownBadge.formatRemainingMs(-500), '00:00');
    });
  });

  group('AegisDoubleEntryLedgerTable', () {
    testWidgets('renders balanced and unbalanced footers with horizontal scroll at 1180 and 390', (
      tester,
    ) async {
      await setViewport(tester, const Size(1180, 820));
      await tester.pumpWidget(wrap(const AegisDoubleEntryLedgerTable(entries: sampleRows)));

      expect(find.byKey(const ValueKey<String>('aegis-ledger-horizontal-scroll')), findsOneWidget);
      expect(find.text('Balanced'), findsOneWidget);
      expect(find.text(sampleHash), findsNWidgets(2));

      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        wrap(const AegisDoubleEntryLedgerTable(entries: sampleRows, netDeltaMinor: 5000)),
      );
      expect(find.text('Unbalanced Ledger Alert'), findsOneWidget);
    });
  });
}

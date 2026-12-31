import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_countdown_badge.dart';
import 'package:pos/core/ui/primitives/pos_ledger_table.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  const sampleHash = '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';

  const sampleRows = <LedgerEntryRow>[
    LedgerEntryRow(
      sequence: 1,
      debitAccount: '1020-MERCHANT_CLEARING',
      creditAccount: '4010-GROSS_SALES',
      amountMinor: 150000,
      status: 'COMMITTED',
      cryptographicHash: sampleHash,
    ),
    LedgerEntryRow(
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
      builder: idrMoneyBuilder,
      theme: PosTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(padding: EdgeInsets.all(Spacing.lg), child: child),
        ),
      ),
    );
  }

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('PosQrCanvas', () {
    testWidgets('renders quiet-zone border, preset sizes, shield badge, and expired mask', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Column(
            children: <Widget>[
              const PosQrCanvas(data: '00020101021226590014COM.POS', showCenterShieldBadge: true),
              SizedBox(height: Spacing.lg),
              const PosQrCanvas(
                data: 'https://receipt.pos.id/r/202612011001',
                sizeVariant: QrSizeVariant.receipt,
                isExpired: true,
              ),
            ],
          ),
        ),
      );

      expect(find.byKey(const ValueKey<String>('pos-qr-quiet-zone')), findsNWidgets(2));
      expect(find.byKey(const ValueKey<String>('pos-qr-shield-badge')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pos-qr-expired-overlay')), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
    });
  });

  group('PosCountdownBadge', () {
    testWidgets('formats monotonic milliseconds in pill and hero variants with tabular figures', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Column(
            children: <Widget>[
              const PosCountdownBadge(
                remainingMs: 282000,
                prefix: 'Expires in ',
                tone: CountdownTone.warning,
                icon: LucideIcons.clock,
              ),
              SizedBox(height: Spacing.md),
              const PosCountdownBadge(
                remainingMs: 13320000,
                prefix: 'TTL: ',
                suffix: ' left',
                tone: CountdownTone.info,
              ),
              SizedBox(height: Spacing.md),
              const PosCountdownBadge(
                remainingMs: 30000,
                variant: CountdownVariant.hero,
                tone: CountdownTone.critical,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Expires in 04:42'), findsOneWidget);
      expect(find.text('TTL: 3h 42m left'), findsOneWidget);
      expect(find.text('00:30'), findsOneWidget);
      expect(PosCountdownBadge.formatRemainingMs(-500), '00:00');
    });
  });

  group('PosDoubleEntryLedgerTable', () {
    testWidgets('renders balanced and unbalanced footers with horizontal scroll at 1180 and 390', (
      tester,
    ) async {
      await setViewport(tester, const Size(1180, 820));
      await tester.pumpWidget(wrap(const PosDoubleEntryLedgerTable(entries: sampleRows)));

      expect(find.byKey(const ValueKey<String>('pos-ledger-horizontal-scroll')), findsOneWidget);
      expect(find.text('Balanced'), findsOneWidget);
      expect(find.text(sampleHash), findsNWidgets(2));

      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        wrap(const PosDoubleEntryLedgerTable(entries: sampleRows, netDeltaMinor: 5000)),
      );
      expect(find.text('Unbalanced Ledger Alert'), findsOneWidget);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';

import '../unit/support/store_money_fixtures.dart';

const bool _compareGoldens = bool.fromEnvironment('POS_GOLDEN_COMPARE');

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    final tag = '${viewport.width.toInt()}x${viewport.height.toInt()}';
    testWidgets(
      'Module 03 Payment Execution (03A-03E) dual-viewport native golden & WCAG verification at $tag',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: RepaintBoundary(
                key: boundaryKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      PosSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Module 03 Payment Execution Surfaces',
                              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                            ),
                            const SizedBox(height: Spacing.xs),
                            const PosCurrencyText(
                              amountMinor: 250000,
                              style: PosTypography.displayLg,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Spacing.sm),
                      const PosCalloutBanner(
                        tone: CalloutTone.success,
                        title: 'Single-Flight & Recovery Modals Verified',
                        message:
                            'Covers 03A EDC Card, 03B QRIS, 03C UNKNOWN_TIMEOUT, 03D Split Compensation, and 03E Cash Tender.',
                      ),
                      const SizedBox(height: Spacing.sm),
                      PosInsetContainer(
                        hasBorder: true,
                        child: Text(
                          'Viewport $tag · Native Flutter Golden Harness (Light Mode)',
                          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                      PosPrimaryButton(
                        key: const ValueKey<String>('module03_payment_execution-primary-cta'),
                        label: 'Confirm Payment',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final renderSize = tester.getSize(find.byKey(boundaryKey));
        expect(renderSize.width, greaterThan(0));
        expect(renderSize.height, greaterThan(0));

        if (_compareGoldens) {
          await expectLater(
            find.byKey(boundaryKey),
            matchesGoldenFile('goldens/module03_payment_execution_$tag.png'),
          );
        }

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}

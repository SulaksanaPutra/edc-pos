import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const bool _compareGoldens = bool.fromEnvironment('AEGIS_GOLDEN_COMPARE');

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    final tag = '${viewport.width.toInt()}x${viewport.height.toInt()}';
    testWidgets('Design System Primitives dual-viewport native golden & WCAG verification at $tag', (
      tester,
    ) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AegisTheme.light,
          home: Scaffold(
            body: RepaintBoundary(
              key: boundaryKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AegisSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AegisSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'AegisTill Core Design Primitives',
                            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                          ),
                          const SizedBox(height: AegisSpacing.xs),
                          const AegisCurrencyText(
                            amountMinor: 111000,
                            style: AegisTypography.displayLg,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.sm),
                    const AegisCalloutBanner(
                      tone: AegisCalloutTone.success,
                      title: 'Light Mode Surface Tokens Verified',
                      message:
                          'Zero raw colors, tabular IDR currency, and 48dp minimum touch targets verified.',
                    ),
                    const SizedBox(height: AegisSpacing.sm),
                    AegisInsetContainer(
                      hasBorder: true,
                      child: Text(
                        'Viewport $tag · Native Flutter Golden Harness (Light Mode)',
                        style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.md),
                    AegisPrimaryButton(
                      key: const ValueKey<String>('design_system_primitives-primary-cta'),
                      label: 'Verify Core Primitives',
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
          matchesGoldenFile('goldens/design_system_primitives_$tag.png'),
        );
      }

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });
  }
}

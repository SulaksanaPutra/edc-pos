import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_responsive_scaffold.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_anchored_popover.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_slide_over_drawer.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_countdown_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_destructive_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_ios_switch.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_ledger_table.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_qr_canvas.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_qty_stepper.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_search_field.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_settings_group.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Size _tabletSize = Size(1180, 820);
const Size _mobileSize = Size(390, 844);
const List<Size> _viewports = <Size>[_tabletSize, _mobileSize];

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> _expectGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Widget _harness(Widget child) {
  return MaterialApp(theme: AegisTheme.light, home: child);
}

Widget _buildAllPrimitivesShowcase({required VoidCallback onAction}) {
  return SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AegisSurfaceCard(
          semanticLabel: 'Order Summary Card',
          onTap: onAction,
          child: const AegisInsetContainer(
            hasBorder: true,
            child: AegisCurrencyText(amountMinor: 150000),
          ),
        ),
        const SizedBox(height: AegisSpacing.md),
        AegisPrimaryButton(label: 'Charge Order', onPressed: onAction),
        const SizedBox(height: AegisSpacing.sm),
        AegisSecondaryButton(label: 'Hold Order', isExpanded: true, onPressed: onAction),
        const SizedBox(height: AegisSpacing.sm),
        AegisDestructiveButton(label: 'Void Sale', isExpanded: true, onPressed: onAction),
        const SizedBox(height: AegisSpacing.md),
        Wrap(
          spacing: AegisSpacing.sm,
          runSpacing: AegisSpacing.sm,
          children: [
            const AegisCountBadge(label: '3'),
            const AegisIconBadge(icon: Icons.point_of_sale, semanticLabel: 'POS Terminal'),
            AegisFilterChip(label: 'Coffee', selected: true, onSelected: (_) => onAction()),
            AegisStatusPill(
              label: 'System Ready',
              tone: AegisStatusTone.ready,
              showChevron: true,
              onTap: onAction,
            ),
          ],
        ),
        const SizedBox(height: AegisSpacing.md),
        AegisSegmentedControl<String>(
          size: AegisSegmentedSize.cashier,
          selectedValue: 'none',
          onChanged: (_) => onAction(),
          options: const [
            AegisSegmentOption<String>(value: 'none', label: 'None'),
            AegisSegmentOption<String>(value: 'member', label: 'Member 10%'),
          ],
        ),
        const SizedBox(height: AegisSpacing.md),
        AegisIosSwitch(
          value: true,
          semanticLabel: 'Enable Printer Backup',
          onChanged: (_) => onAction(),
        ),
        const SizedBox(height: AegisSpacing.md),
        AegisQtyStepper(
          quantity: 2,
          itemName: 'Latte',
          onDecrement: onAction,
          onIncrement: onAction,
        ),
        const SizedBox(height: AegisSpacing.md),
        AegisSearchField(onScanTap: onAction, onClear: onAction),
        const SizedBox(height: AegisSpacing.md),
        const AegisCalloutBanner(
          tone: AegisCalloutTone.warning,
          title: 'Printer Paper Low',
          message: 'Switch to backup printer before next shift.',
        ),
        const SizedBox(height: AegisSpacing.md),
        const AegisPinDots(enteredLength: 3),
        const SizedBox(height: AegisSpacing.md),
        AegisNumericKeypad(onDigitPressed: (_) => onAction(), onBackspace: onAction),
        const SizedBox(height: AegisSpacing.md),
        const AegisSettingsGroup(
          header: 'CHECKS',
          children: [
            Padding(
              padding: EdgeInsets.all(AegisSpacing.md),
              child: Text('Device Integrity: Verified'),
            ),
          ],
        ),
        const SizedBox(height: AegisSpacing.md),
        const AegisCountdownBadge(remainingMs: 90000, prefix: 'Expires in'),
        const SizedBox(height: AegisSpacing.md),
        const AegisQrCanvas(
          data: '00020101021226680016ID.CO.QRIS.WWW',
          semanticLabel: 'QRIS Payment Code',
        ),
        const SizedBox(height: AegisSpacing.md),
        const AegisDoubleEntryLedgerTable(
          entries: [
            AegisLedgerEntryRow(
              sequence: 1,
              debitAccount: '1020-MERCHANT_CLEARING',
              creditAccount: '4010-GROSS_SALES',
              amountMinor: 50000,
              status: 'POSTED',
              cryptographicHash: 'sha256:abcdef1234567890',
            ),
          ],
        ),
      ],
    ),
  );
}

void main() {
  group('AegisResponsiveScaffold', () {
    test('computes deterministic breakpoint and margins at 900dp', () {
      expect(AegisResponsiveScaffold.isTabletWidth(900), isTrue);
      expect(AegisResponsiveScaffold.isTabletWidth(899.9), isFalse);
      expect(AegisResponsiveScaffold.pageMarginForWidth(1180), AegisSpacing.pageMargin);
      expect(AegisResponsiveScaffold.pageMarginForWidth(390), AegisSpacing.pageMarginMobile);
    });

    testWidgets('renders split-pane tablet layout with 20dp margins at 1180x820', (tester) async {
      await _setViewport(tester, _tabletSize);
      await tester.pumpWidget(
        _harness(
          const AegisResponsiveScaffold(
            topBar: AegisTopStatusBar.preShift(
              storeName: 'Kala Roastery',
              branchCode: '#104',
              terminalId: 'AGT-9942',
            ),
            primaryPane: Text('Left Pane'),
            secondaryPane: Text('Right Pane'),
            bottomDock: Text('Mobile Dock'),
          ),
        ),
      );

      expect(find.text('Left Pane'), findsOneWidget);
      expect(find.text('Right Pane'), findsOneWidget);
      expect(find.text('Mobile Dock'), findsNothing);

      final leftRect = tester.getRect(find.text('Left Pane'));
      final rightRect = tester.getRect(find.text('Right Pane'));
      expect(leftRect.left, AegisSpacing.pageMargin);
      expect(rightRect.left, greaterThan(leftRect.right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders single-column + sticky bottom dock with 16dp margins at 390x844', (
      tester,
    ) async {
      await _setViewport(tester, _mobileSize);
      await tester.pumpWidget(
        _harness(
          const AegisResponsiveScaffold(
            topBar: AegisTopStatusBar.preShift(
              storeName: 'Kala Roastery',
              branchCode: '#104',
              terminalId: 'AGT-9942',
            ),
            primaryPane: Text('Left Pane'),
            secondaryPane: Text('Right Pane'),
            bottomDock: Text('Mobile Dock'),
          ),
        ),
      );

      expect(find.text('Left Pane'), findsOneWidget);
      expect(find.text('Right Pane'), findsNothing);
      expect(find.text('Mobile Dock'), findsOneWidget);

      final leftRect = tester.getRect(find.text('Left Pane'));
      expect(leftRect.left, AegisSpacing.pageMarginMobile);
      expect(tester.takeException(), isNull);
    });
  });

  group('Unified accessibility & semantics suite', () {
    for (final viewport in _viewports) {
      final label = '${viewport.width.toInt()}x${viewport.height.toInt()}';

      testWidgets('all 21 atomic primitives and layout shells pass guidelines at $label', (
        tester,
      ) async {
        await _setViewport(tester, viewport);
        final semantics = tester.ensureSemantics();
        try {
          var taps = 0;
          await tester.pumpWidget(
            _harness(
              AegisResponsiveScaffold(
                topBar: AegisTopStatusBar.activeRegister(
                  storeName: 'Kala Roastery',
                  registerLabel: 'Reg 01',
                  cashierShortName: 'Rina S.',
                  exceptionCount: 1,
                  onSessionTap: () => taps++,
                  onExceptionTap: () => taps++,
                  onSystemStatusTap: () => taps++,
                  onEdcStatusTap: () => taps++,
                  onPrinterStatusTap: () => taps++,
                ),
                primaryPane: _buildAllPrimitivesShowcase(onAction: () => taps++),
                secondaryPane: const AegisSurfaceCard(child: Text('Cart Panel')),
                bottomDock: Padding(
                  padding: const EdgeInsets.all(AegisSpacing.md),
                  child: AegisPrimaryButton(label: 'Review Cart', onPressed: () => taps++),
                ),
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          await _expectGuidelines(tester);
        } finally {
          semantics.dispose();
        }
      });

      testWidgets('all 3 overlay shells pass guidelines at $label', (tester) async {
        await _setViewport(tester, viewport);
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            _harness(
              AegisResponsiveScaffold(
                body: Builder(
                  builder: (context) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AegisPrimaryButton(
                        label: 'Open Modal',
                        onPressed: () async {
                          await AegisModalSheet.show<void>(
                            context: context,
                            title: 'Terminal Health',
                            child: const Text('All checks passed.'),
                          );
                        },
                      ),
                      const SizedBox(height: AegisSpacing.sm),
                      AegisSecondaryButton(
                        label: 'Open Drawer',
                        isExpanded: true,
                        onPressed: () async {
                          await AegisSlideOverDrawer.show<void>(
                            context: context,
                            title: 'Held Orders',
                            child: const Text('No held orders.'),
                          );
                        },
                      ),
                      const SizedBox(height: AegisSpacing.sm),
                      AegisSecondaryButton(
                        label: 'Open Popover',
                        isExpanded: true,
                        onPressed: () async {
                          await AegisAnchoredPopover.show<void>(
                            context: context,
                            anchorRect: const Rect.fromLTWH(100, 120, 120, 48),
                            title: 'Calculation Details',
                            child: const Text('4010-GROSS_SALES'),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          for (final trigger in ['Open Modal', 'Open Drawer', 'Open Popover']) {
            await tester.tap(find.text(trigger));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await _expectGuidelines(tester);
            await tester.tap(find.byTooltip('Close'));
            await tester.pumpAndSettle();
          }
        } finally {
          semantics.dispose();
        }
      });
    }
  });
}

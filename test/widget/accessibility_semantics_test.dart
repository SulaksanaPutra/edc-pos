import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/responsive_scaffold.dart';
import 'package:pos/core/ui/layout/top_status_bar.dart';
import 'package:pos/core/ui/overlays/anchored_popover.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/overlays/slide_over_drawer.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/count_badge.dart';
import 'package:pos/core/ui/primitives/countdown_badge.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/destructive_button.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/ios_switch.dart';
import 'package:pos/core/ui/primitives/ledger_table.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pin_dots.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/qr_canvas.dart';
import 'package:pos/core/ui/primitives/qty_stepper.dart';
import 'package:pos/core/ui/primitives/search_field.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/segmented_control.dart';
import 'package:pos/core/ui/primitives/settings_group.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';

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
  return MaterialApp(theme: PosTheme.light, home: child);
}

Widget _buildAllPrimitivesShowcase({required VoidCallback onAction}) {
  return SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SurfaceCard(
          semanticLabel: 'Order Summary Card',
          onTap: onAction,
          child: const InsetContainer(hasBorder: true, child: CurrencyText(amountMinor: 150000)),
        ),
        const SizedBox(height: Spacing.md),
        PrimaryButton(label: 'Charge Order', onPressed: onAction),
        const SizedBox(height: Spacing.sm),
        SecondaryButton(label: 'Hold Order', isExpanded: true, onPressed: onAction),
        const SizedBox(height: Spacing.sm),
        DestructiveButton(label: 'Void Sale', isExpanded: true, onPressed: onAction),
        const SizedBox(height: Spacing.md),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            const CountBadge(label: '3'),
            const IconBadge(icon: LucideIcons.store, semanticLabel: 'POS Terminal'),
            PosFilterChip(label: 'Coffee', selected: true, onSelected: (_) => onAction()),
            StatusPill(
              label: 'System Ready',
              tone: StatusTone.ready,
              showChevron: true,
              onTap: onAction,
            ),
          ],
        ),
        const SizedBox(height: Spacing.md),
        SegmentedControl<String>(
          size: SegmentedSize.cashier,
          selectedValue: 'none',
          onChanged: (_) => onAction(),
          options: const [
            SegmentOption<String>(value: 'none', label: 'None'),
            SegmentOption<String>(value: 'member', label: 'Member 10%'),
          ],
        ),
        const SizedBox(height: Spacing.md),
        IosSwitch(
          value: true,
          semanticLabel: 'Enable Printer Backup',
          onChanged: (_) => onAction(),
        ),
        const SizedBox(height: Spacing.md),
        QtyStepper(quantity: 2, itemName: 'Latte', onDecrement: onAction, onIncrement: onAction),
        const SizedBox(height: Spacing.md),
        SearchField(onScanTap: onAction, onClear: onAction),
        const SizedBox(height: Spacing.md),
        const CalloutBanner(
          tone: CalloutTone.warning,
          title: 'Printer Paper Low',
          message: 'Switch to backup printer before next shift.',
        ),
        const SizedBox(height: Spacing.md),
        const PinDots(enteredLength: 3),
        const SizedBox(height: Spacing.md),
        NumericKeypad(onDigitPressed: (_) => onAction(), onBackspace: onAction),
        const SizedBox(height: Spacing.md),
        const SettingsGroup(
          header: 'CHECKS',
          children: [
            Padding(padding: EdgeInsets.all(Spacing.md), child: Text('Device Integrity: Verified')),
          ],
        ),
        const SizedBox(height: Spacing.md),
        const CountdownBadge(remainingMs: 90000, prefix: 'Expires in'),
        const SizedBox(height: Spacing.md),
        const QrCanvas(
          data: '00020101021226680016ID.CO.QRIS.WWW',
          semanticLabel: 'QRIS Payment Code',
        ),
        const SizedBox(height: Spacing.md),
        const DoubleEntryLedgerTable(
          entries: [
            LedgerEntryRow(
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
  group('ResponsiveScaffold', () {
    test('computes deterministic breakpoint and margins at 900dp', () {
      expect(ResponsiveScaffold.isTabletWidth(900), isTrue);
      expect(ResponsiveScaffold.isTabletWidth(899.9), isFalse);
      expect(ResponsiveScaffold.pageMarginForWidth(1180), Spacing.pageMargin);
      expect(ResponsiveScaffold.pageMarginForWidth(390), Spacing.pageMarginMobile);
    });

    testWidgets('renders split-pane tablet layout with 20dp margins at 1180x820', (tester) async {
      await _setViewport(tester, _tabletSize);
      await tester.pumpWidget(
        _harness(
          const ResponsiveScaffold(
            topBar: TopStatusBar.preShift(
              storeName: 'Dummy Store',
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
      expect(leftRect.left, Spacing.pageMargin);
      expect(rightRect.left, greaterThan(leftRect.right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders single-column + sticky bottom dock with 16dp margins at 390x844', (
      tester,
    ) async {
      await _setViewport(tester, _mobileSize);
      await tester.pumpWidget(
        _harness(
          const ResponsiveScaffold(
            topBar: TopStatusBar.preShift(
              storeName: 'Dummy Store',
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
      expect(leftRect.left, Spacing.pageMarginMobile);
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
              ResponsiveScaffold(
                topBar: TopStatusBar.activeRegister(
                  storeName: 'Dummy Store',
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
                secondaryPane: const SurfaceCard(child: Text('Cart Panel')),
                bottomDock: Padding(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: PrimaryButton(label: 'Review Cart', onPressed: () => taps++),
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
              ResponsiveScaffold(
                body: Builder(
                  builder: (context) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrimaryButton(
                        label: 'Open Modal',
                        onPressed: () async {
                          await ModalSheet.show<void>(
                            context: context,
                            title: 'Terminal Health',
                            child: const Text('All checks passed.'),
                          );
                        },
                      ),
                      const SizedBox(height: Spacing.sm),
                      SecondaryButton(
                        label: 'Open Drawer',
                        isExpanded: true,
                        onPressed: () async {
                          await SlideOverDrawer.show<void>(
                            context: context,
                            title: 'Held Orders',
                            child: const Text('No held orders.'),
                          );
                        },
                      ),
                      const SizedBox(height: Spacing.sm),
                      SecondaryButton(
                        label: 'Open Popover',
                        isExpanded: true,
                        onPressed: () async {
                          await AnchoredPopover.show<void>(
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

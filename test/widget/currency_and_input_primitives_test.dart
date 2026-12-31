import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_ios_switch.dart';
import 'package:pos/core/ui/primitives/pos_qty_stepper.dart';
import 'package:pos/core/ui/primitives/pos_search_field.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      builder: idrMoneyBuilder,
      theme: PosTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(padding: const EdgeInsets.all(Spacing.lg), child: child),
        ),
      ),
    );
  }

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('PosCurrencyText', () {
    testWidgets('formats positive, negative, and zero IDR with tabular figures', (tester) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              PosCurrencyText(amountMinor: 163836),
              PosCurrencyText(amountMinor: -16400),
              PosCurrencyText(amountMinor: 0, showPlusSign: true),
            ],
          ),
        ),
      );

      expect(find.text('Rp 163.836'), findsOneWidget);
      expect(find.text('-Rp 16.400'), findsOneWidget);
      expect(find.text('+Rp 0'), findsOneWidget);

      final textWidget = tester.widget<Text>(find.text('Rp 163.836'));
      expect(textWidget.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('PosQtyStepper', () {
    testWidgets('enforces 48dp hit zones, semantics, and callbacks', (tester) async {
      var qty = 2;
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return PosQtyStepper(
                quantity: qty,
                itemName: 'Kopi Susu',
                onDecrement: () => setState(() => qty--),
                onIncrement: () => setState(() => qty++),
              );
            },
          ),
        ),
      );

      final decSize = tester.getSize(find.byKey(const ValueKey<String>('qty-stepper-decrement')));
      final incSize = tester.getSize(find.byKey(const ValueKey<String>('qty-stepper-increment')));
      expect(decSize.width, greaterThanOrEqualTo(48));
      expect(decSize.height, greaterThanOrEqualTo(48));
      expect(incSize.width, greaterThanOrEqualTo(48));
      expect(incSize.height, greaterThanOrEqualTo(48));

      expect(find.bySemanticsLabel('Decrease quantity for Kopi Susu'), findsOneWidget);
      expect(find.bySemanticsLabel('Increase quantity for Kopi Susu'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('qty-stepper-increment')));
      await tester.pump();
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('qty-stepper-decrement')));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);
    });
  });

  group('PosSearchField', () {
    testWidgets('shows clear button when non-empty and fires scan callback', (tester) async {
      var lastValue = '';
      var scanTaps = 0;

      await tester.pumpWidget(
        wrap(PosSearchField(onChanged: (value) => lastValue = value, onScanTap: () => scanTaps++)),
      );

      expect(find.byKey(const ValueKey<String>('pos-search-field-clear')), findsNothing);

      await tester.enterText(find.byKey(const ValueKey<String>('pos-search-field-input')), 'Latte');
      await tester.pump();
      expect(lastValue, 'Latte');
      expect(find.byKey(const ValueKey<String>('pos-search-field-clear')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('pos-search-field-clear')));
      await tester.pump();
      expect(lastValue, '');

      final scanSize = tester.getSize(find.byKey(const ValueKey<String>('pos-search-field-scan')));
      expect(scanSize.width, 48);
      expect(scanSize.height, 48);

      await tester.tap(find.byKey(const ValueKey<String>('pos-search-field-scan')));
      await tester.pump();
      expect(scanTaps, 1);
    });
  });

  group('PosIosSwitch', () {
    testWidgets('toggles value with primary and warning tones and >= 48dp target', (tester) async {
      var primaryOn = false;
      var warningOn = true;

      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: <Widget>[
                  PosIosSwitch(
                    value: primaryOn,
                    semanticLabel: 'Randomize PIN keypad',
                    onChanged: (value) => setState(() => primaryOn = value),
                  ),
                  PosIosSwitch(
                    value: warningOn,
                    tone: SwitchTone.warning,
                    semanticLabel: 'Inject timeout fault',
                    onChanged: (value) => setState(() => warningOn = value),
                  ),
                ],
              );
            },
          ),
        ),
      );

      final switchFinder = find.bySemanticsLabel('Randomize PIN keypad');
      expect(switchFinder, findsOneWidget);
      final size = tester.getSize(switchFinder);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(primaryOn, isTrue);

      await tester.tap(find.bySemanticsLabel('Inject timeout fault'));
      await tester.pumpAndSettle();
      expect(warningOn, isFalse);
    });
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets('meets accessibility guidelines at '
        '${viewport.width.toInt()}x${viewport.height.toInt()}', (tester) async {
      await setViewport(tester, viewport);
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          wrap(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const PosCurrencyText(amountMinor: 163836),
                const SizedBox(height: Spacing.md),
                PosQtyStepper(
                  quantity: 2,
                  itemName: 'Kopi Susu',
                  onDecrement: () {},
                  onIncrement: () {},
                ),
                const SizedBox(height: Spacing.md),
                PosSearchField(onChanged: (_) {}, onScanTap: () {}),
                const SizedBox(height: Spacing.md),
                PosIosSwitch(
                  value: true,
                  tone: SwitchTone.warning,
                  semanticLabel: 'Enable chaos fault',
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        );

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semanticsHandle.dispose();
      }
    });
  }
}

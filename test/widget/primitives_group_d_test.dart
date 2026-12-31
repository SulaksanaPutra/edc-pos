import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_settings_group.dart';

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

  group('PosNumericKeypad', () {
    test('buildDigitOrder is deterministic and shuffles with seed', () {
      final standard = PosNumericKeypad.buildDigitOrder();
      expect(standard, <String>['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']);

      final firstRun = PosNumericKeypad.buildDigitOrder(randomizeDigits: true, shuffleSeed: 42);
      final secondRun = PosNumericKeypad.buildDigitOrder(randomizeDigits: true, shuffleSeed: 42);
      final otherSeed = PosNumericKeypad.buildDigitOrder(randomizeDigits: true, shuffleSeed: 99);

      expect(firstRun, equals(secondRun));
      expect(firstRun.toSet().length, 10);
      expect(firstRun, isNot(equals(standard)));
      expect(firstRun, isNot(equals(otherSeed)));
    });

    testWidgets('pinCircular enforces 64dp key height and dispatches taps', (
      WidgetTester tester,
    ) async {
      final tapped = <String>[];
      var cleared = 0;
      var backspaced = 0;

      await tester.pumpWidget(
        wrap(
          PosNumericKeypad(
            onDigitPressed: tapped.add,
            onClear: () => cleared++,
            onBackspace: () => backspaced++,
          ),
        ),
      );

      final keySize = tester.getSize(find.byKey(const ValueKey<String>('keypad-digit-5')));
      expect(keySize.height, greaterThanOrEqualTo(64.0));

      await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-5')));
      await tester.tap(find.byKey(const ValueKey<String>('keypad-clear')));
      await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
      await tester.pump();

      expect(tapped, <String>['5']);
      expect(cleared, 1);
      expect(backspaced, 1);
    });

    testWidgets('currencyGrid enforces 56dp height and emits 000', (WidgetTester tester) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        wrap(
          PosNumericKeypad(
            mode: KeypadMode.currencyGrid,
            onDigitPressed: tapped.add,
            onBackspace: () {},
          ),
        ),
      );

      final keySize = tester.getSize(find.byKey(const ValueKey<String>('keypad-triple-zero')));
      expect(keySize.height, greaterThanOrEqualTo(56.0));

      await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
      await tester.pump();
      expect(tapped, <String>['000']);
    });
  });

  group('PosPinDots, PosSettingsGroup, PosCalloutBanner', () {
    testWidgets('PosPinDots announces count only and shows error caption', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const PosPinDots(
            enteredLength: 4,
            hasError: true,
            errorMessage: 'Incorrect supervisor PIN',
            shakeKey: 1,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Passcode: 4 of 6 digits entered'), findsOneWidget);
      expect(find.text('Incorrect supervisor PIN'), findsOneWidget);
    });

    testWidgets('PosSettingsGroup renders header, rows, and footer', (WidgetTester tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          PosSettingsGroup(
            header: 'Terminal Hardware',
            footer: 'Managed via local HAL',
            children: <Widget>[
              KeyValueRow(
                label: 'EDC Reader',
                value: 'COM3',
                isMonoValue: true,
                onTap: () => tapped++,
              ),
              const KeyValueRow(label: 'Printer', value: 'Ready'),
            ],
          ),
        ),
      );

      expect(find.text('TERMINAL HARDWARE'), findsOneWidget);
      expect(find.text('Managed via local HAL'), findsOneWidget);
      await tester.tap(find.text('EDC Reader'));
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('PosCalloutBanner renders all 4 semantic tones', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrap(
          Column(
            children: <Widget>[
              for (final tone in CalloutTone.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.sm),
                  child: PosCalloutBanner(
                    tone: tone,
                    title: 'Alert ${tone.name}',
                    message: 'Details for ${tone.name}',
                  ),
                ),
            ],
          ),
        ),
      );

      for (final tone in CalloutTone.values) {
        expect(find.text('Alert ${tone.name}'), findsOneWidget);
      }
    });
  });
}

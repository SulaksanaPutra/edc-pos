import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  group('AegisNumericKeypad', () {
    test('buildDigitOrder is deterministic and shuffles with seed', () {
      final standard = AegisNumericKeypad.buildDigitOrder();
      expect(standard, <String>['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']);

      final firstRun = AegisNumericKeypad.buildDigitOrder(randomizeDigits: true, shuffleSeed: 42);
      final secondRun = AegisNumericKeypad.buildDigitOrder(randomizeDigits: true, shuffleSeed: 42);
      final otherSeed = AegisNumericKeypad.buildDigitOrder(randomizeDigits: true, shuffleSeed: 99);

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
          AegisNumericKeypad(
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
          AegisNumericKeypad(
            mode: AegisKeypadMode.currencyGrid,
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

  group('AegisPinDots, AegisSettingsGroup, AegisCalloutBanner', () {
    testWidgets('AegisPinDots announces count only and shows error caption', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const AegisPinDots(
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

    testWidgets('AegisSettingsGroup renders header, rows, and footer', (WidgetTester tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          AegisSettingsGroup(
            header: 'Terminal Hardware',
            footer: 'Managed via local HAL',
            children: <Widget>[
              AegisKeyValueRow(
                label: 'EDC Reader',
                value: 'COM3',
                isMonoValue: true,
                onTap: () => tapped++,
              ),
              const AegisKeyValueRow(label: 'Printer', value: 'Ready'),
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

    testWidgets('AegisCalloutBanner renders all 4 semantic tones', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrap(
          Column(
            children: <Widget>[
              for (final tone in AegisCalloutTone.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: AegisSpacing.sm),
                  child: AegisCalloutBanner(
                    tone: tone,
                    title: 'Alert ${tone.name}',
                    message: 'Details for ${tone.name}',
                  ),
                ),
            ],
          ),
        ),
      );

      for (final tone in AegisCalloutTone.values) {
        expect(find.text('Alert ${tone.name}'), findsOneWidget);
      }
    });
  });
}

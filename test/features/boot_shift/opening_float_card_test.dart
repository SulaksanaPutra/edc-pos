import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/opening_float_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<int>> pumpCardAndOpenModal(
    WidgetTester tester, {
    int initialAmountMinor = 1500000,
  }) async {
    final submitted = <int>[];
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AegisTheme.light,
        home: Scaffold(
          body: Center(
            child: OpeningFloatCard(
              openingFloatMinor: initialAmountMinor,
              defaultFloatMinor: 1500000,
              priorDropMinor: 500000,
              onSelectDefault: () {},
              onSelectPriorDrop: () {},
              onCustomFloatChanged: submitted.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('opening-float-edit-tap')));
    await tester.pumpAndSettle();
    return submitted;
  }

  TextField findFloatField(WidgetTester tester) {
    return tester.widget<TextField>(find.byKey(const ValueKey<String>('custom-float-input')));
  }

  testWidgets('disables soft keyboard, cursor, and selection handles on float input', (
    tester,
  ) async {
    await pumpCardAndOpenModal(tester);

    final field = findFloatField(tester);
    expect(field.readOnly, isTrue);
    expect(field.keyboardType, TextInputType.none);
    expect(field.enableInteractiveSelection, isFalse);
    expect(field.showCursor, isFalse);
    expect(field.decoration?.prefixText, 'Rp ');
    expect(field.controller?.text, '1.500.000');

    await tester.tap(find.byKey(const ValueKey<String>('custom-float-input')));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('custom-float-apply')), findsOneWidget);
  });

  testWidgets('formats IDR live for digits, triple zero, and backspace then parses exact int', (
    tester,
  ) async {
    final submitted = await pumpCardAndOpenModal(tester, initialAmountMinor: 0);
    expect(findFloatField(tester).controller?.text, '0');

    // Leading zeros stay normalized to 0.
    await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '0');

    // Enter 1, 5, 0, 000 => 1.500.000.
    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-1')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '1');

    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-5')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '15');

    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-0')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '150');

    await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '150.000');

    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-0')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '1.500.000');

    // Backspace removes one digit and re-formats.
    await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '150.000');

    // Restore trailing zero and submit exact integer minor units.
    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-0')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '1.500.000');

    await tester.tap(find.byKey(const ValueKey<String>('custom-float-apply')));
    await tester.pumpAndSettle();
    expect(submitted, <int>[1500000]);
  });

  testWidgets('enforces 10-digit guard and rejects empty submit', (tester) async {
    final submitted = await pumpCardAndOpenModal(tester, initialAmountMinor: 1234567890);
    expect(findFloatField(tester).controller?.text, '1.234.567.890');

    // Additional digits are ignored beyond 10 digits.
    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-9')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '1.234.567.890');

    await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
    await tester.pump();
    expect(findFloatField(tester).controller?.text, '1.234.567.890');

    // Backspace all 10 digits to empty and verify validation error on submit.
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
    }
    await tester.pump();
    expect(findFloatField(tester).controller?.text, isEmpty);

    await tester.tap(find.byKey(const ValueKey<String>('custom-float-apply')));
    await tester.pump();
    expect(find.text('Enter a whole non-negative IDR integer amount.'), findsOneWidget);
    expect(submitted, isEmpty);
  });

  testWidgets('allows submitting zero as a valid non-negative float', (tester) async {
    final submitted = await pumpCardAndOpenModal(tester, initialAmountMinor: 0);
    await tester.tap(find.byKey(const ValueKey<String>('custom-float-apply')));
    await tester.pumpAndSettle();
    expect(submitted, <int>[0]);
  });
}

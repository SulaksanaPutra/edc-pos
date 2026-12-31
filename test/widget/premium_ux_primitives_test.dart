import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_press_scale.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  testWidgets('PosCurrencyText smoothly animates amount changes when animate is true', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(body: PosCurrencyText(amountMinor: 25000, animate: true)),
      ),
    );
    expect(find.text('Rp 25.000'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(body: PosCurrencyText(amountMinor: 75000, animate: true)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp 75.000'), findsOneWidget);
  });

  testWidgets('PosPressScale scales down on pointer down and restores on pointer up', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: Center(
            child: PosPressScale(child: SizedBox(width: 100, height: 60, child: Text('Tap me'))),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.text('Tap me')));
    await tester.pump();
    final downScale = tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(downScale, lessThan(1.0));

    await gesture.up();
    await tester.pumpAndSettle();
    final upScale = tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(upScale, 1.0);
  });

  testWidgets('PosToast shows confirmation pill and auto-dismisses cleanly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => PosToast.show(
                context,
                message: 'Order held',
                duration: const Duration(milliseconds: 500),
              ),
              child: const Text('Trigger'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pump();
    expect(find.text('Order held'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Order held'), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  testWidgets('PosSelectField opens a full-width menu aligned to its trigger and selects options', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selected = 'cash';

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                padding: const EdgeInsets.all(40),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 520,
                    child: PosSelectField<String>(
                      labelText: 'Payment Method',
                      value: selected,
                      options: const <PosSelectOption<String>>[
                        PosSelectOption<String>(value: 'cash', label: 'Cash'),
                        PosSelectOption<String>(value: 'qris', label: 'QRIS'),
                        PosSelectOption<String>(
                          value: 'va',
                          label: 'Virtual Account',
                          subtitle: 'Unavailable offline',
                          enabled: false,
                        ),
                      ],
                      onChanged: (value) => setState(() => selected = value),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    final triggerRect = tester.getRect(find.byType(InkWell));
    expect(triggerRect.width, 520);

    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();

    final optionSurface = find.ancestor(of: find.text('QRIS'), matching: find.byType(ClipRRect));
    final menuRect = tester.getRect(optionSurface.first);
    expect(menuRect.width, 520);
    expect(menuRect.left, triggerRect.left);

    await tester.tap(find.text('Virtual Account'));
    await tester.pumpAndSettle();
    expect(selected, 'cash');
    expect(find.text('QRIS'), findsOneWidget);

    await tester.tap(find.text('QRIS'));
    await tester.pumpAndSettle();
    expect(selected, 'qris');
  });
}

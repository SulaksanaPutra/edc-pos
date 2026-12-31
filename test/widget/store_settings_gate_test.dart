import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  for (final mode in AccessMode.values) {
    testWidgets('sales stay blocked in ${mode.name} until settings arrive', (tester) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final sl = GetIt.asNewInstance();
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await registerStagingDependencies(
        tenant: DefaultModule.instance,
        locator: sl,
        databaseOverride: db,
      );
      await tester.pumpWidget(
        PosApp(
          router: createPosRouter(
            navGuard: sl<PaymentNavGuard>(),
            environmentLabel: 'STAGING',
            chaosEnabled: false,
            initialLocation: Routes.register,
            initialAccessMode: mode,
            locator: sl,
          ),
          environmentLabel: 'STAGING',
          chaosEnabled: false,
          sessionContext: sl<SessionContext>(),
          masterDataSync: sl<MasterDataSyncPort>(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Store Settings Not Loaded'), findsOneWidget);
      expect(find.byType(RegisterScreen), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('store-settings-retry-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsNothing);

      await seedStore(db);
      await tester.tap(find.byKey(const ValueKey<String>('store-settings-retry-btn')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Store Settings Not Loaded'), findsNothing);
      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  }

  for (final (builder, amount, zeros, prefix) in <(TransitionBuilder, String, String, String)>[
    (usdMoneyBuilder, r'$12.34', '00', r'$'),
    (idrMoneyBuilder, 'Rp 1.234', '000', 'Rp '),
  ]) {
    testWidgets('amounts, fields and keypad follow the store currency ($amount)', (tester) async {
      final digits = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: PosTheme.light,
          builder: builder,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                const PosCurrencyText(amountMinor: 1234),
                const PosTextField.currency(labelText: 'Amount'),
                PosNumericKeypad(
                  mode: KeypadMode.currencyGrid,
                  onDigitPressed: digits.add,
                  onBackspace: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text(amount), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration?.prefixText, prefix);
      await tester.tap(find.text(zeros));
      expect(digits, <String>[zeros]);
    });
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/custom_amount_keypad_bloc.dart';
import 'package:pos/features/register/presentation/widgets/custom_amount_keypad_pane.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 1000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _FakeHeldRepo implements HeldOrderRepositoryPort {
  final StreamController<int> _ctrl = StreamController<int>.broadcast();
  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async => false;
  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
  @override
  Future<int> getHeldOrdersCount(String shiftId) async => 0;
  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async => const <OrderLineItem>[];
  @override
  Future<void> parkHeldOrder({
    required Order order,
    required List<OrderLineItem> lineItems,
  }) async {}
  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async => null;
  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _ctrl.stream;
  @override
  Future<void> dispose() => _ctrl.close();
}

void main() {
  test(
    'CustomAmountKeypadBloc enforces leading zero guard, 9-digit cap, and additive presets',
    () async {
      final bloc = CustomAmountKeypadBloc()
        ..add(const CustomAmountDigitAppended('0'))
        ..add(const CustomAmountDigitAppended('000'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.amountMinor, 0);

      bloc
        ..add(const CustomAmountDigitAppended('1'))
        ..add(const CustomAmountDigitAppended('5'))
        ..add(const CustomAmountDigitAppended('000'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.amountMinor, 15000);

      bloc.add(const CustomAmountPresetAdded(10000));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.amountMinor, 25000);

      bloc
        ..add(const CustomAmountCleared())
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'))
        ..add(const CustomAmountDigitAppended('9'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.amountMinor, 999999999);
      expect(bloc.state.isAtCap, isTrue);

      await bloc.close();
    },
  );

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'adds custom item with note and presets to CartBloc and passes a11y at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final heldRepo = _FakeHeldRepo();
        final cartBloc = CartBloc(
          settings: idrStoreMoney,
          heldOrderDao: heldRepo,
          clock: _FakeClock(),
          shiftId: 'shift-1',
          operatorId: 'op-1',
        );
        final keypadBloc = CustomAmountKeypadBloc();
        addTearDown(() async {
          await cartBloc.close();
          await keypadBloc.close();
          await heldRepo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: BlocProvider<CustomAmountKeypadBloc>.value(
                value: keypadBloc,
                child: const Scaffold(body: CustomAmountKeypadPane()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final presetRects = <Rect>[
          for (final preset in idrStoreMoney.customAmountPresets)
            tester.getRect(find.byKey(ValueKey<String>('custom-keypad-preset-${preset.minor}'))),
        ];
        for (final rect in presetRects.skip(1)) {
          expect(rect.center.dy, closeTo(presetRects.first.center.dy, 0.1));
        }
        if (viewport.width >= 900) {
          final scrollRect = tester.getRect(
            find.byKey(const ValueKey<String>('custom-keypad-presets-scroll')),
          );
          expect(presetRects.last.right, lessThanOrEqualTo(scrollRect.right + 0.1));
        }

        await tester.enterText(
          find.byKey(const ValueKey<String>('custom-keypad-note')),
          'this is custom order',
        );
        final preset25000 = find.byKey(const ValueKey<String>('custom-keypad-preset-25000'));
        await tester.ensureVisible(preset25000);
        await tester.pumpAndSettle();
        await tester.tap(preset25000);
        await tester.pumpAndSettle();
        expect(keypadBloc.state.amountMinor, 25000);

        await tester.tap(find.byKey(const ValueKey<String>('custom-keypad-add-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pumpAndSettle();
        expect(cartBloc.state.items.single.unitPriceMinor, 25000);
        expect(cartBloc.state.items.single.name, 'This Is Custom Order');
        expect(cartBloc.state.items.single.customNote, isNull);
        expect(keypadBloc.state.amountMinor, 0);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}

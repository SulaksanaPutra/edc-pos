import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/custom_amount_keypad_cubit.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/custom_amount_keypad_pane.dart';
import 'package:aegistill_mpos/ports/held_order_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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
  Future<void> dispose() => _ctrl.close();
}

void main() {
  test(
    'CustomAmountKeypadCubit enforces leading zero guard, 9-digit cap, and additive presets',
    () async {
      final cubit = CustomAmountKeypadCubit()
        ..appendDigit('0')
        ..appendDigit('000');
      expect(cubit.state.amountMinor, 0);

      cubit
        ..appendDigit('1')
        ..appendDigit('5')
        ..appendDigit('000');
      expect(cubit.state.amountMinor, 15000);

      cubit.addPreset(10000);
      expect(cubit.state.amountMinor, 25000);

      // 9-digit cap test
      cubit
        ..clear()
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9')
        ..appendDigit('9');
      expect(cubit.state.amountMinor, 999999999);
      expect(cubit.state.isAtCap, isTrue);

      await cubit.close();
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
          heldOrderDao: heldRepo,
          clock: _FakeClock(),
          shiftId: 'shift-1',
          operatorId: 'op-1',
        );
        final keypadCubit = CustomAmountKeypadCubit();
        addTearDown(() async {
          await cartBloc.close();
          await keypadCubit.close();
          await heldRepo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: BlocProvider<CustomAmountKeypadCubit>.value(
                value: keypadCubit,
                child: const Scaffold(body: CustomAmountKeypadPane()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final presetRects = <Rect>[
          for (final preset in CustomAmountKeypadPane.additivePresetsMinor)
            tester.getRect(find.byKey(ValueKey<String>('custom-keypad-preset-$preset'))),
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
          'Service Fee',
        );
        final preset25000 = find.byKey(const ValueKey<String>('custom-keypad-preset-25000'));
        await tester.ensureVisible(preset25000);
        await tester.pumpAndSettle();
        await tester.tap(preset25000);
        await tester.pumpAndSettle();
        expect(keypadCubit.state.amountMinor, 25000);

        await tester.tap(find.byKey(const ValueKey<String>('custom-keypad-add-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pumpAndSettle();
        expect(cartBloc.state.items.single.unitPriceMinor, 25000);
        expect(cartBloc.state.items.single.name, 'Service Fee');
        expect(keypadCubit.state.amountMinor, 0);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}

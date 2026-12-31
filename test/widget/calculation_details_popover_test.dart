import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/calculation_details_popover.dart';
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
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'displays live tax breakdown and expands canonical 8-account CoA table at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final heldRepo = _FakeHeldRepo();
        final cartBloc =
            CartBloc(
                settings: idrStoreMoney,
                heldOrderDao: heldRepo,
                clock: _FakeClock(),
                shiftId: 'shift-1',
                operatorId: 'op-1',
              )
              ..add(
                const CartItemAdded(
                  CatalogItem(
                    id: 'c1',
                    sku: 'BEV-001',
                    name: 'Espresso',
                    categoryId: 'cat-bev',
                    categoryName: 'Beverages',
                    unitPriceMinor: Money(100000, idr),
                  ),
                ),
              )
              ..add(const CartDiscountModeChanged(DiscountMode.member10));
        addTearDown(() async {
          await cartBloc.close();
          await heldRepo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: const Scaffold(
                body: Center(child: SizedBox(width: 320, child: CalculationDetailsPopover())),
              ),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(find.text('Subtotal'), findsOneWidget);
        expect(find.text('Discount'), findsOneWidget);
        expect(find.text('After Discount'), findsOneWidget);
        expect(find.text('PPN 11%'), findsOneWidget);
        expect(find.text('Rounding'), findsNothing);
        expect(find.text('Service Fee'), findsNothing);
        expect(find.text('Account Details'), findsOneWidget);
        expect(find.text('Member Discount (10%)'), findsNothing);
        expect(find.text('Net Taxable Subtotal'), findsNothing);
        expect(find.textContaining("Banker's"), findsNothing);
        expect(find.text('Cash Rounding (50)'), findsNothing);
        expect(find.text('Merchant Surcharge'), findsNothing);
        expect(find.text('View Accounting Mapping'), findsNothing);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));

          await tester.tap(find.byKey(const ValueKey<String>('calc-details-coa-toggle')));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey<String>('calc-details-coa-table')), findsOneWidget);
          expect(
            find.textContaining(AccountCode.grossSales.wireValue, findRichText: true),
            findsWidgets,
          );
          expect(
            find.textContaining(AccountCode.taxPayable.wireValue, findRichText: true),
            findsOneWidget,
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('hides zero-amount optional rows when discount and rounding are zero', (
    tester,
  ) async {
    final heldRepo = _FakeHeldRepo();
    final cartBloc =
        CartBloc(
          settings: idrStoreMoney,
          heldOrderDao: heldRepo,
          clock: _FakeClock(),
          shiftId: 'shift-1',
          operatorId: 'op-1',
        )..add(
          const CartItemAdded(
            CatalogItem(
              id: 'c1',
              sku: 'BEV-001',
              name: 'Espresso',
              categoryId: 'cat-bev',
              categoryName: 'Beverages',
              unitPriceMinor: Money(100000, idr),
            ),
          ),
        );
    addTearDown(() async {
      await cartBloc.close();
      await heldRepo.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: const Scaffold(
            body: Center(child: SizedBox(width: 320, child: CalculationDetailsPopover())),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();

    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('PPN 11%'), findsOneWidget);
    expect(find.text('Discount'), findsNothing);
    expect(find.text('After Discount'), findsNothing);
    expect(find.text('Rounding'), findsNothing);
    expect(find.text('Service Fee'), findsNothing);
    expect(find.text('Account Details'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('calc-details-coa-table')), findsNothing);
  });
}

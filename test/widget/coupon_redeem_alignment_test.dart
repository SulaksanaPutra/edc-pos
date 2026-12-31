import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _FakeCouponPort implements CouponPort {
  @override
  Future<Result<AppliedCoupon>> validateCoupon({
    required String code,
    required Money subtotalMinor,
  }) async {
    if (code.trim().toUpperCase() == 'MEMBER10') {
      return const Ok<AppliedCoupon>(
        AppliedCoupon(
          minSubtotalMinor: zeroIdr,
          code: 'MEMBER10',
          label: 'Member 10% off',
          discountType: CouponDiscountType.percentage,
          discountValue: 1000,
        ),
      );
    }
    return const Err<AppliedCoupon>(ResultError(message: 'Coupon code not found.'));
  }

  @override
  Future<List<AppliedCoupon>> getActiveCoupons() async => const <AppliedCoupon>[];

  @override
  Future<CouponScanSession> createCouponSession({required String terminalId}) async =>
      CouponScanSession(
        sessionId: 'CPN-0001-TEST01',
        terminalId: terminalId,
        qrPayload: 'COUPON:CPN-0001-TEST01:$terminalId:1735000000000:NONCE:SIG',
        issuedAtServerMs: 1735000000000,
        expiresAtServerMs: 1735000060000,
      );

  @override
  Stream<String> watchCouponSession({required String sessionId}) => const Stream<String>.empty();

  @override
  Future<void> dispose() async {}
}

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
  final StreamController<int> _controller = StreamController<int>.broadcast();
  @override
  Future<void> parkHeldOrder({
    required Order order,
    required List<OrderLineItem> lineItems,
  }) async {}
  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
  @override
  Future<int> getHeldOrdersCount(String shiftId) async => 0;
  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _controller.stream;
  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async => const <OrderLineItem>[];
  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async => null;
  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async => false;
  @override
  Future<void> dispose() => _controller.close();
}

const CatalogItem _kopi = CatalogItem(
  id: 'cat-1',
  sku: 'BEV-001',
  name: 'Kopi Susu Gula Aren',
  categoryId: 'cat-bev',
  categoryName: 'Beverages',
  unitPriceMinor: Money(28000, idr),
);

const CatalogItem _oat = CatalogItem(
  id: 'cat-2',
  sku: 'BEV-002',
  name: 'Oat Milk Latte',
  categoryId: 'cat-bev',
  categoryName: 'Beverages',
  unitPriceMinor: Money(42000, idr),
);

Widget _simulatedKeyboard({required double height}) {
  return Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    height: height,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFD1D5DB),
        border: Border(top: BorderSide(color: PosColors.outlineVariant)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (final row in const <List<String>>[
            <String>['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
            <String>['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
            <String>['Z', 'X', 'C', 'V', 'B', 'N', 'M', '⌫'],
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (final key in row)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(color: Color(0x22000000), offset: Offset(0, 1)),
                        ],
                      ),
                      child: Text(key, style: PosTypography.labelMd),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('coupon input and Apply button heights match and keyboard lifts panel', (
    tester,
  ) async {
    final heldRepo = _FakeHeldRepo();
    final cartBloc =
        CartBloc(
            settings: idrStoreMoney,
            heldOrderDao: heldRepo,
            clock: _FakeClock(),
            couponPort: _FakeCouponPort(),
            shiftId: 'shift-1',
            operatorId: 'op-guest',
          )
          ..add(const CartItemAdded(_kopi))
          ..add(const CartItemAdded(_oat));

    addTearDown(() async {
      await cartBloc.close();
      await heldRepo.dispose();
    });

    final boundaryKey = GlobalKey();
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget buildTablet({double keyboardHeight = 0}) {
      return MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(1180, 820),
            viewInsets: EdgeInsets.only(bottom: keyboardHeight),
          ),
          child: RepaintBoundary(
            key: boundaryKey,
            child: Scaffold(
              backgroundColor: PosColors.surface,
              resizeToAvoidBottomInset: false,
              body: Stack(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Container(
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                        decoration: const BoxDecoration(
                          color: PosColors.surfaceContainer,
                          border: Border(bottom: BorderSide(color: PosColors.outlineVariant)),
                        ),
                        child: const Row(
                          children: <Widget>[
                            Text('Welcome to Dummy Store', style: PosTypography.titleMd),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            const Expanded(
                              flex: 3,
                              child: Center(
                                child: SizedBox(
                                  width: 240,
                                  child: TextField(
                                    key: ValueKey<String>('sibling-catalog-search'),
                                    decoration: InputDecoration(hintText: 'Catalog Search'),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: BlocProvider<CartBloc>.value(
                                value: cartBloc,
                                child: CartPanel(
                                  accessMode: AccessMode.selfCheckout,
                                  onHoldOrder: () {},
                                  onSplitPayment: () {},
                                  onCharge: () {},
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (keyboardHeight > 0) _simulatedKeyboard(height: keyboardHeight),
                ],
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildTablet());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('cart-coupon-open-modal-btn')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('cart-coupon-open-modal-btn')));
    await tester.pumpAndSettle();

    final inputRect = tester.getRect(find.byKey(const ValueKey<String>('cart-coupon-input')));
    final btnRect = tester.getRect(find.byKey(const ValueKey<String>('cart-coupon-apply-btn')));
    expect(inputRect.height, greaterThanOrEqualTo(48));
    expect(btnRect.height, greaterThanOrEqualTo(48));

    await tester.pumpWidget(buildTablet(keyboardHeight: 300));
    await tester.enterText(find.byKey(const ValueKey<String>('cart-coupon-input')), 'MEMBER10');
    await tester.pumpAndSettle();

    final inputRectKb = tester.getRect(find.byKey(const ValueKey<String>('cart-coupon-input')));
    final btnRectKb = tester.getRect(find.byKey(const ValueKey<String>('cart-coupon-apply-btn')));
    expect(inputRectKb.bottom, lessThanOrEqualTo(520));
    expect(btnRectKb.bottom, lessThanOrEqualTo(520));

    await tester.tap(find.byKey(const ValueKey<String>('cart-coupon-apply-btn')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('cart-coupon-applied-card')), findsOneWidget);

    final subtotalRight = tester.getRect(find.text('Rp 70.000')).right;
    final couponAmountRight = tester.getRect(find.text('-Rp 7.000')).right;
    expect(couponAmountRight, closeTo(subtotalRight, 0.5));

    await tester.tap(find.byKey(const ValueKey<String>('sibling-catalog-search')));
    await tester.pumpAndSettle();
    final cartFooterAfterSiblingFocus = tester.getRect(
      find.byKey(const ValueKey<String>('cart-total-amount')),
    );
    await tester.pumpWidget(buildTablet());
    await tester.pumpAndSettle();
    final cartFooterIdle = tester.getRect(find.byKey(const ValueKey<String>('cart-total-amount')));
    expect(cartFooterAfterSiblingFocus.bottom, closeTo(cartFooterIdle.bottom, 0.5));
  });
}

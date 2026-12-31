import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/coupon_redeem_modal.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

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
  Future<void> parkHeldOrder({
    required Order order,
    required List<OrderLineItem> lineItems,
  }) async {}

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];

  @override
  Future<int> getHeldOrdersCount(String shiftId) async => 0;

  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _ctrl.stream;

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
  Future<void> dispose() => _ctrl.close();
}

final class _FakeQrCouponPort implements CouponPort {
  final Map<String, StreamController<String>> _streams = <String, StreamController<String>>{};
  int sessionCount = 0;

  void claimSession(String sessionId, String couponCode) {
    _streams[sessionId]?.add(couponCode);
  }

  @override
  Future<CouponScanSession> createCouponSession({required String terminalId}) async {
    sessionCount += 1;
    final id = 'CPN-${sessionCount.toString().padLeft(4, '0')}-TEST';
    return CouponScanSession(
      sessionId: id,
      terminalId: terminalId,
      qrPayload: 'COUPON:$id:$terminalId:1735000000000:NONCE:SIG',
      issuedAtServerMs: 1735000000000,
      expiresAtServerMs: 1735000060000,
    );
  }

  @override
  Stream<String> watchCouponSession({required String sessionId}) {
    final controller = StreamController<String>.broadcast();
    _streams[sessionId] = controller;
    return controller.stream;
  }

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
    return Err<AppliedCoupon>(
      ResultError(code: NoticeCode.couponNotFound.wireValue, message: 'Coupon code not found.'),
    );
  }

  @override
  Future<List<AppliedCoupon>> getActiveCoupons() async => const <AppliedCoupon>[];

  @override
  Future<void> dispose() async {
    for (final ctrl in _streams.values) {
      await ctrl.close();
    }
  }
}

const CatalogItem _latte = CatalogItem(
  id: 'c1',
  sku: 'BEV-001',
  name: 'Oat Latte',
  categoryId: 'cat-bev',
  categoryName: 'Beverages',
  unitPriceMinor: Money(40000, idr),
);

void main() {
  testWidgets('CouponRedeemModal renders POS QR and auto-applies coupon when claimed via QR scan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeHeldRepo();
    final couponPort = _FakeQrCouponPort();
    final cartBloc = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: repo,
      clock: _FakeClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
      couponPort: couponPort,
    )..add(const CartItemAdded(_latte));
    addTearDown(() async {
      await cartBloc.close();
      await couponPort.dispose();
      await repo.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => CouponRedeemModal.show(
                  context: context,
                  cartBloc: cartBloc,
                  couponPort: couponPort,
                  terminalId: 'POS-TERM-01',
                ),
                child: const Text('Open Coupon'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Coupon'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(const ValueKey<String>('coupon-session-qr-code')), findsOneWidget);
    expect(find.text('Scan with your phone to apply a coupon'), findsOneWidget);

    couponPort.claimSession('CPN-0001-TEST', 'MEMBER10');
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();

    expect(cartBloc.state.appliedCoupon?.code, 'MEMBER10');
    expect(find.byType(CouponRedeemModal), findsNothing);
  });

  testWidgets('CouponRedeemModal supports Refresh QR and error feedback on invalid manual code', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeHeldRepo();
    final couponPort = _FakeQrCouponPort();
    final cartBloc = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: repo,
      clock: _FakeClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
      couponPort: couponPort,
    )..add(const CartItemAdded(_latte));
    addTearDown(() async {
      await cartBloc.close();
      await couponPort.dispose();
      await repo.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => CouponRedeemModal.show(
                  context: context,
                  cartBloc: cartBloc,
                  couponPort: couponPort,
                  terminalId: 'POS-TERM-01',
                ),
                child: const Text('Open Coupon'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Coupon'));
    await tester.pumpAndSettle();
    expect(couponPort.sessionCount, 1);

    await tester.tap(find.byKey(const ValueKey<String>('coupon-refresh-qr-btn')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
    expect(couponPort.sessionCount, 2);

    await tester.enterText(find.byKey(const ValueKey<String>('cart-coupon-input')), 'INVALID');
    await tester.tap(find.byKey(const ValueKey<String>('cart-coupon-apply-btn')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('coupon-redeem-error-banner')), findsOneWidget);
    expect(find.text('Coupon code not found. Please check and try again.'), findsOneWidget);
    expect(find.byType(CouponRedeemModal), findsOneWidget);
  });
}

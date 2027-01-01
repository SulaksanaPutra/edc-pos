import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/application/cart_held_order_service.dart';
import 'package:pos/features/register/application/cart_order_builder.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:uuid/uuid.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({
    required HeldOrderRepositoryPort heldOrderDao,
    required DualClock clock,
    required this.shiftId,
    required this.operatorId,
    required StoreMoneySettings settings,
    CouponPort? couponPort,
    CartState? initialState,
    Uuid uuid = const Uuid(),
  }) : _clock = clock,
       _couponPort = couponPort,
       _settings = settings,
       _builder = CartOrderBuilder(uuid: uuid, shiftId: shiftId, operatorId: operatorId),
       _heldOrders = CartHeldOrderService(
         repository: heldOrderDao,
         builder: CartOrderBuilder(uuid: uuid, shiftId: shiftId, operatorId: operatorId),
       ),
       super(initialState ?? CartState(pricing: OrderPricingBreakdown.empty(settings))) {
    on<CartStarted>(_onStarted);
    on<CartItemAdded>(_onItemAdded);
    on<CartCustomItemAdded>(_onCustomItemAdded);
    on<CartItemIncremented>(_onItemIncremented);
    on<CartItemDecremented>(_onItemDecremented);
    on<CartItemRemoved>(_onItemRemoved);
    on<CartDiscountModeChanged>(_onDiscountModeChanged);
    on<CartCouponRedeemed>(_onCouponRedeemed);
    on<CartCouponRemoved>(_onCouponRemoved);
    on<CartMdrBasisPointsChanged>(_onMdrBasisPointsChanged);
    on<CartCleared>(_onCleared);
    on<CartBookingApplied>(_onBookingApplied);
    on<CartOrderParked>(_onOrderParked);
    on<CartHeldOrderResumed>(_onHeldOrderResumed);
    on<CartHeldOrderDiscarded>(_onHeldOrderDiscarded);
    on<CartHeldOrdersCountUpdated>(_onHeldOrdersCountUpdated);
    on<CartMoneySettingsChanged>(_onMoneySettingsChanged);
  }

  final DualClock _clock;
  final CouponPort? _couponPort;
  StoreMoneySettings _settings;
  final CartOrderBuilder _builder;
  final String shiftId;
  final String operatorId;
  final CartHeldOrderService _heldOrders;
  StreamSubscription<int>? _heldCountSubscription;

  Future<void> _emitHeldSnapshot(
    Emitter<CartState> emit, {
    List<CartLineItem>? items,
    Order? resumedOrder,
    String? lastParkedOrderId,
    bool clearLastParkedOrderId = false,
  }) async {
    final (orders, itemsByOrder) = await _heldOrders.loadSnapshot(shiftId);
    if (isClosed) return;
    final discountMode = items == null
        ? state.discountMode
        : resumedOrder?.discountMode ?? DiscountMode.none;
    emit(
      state.copyWith(
        items: items,
        discountMode: discountMode,
        appliedCoupon: resumedOrder?.heldCoupon,
        clearAppliedCoupon: items != null && resumedOrder?.heldCoupon == null,
        clearCouponErrorMessage: items != null,
        activeBooking: resumedOrder?.heldBooking,
        clearActiveBooking: items != null && resumedOrder?.heldBooking == null,
        pricing: items == null
            ? null
            : _builder.calculatePricing(
                settings: _settings,
                items: items,
                discountMode: discountMode,
                mdrBasisPoints: state.mdrBasisPoints,
                appliedCoupon: resumedOrder?.heldCoupon,
                activeBooking: resumedOrder?.heldBooking,
              ),
        heldOrdersCount: orders.length,
        heldOrders: orders,
        heldOrderItems: itemsByOrder,
        lastParkedOrderId: lastParkedOrderId,
        clearLastParkedOrderId: clearLastParkedOrderId,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onStarted(CartStarted event, Emitter<CartState> emit) async {
    await _heldCountSubscription?.cancel();
    await _emitHeldSnapshot(emit);
    if (isClosed) return;
    _heldCountSubscription = _heldOrders.watchCount(shiftId).listen(_syncHeldOrders);
  }

  Future<void> _syncHeldOrders(int count) async {
    if (isClosed) return;
    final (orders, items) = await _heldOrders.loadSnapshot(shiftId);
    if (isClosed) return;
    add(CartHeldOrdersCountUpdated(count: count, heldOrders: orders, heldOrderItems: items));
  }

  void _onHeldOrdersCountUpdated(CartHeldOrdersCountUpdated event, Emitter<CartState> emit) => emit(
    state.copyWith(
      heldOrdersCount: event.count,
      heldOrders: event.heldOrders,
      heldOrderItems: event.heldOrderItems,
    ),
  );

  void _onMoneySettingsChanged(CartMoneySettingsChanged event, Emitter<CartState> emit) {
    final previous = _settings;
    if (event.settings == previous) return;
    _settings = event.settings;
    if (_settings.currency != previous.currency) return _onCleared(const CartCleared(), emit);
    _emitRecalculated(emit);
  }

  void _onItemAdded(CartItemAdded event, Emitter<CartState> emit) =>
      _emitRecalculated(emit, items: _builder.addCatalogItem(state.items, event.item));

  void _onCustomItemAdded(CartCustomItemAdded event, Emitter<CartState> emit) {
    if (event.unitPriceMinor <= 0) {
      return emit(state.copyWith(errorMessage: 'Custom amount must be greater than zero.'));
    }
    final item = _builder.buildCustomLineItem(
      unitPriceMinor: event.unitPriceMinor,
      name: event.name,
      customNote: event.customNote,
    );
    _emitRecalculated(emit, items: <CartLineItem>[...state.items, item]);
  }

  void _onItemIncremented(CartItemIncremented event, Emitter<CartState> emit) {
    final updated = _builder.incrementLineItem(state.items, event.lineItemId);
    if (!identical(updated, state.items)) _emitRecalculated(emit, items: updated);
  }

  void _onItemDecremented(CartItemDecremented event, Emitter<CartState> emit) {
    final updated = _builder.decrementLineItem(state.items, event.lineItemId);
    if (!identical(updated, state.items)) _emitRecalculated(emit, items: updated);
  }

  void _onItemRemoved(CartItemRemoved event, Emitter<CartState> emit) => _emitRecalculated(
    emit,
    items: state.items.where((line) => line.id != event.lineItemId).toList(growable: false),
  );

  void _onDiscountModeChanged(CartDiscountModeChanged event, Emitter<CartState> emit) =>
      _emitRecalculated(emit, discountMode: event.discountMode, clearAppliedCoupon: true);

  Future<void> _onCouponRedeemed(CartCouponRedeemed event, Emitter<CartState> emit) async {
    final normalized = event.code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return emit(state.copyWith(couponErrorMessage: const Notice(NoticeCode.couponCodeRequired)));
    }
    final couponPort = _couponPort;
    if (couponPort == null) {
      return emit(state.copyWith(couponErrorMessage: const Notice(NoticeCode.couponUnavailable)));
    }
    emit(state.copyWith(isApplyingCoupon: true, clearCouponErrorMessage: true));
    final result = await couponPort.validateCoupon(
      code: normalized,
      subtotalMinor: state.pricing.subtotalMinor,
    );
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(isApplyingCoupon: false, clearCouponErrorMessage: true));
        _emitRecalculated(emit, discountMode: DiscountMode.none, appliedCoupon: value);
      case Err(:final error):
        emit(state.copyWith(isApplyingCoupon: false, couponErrorMessage: Notice.fromError(error)));
    }
  }

  void _onCouponRemoved(CartCouponRemoved event, Emitter<CartState> emit) => _emitRecalculated(
    emit,
    discountMode: DiscountMode.none,
    clearAppliedCoupon: true,
    clearCouponErrorMessage: true,
  );

  void _onMdrBasisPointsChanged(CartMdrBasisPointsChanged event, Emitter<CartState> emit) =>
      event.mdrBasisPoints < 0
      ? emit(state.copyWith(errorMessage: 'MDR basis points must be non-negative.'))
      : _emitRecalculated(emit, mdrBasisPoints: event.mdrBasisPoints);

  void _onCleared(CartCleared event, Emitter<CartState> emit) => _emitRecalculated(
    emit,
    items: const <CartLineItem>[],
    discountMode: DiscountMode.none,
    clearAppliedCoupon: true,
    clearCouponErrorMessage: true,
    clearActiveBooking: true,
  );

  void _onBookingApplied(CartBookingApplied event, Emitter<CartState> emit) {
    final booking = event.booking;
    if (!booking.hasBalanceDue && !booking.hasCredit) {
      return emit(state.copyWith(errorMessage: 'This booking has no balance due.'));
    }
    _emitRecalculated(
      emit,
      items: _builder.applyBookingLines(state.items, booking, previousBooking: state.activeBooking),
      discountMode: booking.hasCredit ? null : DiscountMode.none,
      clearAppliedCoupon: !booking.hasCredit,
      clearCouponErrorMessage: true,
      activeBooking: booking,
    );
  }

  Future<void> _onOrderParked(CartOrderParked event, Emitter<CartState> emit) async {
    if (state.isEmpty) {
      return emit(state.copyWith(errorMessage: 'Cannot park an empty cart.'));
    }
    final parkedId = await _heldOrders.parkOrder(
      state: state,
      nowMs: _clock.serverSyncedMs,
      note: event.note,
      orderNumber: event.orderNumber,
    );
    await _emitHeldSnapshot(emit, items: const <CartLineItem>[], lastParkedOrderId: parkedId);
  }

  Future<void> _onHeldOrderResumed(CartHeldOrderResumed event, Emitter<CartState> emit) async {
    final (snapshot, parkedId) = await _heldOrders.resumeOrder(
      heldOrderId: event.heldOrderId,
      state: state,
      nowMs: _clock.serverSyncedMs,
    );
    if (isClosed) return;
    if (snapshot == null) return emit(state.copyWith(errorMessage: 'Held order not found.'));
    await _emitHeldSnapshot(
      emit,
      items: _builder.toCartLineItems(snapshot.lineItems),
      resumedOrder: snapshot.order,
      lastParkedOrderId: parkedId,
      clearLastParkedOrderId: parkedId == null,
    );
  }

  Future<void> _onHeldOrderDiscarded(CartHeldOrderDiscarded event, Emitter<CartState> emit) async {
    final discarded = await _heldOrders.discardOrder(
      orderId: event.heldOrderId,
      nowMs: _clock.serverSyncedMs,
    );
    if (isClosed) return;
    if (!discarded) return emit(state.copyWith(errorMessage: 'Held order not found.'));
    await _emitHeldSnapshot(emit);
  }

  void _emitRecalculated(
    Emitter<CartState> emit, {
    List<CartLineItem>? items,
    DiscountMode? discountMode,
    AppliedCoupon? appliedCoupon,
    bool clearAppliedCoupon = false,
    bool clearCouponErrorMessage = false,
    Booking? activeBooking,
    bool clearActiveBooking = false,
    int? mdrBasisPoints,
  }) {
    final nextItems = items ?? state.items;
    final nextMode = discountMode ?? state.discountMode;
    final nextCoupon = clearAppliedCoupon ? null : (appliedCoupon ?? state.appliedCoupon);
    final candidateBooking = clearActiveBooking ? null : (activeBooking ?? state.activeBooking);
    final canKeepBooking = nextItems.isNotEmpty || (candidateBooking?.hasCredit ?? false);
    final effectiveBooking = canKeepBooking ? candidateBooking : null;
    emit(
      state.copyWith(
        items: List<CartLineItem>.unmodifiable(nextItems),
        discountMode: nextMode,
        appliedCoupon: appliedCoupon,
        clearAppliedCoupon: clearAppliedCoupon,
        clearCouponErrorMessage: clearCouponErrorMessage,
        activeBooking: effectiveBooking,
        clearActiveBooking: clearActiveBooking || effectiveBooking == null,
        mdrBasisPoints: mdrBasisPoints,
        pricing: _builder.calculatePricing(
          settings: _settings,
          items: nextItems,
          discountMode: nextMode,
          mdrBasisPoints: mdrBasisPoints ?? state.mdrBasisPoints,
          appliedCoupon: nextCoupon,
          activeBooking: effectiveBooking,
        ),
        clearErrorMessage: true,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _heldCountSubscription?.cancel();
    return super.close();
  }
}

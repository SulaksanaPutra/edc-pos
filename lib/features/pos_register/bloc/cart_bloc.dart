import 'dart:async';

import 'package:aegistill_mpos/adapters/database/daos/held_order_dao.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/financial/discount_mode.dart' as fin;
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_calculator.dart';
import 'package:aegistill_mpos/features/pos_register/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/bloc/cart_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({
    required HeldOrderDao heldOrderDao,
    required DualClock clock,
    required this.shiftId,
    required this.operatorId,
    Uuid uuid = const Uuid(),
  }) : _heldOrderDao = heldOrderDao,
       _clock = clock,
       _uuid = uuid,
       super(const CartState()) {
    on<CartStarted>(_onStarted);
    on<CartItemAdded>(_onItemAdded);
    on<CartCustomItemAdded>(_onCustomItemAdded);
    on<CartItemIncremented>(_onItemIncremented);
    on<CartItemDecremented>(_onItemDecremented);
    on<CartItemRemoved>(_onItemRemoved);
    on<CartDiscountModeChanged>(_onDiscountModeChanged);
    on<CartMdrBasisPointsChanged>(_onMdrBasisPointsChanged);
    on<CartCleared>(_onCleared);
    on<CartOrderParked>(_onOrderParked);
    on<CartHeldOrderResumed>(_onHeldOrderResumed);
    on<CartHeldOrderDiscarded>(_onHeldOrderDiscarded);
    on<CartHeldOrdersCountUpdated>(_onHeldOrdersCountUpdated);
  }

  final HeldOrderDao _heldOrderDao;
  final DualClock _clock;
  final Uuid _uuid;
  final String shiftId;
  final String operatorId;
  StreamSubscription<int>? _heldCountSubscription;

  Future<void> _onStarted(CartStarted event, Emitter<CartState> emit) async {
    await _heldCountSubscription?.cancel();
    final initialOrders = await _heldOrderDao.getHeldOrders(shiftId);
    emit(
      state.copyWith(
        heldOrdersCount: initialOrders.length,
        heldOrders: initialOrders,
        clearErrorMessage: true,
      ),
    );
    _heldCountSubscription = _heldOrderDao.watchHeldOrdersCount(shiftId).listen((count) {
      unawaited(_syncHeldOrders(count));
    });
  }

  Future<void> _syncHeldOrders(int count) async {
    if (isClosed) {
      return;
    }
    final orders = await _heldOrderDao.getHeldOrders(shiftId);
    if (!isClosed) {
      add(CartHeldOrdersCountUpdated(count: count, heldOrders: orders));
    }
  }

  void _onHeldOrdersCountUpdated(CartHeldOrdersCountUpdated event, Emitter<CartState> emit) {
    emit(state.copyWith(heldOrdersCount: event.count, heldOrders: event.heldOrders));
  }

  void _onItemAdded(CartItemAdded event, Emitter<CartState> emit) {
    final existingIndex = state.items.indexWhere(
      (line) => line.sku == event.item.sku && line.catalogItemId == event.item.id,
    );
    final updated = List<CartLineItem>.of(state.items);
    if (existingIndex >= 0) {
      final existing = updated[existingIndex];
      updated[existingIndex] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      updated.add(
        CartLineItem(
          id: _uuid.v7(),
          catalogItemId: event.item.id,
          sku: event.item.sku,
          name: event.item.name,
          unitPriceMinor: event.item.unitPriceMinor,
          quantity: 1,
        ),
      );
    }
    _emitRecalculated(emit, items: updated);
  }

  void _onCustomItemAdded(CartCustomItemAdded event, Emitter<CartState> emit) {
    if (event.unitPriceMinor <= 0) {
      emit(state.copyWith(errorMessage: 'Custom amount must be greater than zero.'));
      return;
    }
    final trimmedNote = event.customNote?.trim();
    final updated = List<CartLineItem>.of(state.items)
      ..add(
        CartLineItem(
          id: _uuid.v7(),
          sku: 'CUSTOM',
          name: event.name.trim().isEmpty ? 'Custom Amount' : event.name.trim(),
          unitPriceMinor: event.unitPriceMinor,
          quantity: 1,
          customNote: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
        ),
      );
    _emitRecalculated(emit, items: updated);
  }

  void _onItemIncremented(CartItemIncremented event, Emitter<CartState> emit) {
    final index = state.items.indexWhere((line) => line.id == event.lineItemId);
    if (index < 0) {
      return;
    }
    final updated = List<CartLineItem>.of(state.items);
    updated[index] = updated[index].copyWith(quantity: updated[index].quantity + 1);
    _emitRecalculated(emit, items: updated);
  }

  void _onItemDecremented(CartItemDecremented event, Emitter<CartState> emit) {
    final index = state.items.indexWhere((line) => line.id == event.lineItemId);
    if (index < 0) {
      return;
    }
    final updated = List<CartLineItem>.of(state.items);
    final current = updated[index];
    if (current.quantity <= 1) {
      updated.removeAt(index);
    } else {
      updated[index] = current.copyWith(quantity: current.quantity - 1);
    }
    _emitRecalculated(emit, items: updated);
  }

  void _onItemRemoved(CartItemRemoved event, Emitter<CartState> emit) {
    final updated = state.items
        .where((line) => line.id != event.lineItemId)
        .toList(growable: false);
    _emitRecalculated(emit, items: updated);
  }

  void _onDiscountModeChanged(CartDiscountModeChanged event, Emitter<CartState> emit) {
    _emitRecalculated(emit, discountMode: event.discountMode);
  }

  void _onMdrBasisPointsChanged(CartMdrBasisPointsChanged event, Emitter<CartState> emit) {
    if (event.mdrBasisPoints < 0) {
      emit(state.copyWith(errorMessage: 'MDR basis points must be non-negative.'));
      return;
    }
    _emitRecalculated(emit, mdrBasisPoints: event.mdrBasisPoints);
  }

  void _onCleared(CartCleared event, Emitter<CartState> emit) {
    _emitRecalculated(emit, items: const <CartLineItem>[], discountMode: DiscountMode.none);
  }

  Future<void> _onOrderParked(CartOrderParked event, Emitter<CartState> emit) async {
    if (state.items.isEmpty) {
      emit(state.copyWith(errorMessage: 'Cannot park an empty cart.'));
      return;
    }
    final nowMs = _clock.serverSyncedMs;
    final draftOrder = _buildHeldOrder(
      discountMode: state.discountMode,
      pricing: state.pricing,
      note: event.note,
      nowMs: nowMs,
    );
    final draftLineItems = _toOrderLineItems(draftOrder.id, state.items);
    await _heldOrderDao.parkHeldOrder(order: draftOrder, lineItems: draftLineItems);
    final orders = await _heldOrderDao.getHeldOrders(shiftId);
    emit(
      state.copyWith(
        items: const <CartLineItem>[],
        discountMode: DiscountMode.none,
        pricing: _calculatePricing(
          items: const <CartLineItem>[],
          discountMode: DiscountMode.none,
          mdrBasisPoints: state.mdrBasisPoints,
        ),
        heldOrdersCount: orders.length,
        heldOrders: orders,
        lastParkedOrderId: draftOrder.id,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onHeldOrderResumed(CartHeldOrderResumed event, Emitter<CartState> emit) async {
    final nowMs = _clock.serverSyncedMs;
    Order? parkOrder;
    List<OrderLineItem>? parkLineItems;
    if (state.items.isNotEmpty) {
      parkOrder = _buildHeldOrder(
        discountMode: state.discountMode,
        pricing: state.pricing,
        note: 'Auto-parked on resume',
        nowMs: nowMs,
      );
      parkLineItems = _toOrderLineItems(parkOrder.id, state.items);
    }
    final snapshot = await _heldOrderDao.resumeHeldOrder(
      heldOrderId: event.heldOrderId,
      nowServerMs: nowMs,
      parkCurrentOrder: parkOrder,
      parkCurrentLineItems: parkLineItems,
    );
    if (snapshot == null) {
      emit(state.copyWith(errorMessage: 'Held order not found.'));
      return;
    }
    final restoredItems = snapshot.lineItems
        .map(
          (row) => CartLineItem(
            id: row.id,
            catalogItemId: row.catalogItemId,
            sku: row.sku,
            name: row.name,
            unitPriceMinor: row.unitPriceMinor,
            quantity: row.quantity,
            customNote: row.customNote,
          ),
        )
        .toList(growable: false);
    final restoredMode = snapshot.order.discountMode;
    final orders = await _heldOrderDao.getHeldOrders(shiftId);
    emit(
      state.copyWith(
        items: restoredItems,
        discountMode: restoredMode,
        pricing: _calculatePricing(
          items: restoredItems,
          discountMode: restoredMode,
          mdrBasisPoints: state.mdrBasisPoints,
        ),
        heldOrdersCount: orders.length,
        heldOrders: orders,
        lastParkedOrderId: parkOrder?.id,
        clearLastParkedOrderId: parkOrder == null,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onHeldOrderDiscarded(CartHeldOrderDiscarded event, Emitter<CartState> emit) async {
    final discarded = await _heldOrderDao.discardHeldOrder(
      orderId: event.heldOrderId,
      nowServerMs: _clock.serverSyncedMs,
    );
    if (!discarded) {
      emit(state.copyWith(errorMessage: 'Held order not found.'));
      return;
    }
    final orders = await _heldOrderDao.getHeldOrders(shiftId);
    emit(
      state.copyWith(heldOrdersCount: orders.length, heldOrders: orders, clearErrorMessage: true),
    );
  }

  void _emitRecalculated(
    Emitter<CartState> emit, {
    List<CartLineItem>? items,
    DiscountMode? discountMode,
    int? mdrBasisPoints,
  }) {
    final nextItems = items ?? state.items;
    final nextMode = discountMode ?? state.discountMode;
    final nextMdrBps = mdrBasisPoints ?? state.mdrBasisPoints;
    emit(
      state.copyWith(
        items: List<CartLineItem>.unmodifiable(nextItems),
        discountMode: nextMode,
        mdrBasisPoints: nextMdrBps,
        pricing: _calculatePricing(
          items: nextItems,
          discountMode: nextMode,
          mdrBasisPoints: nextMdrBps,
        ),
        clearErrorMessage: true,
      ),
    );
  }

  OrderPricingBreakdown _calculatePricing({
    required List<CartLineItem> items,
    required DiscountMode discountMode,
    required int mdrBasisPoints,
  }) {
    final subtotalMinor = items.fold<int>(0, (sum, item) => sum + item.lineTotalMinor);
    final finMode = switch (discountMode) {
      DiscountMode.none => fin.DiscountMode.none,
      DiscountMode.member10 => fin.DiscountMode.member10,
    };
    return OrderPricingCalculator.calculate(
      subtotalMinor: subtotalMinor,
      discountMode: finMode,
      hasCashTender: false,
      mdrBasisPoints: mdrBasisPoints,
    );
  }

  Order _buildHeldOrder({
    required DiscountMode discountMode,
    required OrderPricingBreakdown pricing,
    required int nowMs,
    String? note,
  }) {
    final orderId = _uuid.v7();
    final trimmed = note?.trim();
    return Order(
      id: orderId,
      receiptNumber: 'HELD-${orderId.substring(orderId.length - 6).toUpperCase()}',
      shiftId: shiftId,
      operatorId: operatorId,
      note: (trimmed == null || trimmed.isEmpty) ? 'Held Order' : trimmed,
      subtotalMinor: pricing.subtotalMinor,
      discountMode: discountMode,
      discountMinor: pricing.discountMinor,
      netTaxableMinor: pricing.netTaxableMinor,
      taxMinor: pricing.taxMinor,
      cashRoundingMinor: 0,
      mdrMinor: pricing.mdrMinor,
      totalMinor: pricing.totalMinor,
      refundableRemainingMinor: 0,
      status: OrderStatus.draft,
      version: 1,
      createdAtServerMs: nowMs,
      updatedAtServerMs: nowMs,
    );
  }

  List<OrderLineItem> _toOrderLineItems(String orderId, List<CartLineItem> items) {
    return items
        .map(
          (line) => OrderLineItem(
            id: _uuid.v7(),
            orderId: orderId,
            catalogItemId: line.catalogItemId,
            sku: line.sku,
            name: line.name,
            unitPriceMinor: line.unitPriceMinor,
            quantity: line.quantity,
            lineTotalMinor: line.lineTotalMinor,
            customNote: line.customNote,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> close() async {
    await _heldCountSubscription?.cancel();
    return super.close();
  }
}

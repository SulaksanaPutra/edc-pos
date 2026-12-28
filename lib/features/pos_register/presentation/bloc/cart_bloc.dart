import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/features/pos_register/application/cart_order_builder.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:uuid/uuid.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({
    required HeldOrderRepositoryPort heldOrderDao,
    required DualClock clock,
    required this.shiftId,
    required this.operatorId,
    Uuid uuid = const Uuid(),
  }) : _heldOrderRepo = heldOrderDao,
       _clock = clock,
       _uuid = uuid,
       _builder = CartOrderBuilder(uuid: uuid, shiftId: shiftId, operatorId: operatorId),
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

  final HeldOrderRepositoryPort _heldOrderRepo;
  final DualClock _clock;
  final Uuid _uuid;
  final CartOrderBuilder _builder;
  final String shiftId;
  final String operatorId;
  StreamSubscription<int>? _heldCountSubscription;
  String? _heldOrderSequenceDate;
  int _heldOrderSequence = 0;

  int _nextHeldOrderSequence(int nowMs, List<Order> existingHeldOrders) {
    final next = CartOrderBuilder.computeNextHeldSequence(
      nowMs: nowMs,
      existingHeldOrders: existingHeldOrders,
      lastSequenceDate: _heldOrderSequenceDate,
      lastSequence: _heldOrderSequence,
    );
    _heldOrderSequenceDate = CartOrderBuilder.formatHeldOrderDatePrefix(epochMs: nowMs);
    _heldOrderSequence = next;
    return next;
  }

  Future<(List<Order>, Map<String, List<OrderLineItem>>)> _loadHeldOrdersSnapshot() async {
    final orders = await _heldOrderRepo.getHeldOrders(shiftId);
    final itemsByOrder = <String, List<OrderLineItem>>{};
    for (final order in orders) {
      itemsByOrder[order.id] = await _heldOrderRepo.getLineItemsForOrder(order.id);
    }
    return (orders, itemsByOrder);
  }

  Future<void> _emitHeldSnapshot(
    Emitter<CartState> emit, {
    List<CartLineItem>? items,
    DiscountMode? discountMode,
    String? lastParkedOrderId,
    bool clearLastParkedOrderId = false,
  }) async {
    final (orders, itemsByOrder) = await _loadHeldOrdersSnapshot();
    if (isClosed) return;
    final nextItems = items ?? state.items;
    final nextMode = discountMode ?? state.discountMode;
    emit(
      state.copyWith(
        items: items,
        discountMode: discountMode,
        pricing: items != null || discountMode != null
            ? _builder.calculatePricing(
                items: nextItems,
                discountMode: nextMode,
                mdrBasisPoints: state.mdrBasisPoints,
              )
            : null,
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
    _heldCountSubscription = _heldOrderRepo.watchHeldOrdersCount(shiftId).listen((count) {
      unawaited(_syncHeldOrders(count));
    });
  }

  Future<void> _syncHeldOrders(int count) async {
    if (isClosed) return;
    final (orders, itemsByOrder) = await _loadHeldOrdersSnapshot();
    if (!isClosed) {
      add(
        CartHeldOrdersCountUpdated(count: count, heldOrders: orders, heldOrderItems: itemsByOrder),
      );
    }
  }

  void _onHeldOrdersCountUpdated(CartHeldOrdersCountUpdated event, Emitter<CartState> emit) {
    emit(
      state.copyWith(
        heldOrdersCount: event.count,
        heldOrders: event.heldOrders,
        heldOrderItems: event.heldOrderItems,
      ),
    );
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
    if (index < 0) return;
    final updated = List<CartLineItem>.of(state.items);
    updated[index] = updated[index].copyWith(quantity: updated[index].quantity + 1);
    _emitRecalculated(emit, items: updated);
  }

  void _onItemDecremented(CartItemDecremented event, Emitter<CartState> emit) {
    final index = state.items.indexWhere((line) => line.id == event.lineItemId);
    if (index < 0) return;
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
    final draftOrder = _builder.buildHeldOrder(
      discountMode: state.discountMode,
      pricing: state.pricing,
      note: event.note,
      receiptNumber: event.orderNumber,
      nowMs: nowMs,
      sequence: _nextHeldOrderSequence(nowMs, state.heldOrders),
    );
    final draftLineItems = _builder.toOrderLineItems(draftOrder.id, state.items);
    await _heldOrderRepo.parkHeldOrder(order: draftOrder, lineItems: draftLineItems);
    await _emitHeldSnapshot(
      emit,
      items: const <CartLineItem>[],
      discountMode: DiscountMode.none,
      lastParkedOrderId: draftOrder.id,
    );
  }

  Future<void> _onHeldOrderResumed(CartHeldOrderResumed event, Emitter<CartState> emit) async {
    final nowMs = _clock.serverSyncedMs;
    Order? parkOrder;
    List<OrderLineItem>? parkLineItems;
    if (state.items.isNotEmpty) {
      parkOrder = _builder.buildHeldOrder(
        discountMode: state.discountMode,
        pricing: state.pricing,
        note: 'Auto-parked on resume',
        nowMs: nowMs,
        sequence: _nextHeldOrderSequence(nowMs, state.heldOrders),
      );
      parkLineItems = _builder.toOrderLineItems(parkOrder.id, state.items);
    }
    final snapshot = await _heldOrderRepo.resumeHeldOrder(
      heldOrderId: event.heldOrderId,
      nowServerMs: nowMs,
      parkCurrentOrder: parkOrder,
      parkCurrentLineItems: parkLineItems,
    );
    if (isClosed) return;
    if (snapshot == null) {
      emit(state.copyWith(errorMessage: 'Held order not found.'));
      return;
    }
    await _emitHeldSnapshot(
      emit,
      items: _builder.toCartLineItems(snapshot.lineItems),
      discountMode: snapshot.order.discountMode,
      lastParkedOrderId: parkOrder?.id,
      clearLastParkedOrderId: parkOrder == null,
    );
  }

  Future<void> _onHeldOrderDiscarded(CartHeldOrderDiscarded event, Emitter<CartState> emit) async {
    final discarded = await _heldOrderRepo.discardHeldOrder(
      orderId: event.heldOrderId,
      nowServerMs: _clock.serverSyncedMs,
    );
    if (isClosed) return;
    if (!discarded) {
      emit(state.copyWith(errorMessage: 'Held order not found.'));
      return;
    }
    await _emitHeldSnapshot(emit);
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
        pricing: _builder.calculatePricing(
          items: nextItems,
          discountMode: nextMode,
          mdrBasisPoints: nextMdrBps,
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

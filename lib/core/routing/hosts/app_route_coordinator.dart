import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/features/register/application/cart_order_builder.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/supervisor_console/application/shift_sales.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

class AppRouteCoordinator extends ChangeNotifier {
  AppRouteCoordinator({
    AccessMode initialAccessMode = AccessMode.cashierAdmin,
    SessionContext? sessionContext,
    LanguageSession? languageSession,
  }) : _accessMode = initialAccessMode,
       sessionContext = sessionContext ?? SessionContext(),
       _languageSession = languageSession ?? LanguageSession() {
    this.sessionContext.addListener(notifyListeners);
  }

  static const Uuid _uuid = Uuid();
  final SessionContext sessionContext;
  final LanguageSession _languageSession;
  AccessMode _accessMode;
  String? _approvedBySupervisorId;
  SelfCheckoutSession? _activeSelfCheckoutSession;
  ResellerSession? _resellerSession;
  CartState? pendingCartState;
  ResellerBookingDraft resellerBookingDraft = const ResellerBookingDraft();
  String? _unpaidBookingRequestId;
  TenderType selectedTender = TenderType.cash;
  bool isSplitCheckout = false;
  String? lastOrderId;
  int? lastPaidAmountMinor;
  int? lastCashTenderedMinor;
  Booking? lastBooking;
  PaymentMethodKind? lastPaymentMethod;
  Order? lastOrder;
  List<OrderLineItem> lastOrderItems = const <OrderLineItem>[];
  List<PaymentLeg> lastSplitLegs = const <PaymentLeg>[];
  String? lastApprovalCode;
  String? lastMaskedPan;
  int orderCounter = 1;
  int totalSalesMinor = 0;
  final List<TransactionHistoryEntry> recordedHistory = <TransactionHistoryEntry>[];

  int get lastChangeDueMinor {
    final tendered = lastCashTenderedMinor;
    return tendered == null ? 0 : tendered - (lastPaidAmountMinor ?? 0);
  }

  ShiftSession? get activeShift => sessionContext.activeShift;
  set activeShift(ShiftSession? value) => sessionContext.setActiveShift(value);

  Operator? get activeOperator => sessionContext.activeOperator;
  set activeOperator(Operator? value) => sessionContext.setActiveOperator(value);

  TerminalConfig? get terminalConfig => sessionContext.terminalConfig;
  set terminalConfig(TerminalConfig? value) => sessionContext.setTerminalConfig(value);

  StoreMoneySettings get moneySettings {
    final config = terminalConfig;
    if (config == null) {
      throw StateError('Store settings must be loaded before handling money.');
    }
    return config.moneySettings;
  }

  AccessMode get accessMode => _accessMode;
  set accessMode(AccessMode value) {
    if (_accessMode == value) {
      return;
    }
    _accessMode = value;
    endGuestLanguage();
    notifyListeners();
  }

  AppLanguage get language => _languageSession.language;

  Future<bool> selectLanguage(AppLanguage language) async {
    if (isGuestSelfCheckout) {
      _languageSession.selectForGuest(language);
      return true;
    }
    return _languageSession.selectForTerminal(language);
  }

  void endGuestLanguage() => _languageSession.endGuestSession();

  SelfCheckoutSession? get activeSelfCheckoutSession => _activeSelfCheckoutSession;
  set activeSelfCheckoutSession(SelfCheckoutSession? value) {
    if (_activeSelfCheckoutSession == value) {
      return;
    }
    _activeSelfCheckoutSession = value;
    notifyListeners();
  }

  bool get isGuestSelfCheckout => _accessMode.isSelfCheckout;

  ResellerSession? get resellerSession => _resellerSession;

  void startResellerSession(ResellerSession session, TerminalConfig config) {
    clearSession();
    _resellerSession = session;
    _accessMode = AccessMode.reseller;
    sessionContext
      ..setTerminalConfig(config)
      ..setActiveOperator(session.reseller);
  }

  String get shiftId => activeShift?.id ?? '';
  String get operatorId => activeOperator?.id ?? activeShift?.activeOperatorId ?? '';

  bool get canOpenSupervisorConsole => switch (_accessMode) {
    AccessMode.cashierAdmin =>
      _approvedBySupervisorId != null || activeOperator?.role == OperatorRole.supervisor,
    AccessMode.selfCheckout => _approvedBySupervisorId != null,
    AccessMode.reseller => false,
  };

  String get approvingSupervisorId => _approvedBySupervisorId ?? operatorId;

  set approvingSupervisorId(String supervisorId) => _approvedBySupervisorId = supervisorId;

  void revokeSupervisorAccess() => _approvedBySupervisorId = null;

  String? evaluateAccessRedirect(String targetLocation) {
    final isAllowed = targetLocation == Routes.resellerSales
        ? _accessMode.isReseller && _resellerSession != null
        : Routes.openRoutes.contains(targetLocation) || canOpenSupervisorConsole;
    return isAllowed ? null : Routes.register;
  }

  void clearSession() {
    revokeSupervisorAccess();
    endGuestLanguage();
    _accessMode = AccessMode.cashierAdmin;
    _activeSelfCheckoutSession = null;
    _resellerSession = null;
    clearResellerBooking();
    pendingCartState = null;
    sessionContext.clearActiveSession();
  }

  void restoreShiftSales(ShiftSales sales) {
    totalSalesMinor = sales.totalMinor;
    recordedHistory
      ..clear()
      ..addAll(sales.history);
    notifyListeners();
  }

  void setPendingCart(CartState cartState, TenderType tender, {bool isSplit = false}) {
    pendingCartState = cartState;
    selectedTender = tender;
    isSplitCheckout = isSplit && _accessMode.isCashierAdmin;
    notifyListeners();
  }

  String get unpaidBookingRequestId => _unpaidBookingRequestId ??= _uuid.v7();

  void clearResellerBooking() {
    resellerBookingDraft = const ResellerBookingDraft();
    _unpaidBookingRequestId = null;
  }

  int amountDueNowMinor(CartState cart) => _accessMode.isReseller
      ? resellerBookingDraft.dueNow(cart.pricing.totalMinor).minor
      : cart.totalMinor;

  CartState? takePendingCart() {
    final pending = pendingCartState;
    pendingCartState = null;
    return pending;
  }

  @override
  void dispose() {
    sessionContext.removeListener(notifyListeners);
    super.dispose();
  }

  String peekNextOrderId({DualClock? clock}) {
    final epochMs = clock?.serverSyncedMs ?? DateTime.now().millisecondsSinceEpoch;
    return CartOrderBuilder.formatHeldOrderId(epochMs: epochMs, sequence: orderCounter);
  }

  Future<String> claimOrderId(WalRepositoryPort walRepository, DualClock clock) async {
    final epochMs = clock.serverSyncedMs;
    while (true) {
      final orderId = CartOrderBuilder.formatHeldOrderId(epochMs: epochMs, sequence: orderCounter);
      orderCounter += 1;
      if (await walRepository.getOrderById(orderId) == null) {
        return orderId;
      }
    }
  }

  Future<SavedPayment> buildPendingPayment({
    required WalRepositoryPort walRepository,
    required DualClock clock,
    required int amountMinor,
    required TenderType tenderType,
    required String idempotencyKey,
    int cashRoundingMinor = 0,
  }) async {
    final wallMs = clock.serverSyncedMs;
    final currency = moneySettings.currency;
    final orderId = await claimOrderId(walRepository, clock);

    final order = _buildLockedOrder(
      orderId: orderId,
      amountMinor: amountMinor,
      cashRoundingMinor: cashRoundingMinor,
      wallMs: wallMs,
    );
    final leg = PaymentLeg(
      id: 'leg-$orderId-1',
      orderId: orderId,
      legIndex: 1,
      idempotencyKey: idempotencyKey,
      tenderType: tenderType,
      amountMinor: Money(amountMinor, currency),
      fsmState: PaymentLegState.inFlight,
      fsmRank: PaymentLegState.inFlight.rank,
      serverEventSeq: 0,
      createdAtServerMs: wallMs,
      updatedAtServerMs: wallMs,
    );
    return SavedPayment(order: order, leg: leg, lineItems: _buildOrderLineItems(orderId));
  }

  Order _buildLockedOrder({
    required String orderId,
    required int amountMinor,
    required int cashRoundingMinor,
    required int wallMs,
  }) {
    final pricing = pendingCartState?.pricing;
    final currency = moneySettings.currency;
    return Order(
      id: orderId,
      receiptNumber: '#$orderId',
      shiftId: _accessMode.isReseller ? null : shiftId,
      resellerId: _resellerSession?.reseller.id,
      resellerBooking: _accessMode.isReseller
          ? resellerBookingDraft.toRequest(
              language,
              totalMinor: pricing?.totalMinor ?? Money(amountMinor, currency),
            )
          : null,
      operatorId: operatorId,
      subtotalMinor: pricing?.subtotalMinor ?? Money(amountMinor, currency),
      discountMode: pricing?.discountMode ?? DiscountMode.none,
      discountMinor: pricing?.discountMinor ?? Money.zero(currency),
      netTaxableMinor: pricing?.netTaxableMinor ?? Money(amountMinor, currency),
      tax: pricing?.tax ?? moneySettings.tax,
      taxMinor: pricing?.taxMinor ?? Money.zero(currency),
      cashRoundingMinor: Money(cashRoundingMinor, currency),
      mdrMinor: pricing?.mdrMinor ?? Money.zero(currency),
      depositPaidMinor: pricing?.depositPaidMinor,
      totalMinor: Money(amountMinor, currency),
      refundableRemainingMinor:
          Money(amountMinor, currency) + (pricing?.depositPaidMinor ?? Money.zero(currency)),
      status: OrderStatus.locked,
      version: 1,
      createdAtServerMs: wallMs,
      updatedAtServerMs: wallMs,
    );
  }

  List<OrderLineItem> _buildOrderLineItems(String orderId) {
    final currency = moneySettings.currency;
    final cartItems = pendingCartState?.items ?? const <CartLineItem>[];
    return List<OrderLineItem>.unmodifiable(<OrderLineItem>[
      for (var index = 0; index < cartItems.length; index++)
        OrderLineItem(
          id: '$orderId-line-${index + 1}',
          orderId: orderId,
          catalogItemId: cartItems[index].catalogItemId,
          sku: cartItems[index].sku,
          name: cartItems[index].name,
          unitPriceMinor: Money(cartItems[index].unitPriceMinor, currency),
          quantity: cartItems[index].quantity,
          lineTotalMinor: Money(cartItems[index].lineTotalMinor, currency),
          customNote: cartItems[index].customNote,
        ),
    ]);
  }

  Future<Notice?> closeBillWithNothingDue({
    required WalRepositoryPort walRepository,
    required BookingCheckInPort checkInPort,
    required DualClock clock,
    required CartState cart,
  }) async {
    if (cart.isEmpty || cart.totalMinor != 0 || _accessMode.isReseller) {
      throw StateError('Only a bill with nothing left to pay can be closed without a payment.');
    }
    pendingCartState = cart;
    final wallMs = clock.serverSyncedMs;
    final orderId = await claimOrderId(walRepository, clock);
    final order = _buildLockedOrder(
      orderId: orderId,
      amountMinor: 0,
      cashRoundingMinor: 0,
      wallMs: wallMs,
    );
    final lineItems = _buildOrderLineItems(orderId);
    await walRepository.commitOrderAndLegs(
      order: order,
      lineItems: lineItems,
      legs: const <PaymentLeg>[],
    );
    final booking = cart.activeBooking;
    if (booking != null) {
      final claimed = await checkInPort.confirmCheckIn(
        bookingCode: booking.bookingCode,
        orderId: orderId,
      );
      if (claimed case Err(:final error)) {
        await walRepository.cancelLockedOrder(
          order.copyWith(
            status: OrderStatus.cancelled,
            version: order.version + 1,
            updatedAtServerMs: wallMs,
          ),
        );
        pendingCartState = null;
        return Notice.fromError(error);
      }
    }
    await SinglePaymentCompleter(
      walRepository,
    ).completeWithNothingDue(order, paidAtServerMs: wallMs);
    lastOrderId = orderId;
    lastPaidAmountMinor = 0;
    lastCashTenderedMinor = null;
    lastBooking = booking;
    lastPaymentMethod = PaymentMethodKind.nothingDue;
    lastOrder = order.copyWith(status: OrderStatus.paid, version: order.version + 1);
    lastOrderItems = lineItems;
    lastSplitLegs = const <PaymentLeg>[];
    lastApprovalCode = null;
    lastMaskedPan = null;
    recordedHistory.insert(
      0,
      TransactionHistoryEntry(
        orderId: orderId,
        rrn: '-',
        authCode: '-',
        maskedPan: '-',
        paymentMethod: PaymentMethodKind.nothingDue,
        status: TransactionStatus.settled,
        amountMinor: 0,
      ),
    );
    pendingCartState = null;
    notifyListeners();
    return null;
  }

  Future<void> recordAndPersistPayment({
    required WalRepositoryPort walRepository,
    required DualClock clock,
    required int amountMinor,
    required TenderType tenderType,
    SavedPayment? savedPayment,
    String? gatewayIntentId,
    String? approvalCode,
    String? rrn,
    String? maskedPan,
    String? cardTokenHash,
    bool isChargedAfterCancel = false,
    int? cashTenderedMinor,
    int cashRoundingMinor = 0,
  }) async {
    final wallMs = clock.serverSyncedMs;
    final payment =
        savedPayment ??
        await buildPendingPayment(
          walRepository: walRepository,
          clock: clock,
          amountMinor: amountMinor,
          tenderType: tenderType,
          idempotencyKey: 'idem-${_uuid.v7()}',
          cashRoundingMinor: cashRoundingMinor,
        );
    final orderId = payment.order.id;
    lastOrderId = orderId;
    lastPaidAmountMinor = amountMinor;
    lastCashTenderedMinor = cashTenderedMinor;
    lastBooking = pendingCartState?.activeBooking;
    lastPaymentMethod = PaymentMethodKind.fromTender(tenderType);
    lastSplitLegs = const <PaymentLeg>[];
    final isShiftSale = payment.order.shiftId != null;
    if (isShiftSale) {
      totalSalesMinor += amountMinor;
    }

    final leg =
        PaymentLegFsm.applyTransition(
          leg: payment.leg,
          next: PaymentLegState.paid,
          incomingSeq: payment.leg.serverEventSeq + 1,
          updatedAtServerMs: wallMs,
        ).copyWith(
          gatewayIntentId: gatewayIntentId,
          edcReference: rrn,
          approvalCode: approvalCode,
          maskedPan: maskedPan,
          cardTokenHash: cardTokenHash,
        );
    final order = payment.order.copyWith(
      status: OrderStatus.paid,
      version: savedPayment == null ? payment.order.version : payment.order.version + 1,
      updatedAtServerMs: wallMs,
    );

    if (savedPayment == null) {
      await walRepository.commitOrderAndLegs(
        order: order,
        lineItems: payment.lineItems,
        legs: <PaymentLeg>[leg],
      );
    }
    if (isChargedAfterCancel) {
      await walRepository.saveExceptionEvent(
        ExceptionEvent(
          id: 'charged-after-cancel-$orderId',
          type: ExceptionType.chargedAfterCancel,
          orderId: orderId,
          paymentLegId: leg.id,
          gatewayRef: approvalCode ?? rrn ?? leg.idempotencyKey,
          amountMinor: leg.amountMinor,
          status: ExceptionStatus.open,
          createdAtServerMs: wallMs,
        ),
      );
    }
    lastOrder = order;
    lastOrderItems = payment.lineItems;
    lastApprovalCode = approvalCode;
    lastMaskedPan = maskedPan;
    await SinglePaymentCompleter(walRepository).completePaidLeg(leg);

    if (isShiftSale) {
      recordedHistory.insert(
        0,
        TransactionHistoryEntry(
          orderId: orderId,
          rrn: rrn ?? gatewayIntentId ?? '-',
          authCode: approvalCode ?? '-',
          maskedPan: maskedPan ?? '-',
          paymentMethod: PaymentMethodKind.fromTender(tenderType),
          status: TransactionStatus.settled,
          amountMinor: amountMinor,
        ),
      );
    }
    clearResellerBooking();
    pendingCartState = null;
    notifyListeners();
  }

  void recordCompletedSaga({required Order order, required List<PaymentLeg> legs}) {
    lastOrderId = order.id;
    lastPaidAmountMinor = order.totalMinor.minor;
    lastCashTenderedMinor = null;
    lastBooking = pendingCartState?.activeBooking;
    lastPaymentMethod = PaymentMethodKind.split;
    lastSplitLegs = List<PaymentLeg>.unmodifiable(legs);
    totalSalesMinor += order.totalMinor.minor;

    String? firstApproval;
    String? firstPan;
    String? firstIntent;
    for (final leg in legs) {
      firstApproval ??= leg.approvalCode;
      firstPan ??= leg.maskedPan;
      firstIntent ??= leg.gatewayIntentId;
    }

    lastOrder = order;
    lastOrderItems = _buildOrderLineItems(order.id);
    lastApprovalCode = firstApproval;
    lastMaskedPan = firstPan;

    recordedHistory.insert(
      0,
      TransactionHistoryEntry(
        orderId: order.id,
        rrn: firstIntent ?? '-',
        authCode: firstApproval ?? '-',
        maskedPan: firstPan ?? '-',
        paymentMethod: PaymentMethodKind.split,
        status: TransactionStatus.settled,
        amountMinor: order.totalMinor.minor,
      ),
    );
    pendingCartState = null;
    notifyListeners();
  }
}

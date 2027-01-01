import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/split_payment_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/checkout_cart_line.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/cash_settlement_journal.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
import 'package:pos/features/payment_execution/application/split_payment_code.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart';
import 'package:pos/features/payment_execution/presentation/screens/cash_tender_calculator_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/dynamic_qris_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/saga_stepper.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class PaymentRouteHost extends StatefulWidget {
  const PaymentRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<PaymentRouteHost> createState() => _PaymentRouteHostState();
}

class _PaymentRouteHostState extends State<PaymentRouteHost> {
  String? _lockedSplitOrderId;
  bool _isSplitEdcConnected = true;
  bool _hasCommittedSettlement = false;

  @override
  void initState() {
    super.initState();
    if (widget.coordinator.isSplitCheckout) {
      unawaited(_probeSplitEdcConnection());
    }
  }

  Future<void> _probeSplitEdcConnection() async {
    final connected = await widget.locator<EdcDriverPort>().checkConnection();
    if (!mounted) {
      return;
    }
    setState(() {
      _isSplitEdcConnected = connected;
    });
  }

  void _confirmActiveBookingCheckIn(String? bookingCode, String? orderId) {
    if (bookingCode == null || !widget.locator.isRegistered<BookingCheckInPort>()) {
      return;
    }
    unawaited(
      widget.locator<BookingCheckInPort>().confirmCheckIn(
        bookingCode: bookingCode,
        orderId: orderId,
      ),
    );
  }

  Future<void> _commitQrisSettlement(QrisPaymentExecutionState state) async {
    if (_hasCommittedSettlement) {
      return;
    }
    final settlement = state.settlementResult;
    if (settlement == null) {
      return;
    }
    _hasCommittedSettlement = true;
    final activeBookingCode = widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
    await widget.coordinator.recordAndPersistPayment(
      walRepository: widget.locator<WalRepositoryPort>(),
      clock: widget.locator<DualClock>(),
      amountMinor: state.amountMinor,
      tenderType: widget.coordinator.selectedTender,
      savedPayment: state.savedPayment,
      gatewayIntentId: settlement.gatewayIntentId ?? state.gatewayIntentId,
      approvalCode: settlement.approvalCode,
      rrn: settlement.rrn,
      maskedPan: settlement.maskedPan,
    );
    _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
    if (mounted) {
      context.go(Routes.receipt);
    }
  }

  Future<void> _commitEdcSettlement(EdcPaymentExecutionState state) async {
    if (_hasCommittedSettlement) {
      return;
    }
    final approved = state.approvedFrame;
    if (approved == null) {
      return;
    }
    _hasCommittedSettlement = true;
    final activeBookingCode = widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
    await widget.coordinator.recordAndPersistPayment(
      walRepository: widget.locator<WalRepositoryPort>(),
      clock: widget.locator<DualClock>(),
      amountMinor: state.amountMinor,
      tenderType: TenderType.edcCard,
      savedPayment: state.savedPayment,
      approvalCode: approved.approvalCode,
      rrn: approved.stan,
      maskedPan: approved.maskedPan,
      cardTokenHash: approved.cardTokenHash,
      isChargedAfterCancel: state.cancelStatus == EdcCancelStatus.charged,
    );
    if (state.cancelStatus == EdcCancelStatus.charged) {
      return;
    }
    _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
    if (mounted) {
      context.go(Routes.receipt);
    }
  }

  void _completeSplitSaga(CheckoutSagaState state) {
    if (_hasCommittedSettlement) {
      return;
    }
    final order = state.order;
    if (order == null) {
      return;
    }
    _hasCommittedSettlement = true;
    final activeBookingCode = widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
    widget.coordinator.recordCompletedSaga(order: order, legs: state.legs);
    _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
    if (mounted) {
      context.go(Routes.receipt);
    }
  }

  void _leaveSplitSaga(CheckoutSagaState state) {
    if (!state.isSafeToStartOver) {
      widget.coordinator.takePendingCart();
    }
    final orderId = state.order?.id;
    if (orderId != null) {
      unawaited(closeAbandonedSplit(widget.locator, widget.coordinator, orderId));
    }
    context.go(Routes.register);
  }

  CheckoutCartSnapshot _pendingCartSnapshot() {
    final settings = widget.coordinator.moneySettings;
    final pending = widget.coordinator.pendingCartState;
    if (pending == null) {
      return CheckoutCartSnapshot(pricing: OrderPricingBreakdown.empty(settings));
    }
    return CheckoutCartSnapshot(
      items: pending.items
          .map(
            (item) => CheckoutCartLine(
              id: item.id,
              sku: item.sku,
              name: item.name,
              unitPriceMinor: Money(item.unitPriceMinor, settings.currency),
              quantity: item.quantity,
              catalogItemId: item.catalogItemId,
              customNote: item.customNote,
            ),
          )
          .toList(growable: false),
      discountMode: pending.discountMode,
      pricing: pending.pricing,
      mdrBasisPoints: pending.mdrBasisPoints,
    );
  }

  void _showSplitExecution(String orderId) {
    if (!mounted) {
      return;
    }
    setState(() {
      _lockedSplitOrderId = orderId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final pendingCart = widget.coordinator.pendingCartState;
    final pricing = pendingCart?.pricing;
    final grossMinusTax = pricing == null
        ? 0
        : (pricing.preRoundingTotalMinor.minor - pricing.taxMinor.minor);
    final taxMinor = pricing?.taxMinor.minor ?? 0;
    final totalMinor = pendingCart == null ? 0 : widget.coordinator.amountDueNowMinor(pendingCart);

    if (widget.coordinator.isSplitCheckout) {
      final lockedOrderId = _lockedSplitOrderId;
      final settings = widget.coordinator.moneySettings;
      return Scaffold(
        backgroundColor: PosColors.surface,
        body: SafeArea(
          child: lockedOrderId != null
              ? BlocProvider<CheckoutSagaBloc>(
                  create: (_) => CheckoutSagaBloc(
                    walRepository: wal,
                    paymentGateway: widget.locator<PaymentGatewayPort>(),
                    edcDriver: widget.locator<EdcDriverPort>(),
                    dualClock: clock,
                    cashRoundingStep: settings.cashRoundingStep,
                  )..add(CheckoutSagaLoaded(orderId: lockedOrderId)),
                  child: _SplitSagaView(
                    onCompleted: _completeSplitSaga,
                    onAbandoned: _leaveSplitSaga,
                  ),
                )
              : BlocProvider<CheckoutStagingBloc>(
                  create: (_) =>
                      CheckoutStagingBloc(
                        connectivityPort: widget.locator<ConnectivityPort>(),
                        walRepository: wal,
                        clock: clock,
                        settings: settings,
                        claimOrderId: () => widget.coordinator.claimOrderId(wal, clock),
                      )..add(
                        CheckoutStagingStarted(
                          cartSnapshot: _pendingCartSnapshot(),
                          shiftId: widget.coordinator.shiftId,
                          operatorId: widget.coordinator.operatorId,
                          isEdcConnected: _isSplitEdcConnected,
                        ),
                      ),
                  child: Center(
                    child: SplitTenderOrchestratorModal(
                      onClose: () => context.go(Routes.register),
                      onLockedOrder: _showSplitExecution,
                    ),
                  ),
                ),
        ),
      );
    }

    final body = switch (widget.coordinator.selectedTender) {
      TenderType.cash => CashTenderCalculatorScreen(
        grossSalesMinor: grossMinusTax,
        taxMinor: taxMinor,
        onBack: () => context.go(Routes.register),
        onCompleteCashPayment:
            ({
              required int tenderedMinor,
              required int changeDueMinor,
              required CashSettlementJournal journal,
            }) async {
              final activeBookingCode =
                  widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
              await widget.coordinator.recordAndPersistPayment(
                walRepository: wal,
                clock: clock,
                amountMinor: journal.cashDebitMinor,
                tenderType: TenderType.cash,
                cashTenderedMinor: tenderedMinor,
                cashRoundingMinor: journal.roundingAdjMinor,
              );
              _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
              if (widget.locator.isRegistered<ReceiptPrinterPort>()) {
                unawaited(
                  widget.locator<ReceiptPrinterPort>().openCashDrawer().catchError((Object _) {}),
                );
              }
              if (context.mounted) {
                context.go(Routes.receipt);
              }
            },
      ),
      TenderType.qris || TenderType.virtualAccount => _QrisExecutionRoute(
        locator: widget.locator,
        coordinator: widget.coordinator,
        totalMinor: totalMinor,
        clock: clock,
        onSettled: _commitQrisSettlement,
      ),
      TenderType.edcCard => _EdcExecutionRoute(
        locator: widget.locator,
        coordinator: widget.coordinator,
        totalMinor: totalMinor,
        clock: clock,
        onApproved: _commitEdcSettlement,
      ),
    };

    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(child: body),
    );
  }
}

class _SplitSagaView extends StatelessWidget {
  const _SplitSagaView({required this.onCompleted, required this.onAbandoned});

  final ValueChanged<CheckoutSagaState> onCompleted;
  final ValueChanged<CheckoutSagaState> onAbandoned;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CheckoutSagaBloc, CheckoutSagaState>(
      listener: (context, state) {
        if (state.status == CheckoutSagaStatus.ready) {
          context.read<CheckoutSagaBloc>().add(const CheckoutSagaStarted());
        } else if (state.status == CheckoutSagaStatus.completed) {
          onCompleted(state);
        }
      },
      builder: (context, state) {
        final code = state.paymentCode;
        if (code != null) {
          return _SplitCodeView(state: state, code: code);
        }
        final isFailed = state.status == CheckoutSagaStatus.failed;
        final isSaveFailure = state.errorMessage?.code == NoticeCode.splitSaveFailed;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: PosSurfaceCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(context.strings.payment.executingSplit, style: PosTypography.titleMd),
                  SizedBox(height: Spacing.md),
                  if (state.legs.isNotEmpty)
                    SagaStepper(legs: state.legs, activeLegIndex: state.activeLegIndex),
                  SizedBox(height: Spacing.md),
                  if (!isFailed)
                    Center(
                      child: PosAnimatedIcon(
                        LucideIcons.loaderCircle,
                        size: PosIconSize.xxl,
                        color: PosColors.primary,
                        loop: true,
                      ),
                    )
                  else ...<Widget>[
                    PosCalloutBanner(
                      key: const ValueKey<String>('split-saga-error-banner'),
                      tone: CalloutTone.warning,
                      title: isSaveFailure
                          ? context.strings.payment.orderNotSaved
                          : context.strings.payment.splitNotCompleted,
                      message: context.strings.notices.text(
                        state.errorMessage ?? const Notice(NoticeCode.paymentNotCompleted),
                      ),
                      isLiveRegion: true,
                    ),
                    SizedBox(height: Spacing.md),
                    if (state.canStart) ...<Widget>[
                      PosPrimaryButton(
                        key: const ValueKey<String>('split-saga-retry-btn'),
                        label: isSaveFailure
                            ? context.strings.payment.saveOrderAgain
                            : context.strings.payment.retrySplit,
                        onPressed: () =>
                            context.read<CheckoutSagaBloc>().add(const CheckoutSagaStarted()),
                      ),
                      SizedBox(height: Spacing.sm),
                    ],
                    PosSecondaryButton(
                      key: const ValueKey<String>('split-saga-cancel-btn'),
                      label: context.strings.common.backToRegister,
                      onPressed: () => onAbandoned(state),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SplitCodeView extends StatelessWidget {
  const _SplitCodeView({required this.state, required this.code});

  final CheckoutSagaState state;
  final SplitPaymentCode code;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CheckoutSagaBloc>();
    final isVirtualAccount = code.tenderType == TenderType.virtualAccount;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.all(Spacing.md),
              child: SagaStepper(legs: state.legs, activeLegIndex: state.activeLegIndex),
            ),
            Flexible(
              child: DynamicQrisExecutionScreen(
                key: ValueKey<String>('split-code-${state.activeLegIndex}'),
                tenderType: code.tenderType,
                amountMinor: code.amount.minor,
                remainingTtlMs: code.remainingTtlMs,
                canCheckStatus: code.canCheckStatus,
                qrPayload: isVirtualAccount ? null : code.value,
                vaNumber: isVirtualAccount ? code.value : null,
                vaBank: code.bank,
                cancelStatus: code.isCancelling
                    ? QrisCancelStatus.cancelling
                    : QrisCancelStatus.none,
                onCheckStatus: () => bloc.add(const CheckoutSagaCodeCheckRequested()),
                onCancel: () => bloc.add(const CheckoutSagaPaymentCancelled()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QrisExecutionRoute extends StatelessWidget {
  const _QrisExecutionRoute({
    required this.locator,
    required this.coordinator,
    required this.totalMinor,
    required this.clock,
    required this.onSettled,
  });

  final GetIt locator;
  final AppRouteCoordinator coordinator;
  final int totalMinor;
  final DualClock clock;
  final Future<void> Function(QrisPaymentExecutionState state) onSettled;

  @override
  Widget build(BuildContext context) {
    final walRepository = locator<WalRepositoryPort>();
    return BlocProvider<QrisPaymentExecutionBloc>(
      create: (_) => QrisPaymentExecutionBloc(
        paymentGateway: locator<PaymentGatewayPort>(),
        clock: clock,
        walRepository: walRepository,
        buildPayment: (idempotencyKey) => coordinator.buildPendingPayment(
          walRepository: walRepository,
          clock: clock,
          amountMinor: totalMinor,
          tenderType: coordinator.selectedTender,
          idempotencyKey: idempotencyKey,
        ),
        tenderType: coordinator.selectedTender,
        amountMinor: Money(totalMinor, coordinator.moneySettings.currency),
      )..add(const QrisPaymentExecutionAuthorizationStarted()),
      child: BlocConsumer<QrisPaymentExecutionBloc, QrisPaymentExecutionState>(
        listenWhen: (previous, current) =>
            previous.isSettled != current.isSettled ||
            previous.cancelStatus != current.cancelStatus,
        listener: (context, state) {
          if (state.isSettled) {
            unawaited(onSettled(state));
          } else if (state.isCancelled) {
            context.go(Routes.register);
          }
        },
        builder: (context, state) {
          final bloc = context.read<QrisPaymentExecutionBloc>();
          return DynamicQrisExecutionScreen(
            tenderType: coordinator.selectedTender,
            amountMinor: state.amountMinor,
            remainingTtlMs: state.remainingTtlMs,
            canCheckStatus: state.canCheckStatus,
            qrPayload: state.qrPayload,
            vaNumber: state.vaNumber,
            vaBank: state.vaBank,
            gatewayIntentId: state.gatewayIntentId,
            isAuthorizing: state.isAuthorizing,
            errorMessage: switch (state.errorMessage) {
              final notice? => context.strings.notices.text(notice),
              null => null,
            },
            onCheckStatus: () =>
                bloc.add(const QrisPaymentExecutionStatusCheckRequested(isManual: true)),
            onGenerateNewQr: () => bloc.add(const QrisPaymentExecutionAuthorizationStarted()),
            cancelStatus: state.cancelStatus,
            onCancel: () => bloc.add(const QrisPaymentExecutionCancelled()),
            onLeave: () => context.go(Routes.register),
          );
        },
      ),
    );
  }
}

class _EdcExecutionRoute extends StatelessWidget {
  const _EdcExecutionRoute({
    required this.locator,
    required this.coordinator,
    required this.totalMinor,
    required this.clock,
    required this.onApproved,
  });

  final GetIt locator;
  final AppRouteCoordinator coordinator;
  final int totalMinor;
  final DualClock clock;
  final Future<void> Function(EdcPaymentExecutionState state) onApproved;

  @override
  Widget build(BuildContext context) {
    final walRepository = locator<WalRepositoryPort>();
    return BlocProvider<EdcPaymentExecutionBloc>(
      create: (_) => EdcPaymentExecutionBloc(
        edcDriver: locator<EdcDriverPort>(),
        walRepository: walRepository,
        buildPayment: (idempotencyKey) => coordinator.buildPendingPayment(
          walRepository: walRepository,
          clock: clock,
          amountMinor: totalMinor,
          tenderType: TenderType.edcCard,
          idempotencyKey: idempotencyKey,
        ),
        clock: clock,
        amountMinor: Money(totalMinor, coordinator.moneySettings.currency),
      )..add(const EdcPaymentExecutionSaleStarted()),
      child: BlocConsumer<EdcPaymentExecutionBloc, EdcPaymentExecutionState>(
        listenWhen: (previous, current) =>
            !previous.isApproved && current.isApproved ||
            previous.cancelStatus != current.cancelStatus,
        listener: (context, state) {
          if (state.isApproved) {
            unawaited(onApproved(state));
          } else if (state.cancelStatus == EdcCancelStatus.cancelled) {
            context.go(Routes.register);
          }
        },
        builder: (context, state) {
          final bloc = context.read<EdcPaymentExecutionBloc>();
          return EdcCardExecutionScreen(
            amountMinor: state.amountMinor,
            phase: state.phase,
            idempotencyKey: state.idempotencyKey,
            isVelocityLocked: state.isVelocityLocked,
            terminalErrorMessage: state.terminalErrorMessage,
            isSaveFailed: state.isSaveFailed,
            onRetryWithIdempotencyKey: (key) =>
                bloc.add(EdcPaymentExecutionSaleStarted(reuseIdempotencyKey: key)),
            cancelStatus: state.cancelStatus,
            onCancel: () => bloc.add(const EdcPaymentExecutionSaleCancelled()),
            onLeave: () => context.go(Routes.register),
          );
        },
      ),
    );
  }
}

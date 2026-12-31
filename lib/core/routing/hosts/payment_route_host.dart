import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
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
      idempotencyKey: state.idempotencyKey,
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
      idempotencyKey: state.idempotencyKey,
      approvalCode: approved.approvalCode,
      rrn: approved.stan,
      maskedPan: approved.maskedPan,
      cardTokenHash: approved.cardTokenHash,
    );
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

  @override
  Widget build(BuildContext context) {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final pricing = widget.coordinator.pendingCartState?.pricing;
    final grossMinusTax = pricing == null
        ? 0
        : (pricing.preRoundingTotalMinor.minor - pricing.taxMinor.minor);
    final taxMinor = pricing?.taxMinor.minor ?? 0;
    final totalMinor = pricing?.totalMinor.minor ?? 0;

    if (widget.coordinator.isSplitCheckout) {
      final lockedOrderId = _lockedSplitOrderId;
      if (lockedOrderId != null) {
        return _buildSplitSagaExecution(lockedOrderId: lockedOrderId, wal: wal, clock: clock);
      }
      return _buildSplitStaging(wal: wal, clock: clock);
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
      TenderType.qris ||
      TenderType.virtualAccount => _buildQrisExecution(totalMinor: totalMinor, clock: clock),
      TenderType.edcCard => _buildEdcExecution(totalMinor: totalMinor, clock: clock),
    };

    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(child: body),
    );
  }

  Widget _buildSplitStaging({required WalRepositoryPort wal, required DualClock clock}) {
    final settings = widget.coordinator.moneySettings;
    final pending = widget.coordinator.pendingCartState;
    final cartSnapshot = pending == null
        ? CheckoutCartSnapshot(pricing: OrderPricingBreakdown.empty(settings))
        : CheckoutCartSnapshot(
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
    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: BlocProvider<CheckoutStagingBloc>(
          create: (_) =>
              CheckoutStagingBloc(
                connectivityPort: widget.locator<ConnectivityPort>(),
                walRepository: wal,
                clock: clock,
                settings: settings,
              )..add(
                CheckoutStagingStarted(
                  cartSnapshot: cartSnapshot,
                  shiftId: widget.coordinator.shiftId,
                  operatorId: widget.coordinator.operatorId,
                  isEdcConnected: _isSplitEdcConnected,
                ),
              ),
          child: Center(
            child: SplitTenderOrchestratorModal(
              onClose: () => context.go(Routes.register),
              onLockedOrder: (orderId) {
                if (!mounted) {
                  return;
                }
                setState(() {
                  _lockedSplitOrderId = orderId;
                });
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplitSagaExecution({
    required String lockedOrderId,
    required WalRepositoryPort wal,
    required DualClock clock,
  }) {
    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: BlocProvider<CheckoutSagaBloc>(
          create: (_) => CheckoutSagaBloc(
            walRepository: wal,
            paymentGateway: widget.locator<PaymentGatewayPort>(),
            edcDriver: widget.locator<EdcDriverPort>(),
            dualClock: clock,
            cashRoundingStep: widget.coordinator.moneySettings.cashRoundingStep,
          )..add(CheckoutSagaLoaded(orderId: lockedOrderId)),
          child: BlocConsumer<CheckoutSagaBloc, CheckoutSagaState>(
            listener: (context, state) {
              if (state.status == CheckoutSagaStatus.ready) {
                context.read<CheckoutSagaBloc>().add(const CheckoutSagaStarted());
              } else if (state.status == CheckoutSagaStatus.completed) {
                _completeSplitSaga(state);
              }
            },
            builder: (context, state) {
              final isFailed = state.status == CheckoutSagaStatus.failed;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: PosSurfaceCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(context.strings.payment.executingSplit, style: PosTypography.titleMd),
                        const SizedBox(height: Spacing.md),
                        if (state.legs.isNotEmpty)
                          SagaStepper(legs: state.legs, activeLegIndex: state.activeLegIndex),
                        const SizedBox(height: Spacing.md),
                        if (!isFailed)
                          const Center(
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
                            title: context.strings.payment.splitNotCompleted,
                            message: context.strings.notices.text(
                              state.errorMessage ?? const Notice(NoticeCode.paymentNotCompleted),
                            ),
                            isLiveRegion: true,
                          ),
                          const SizedBox(height: Spacing.md),
                          PosPrimaryButton(
                            key: const ValueKey<String>('split-saga-retry-btn'),
                            label: context.strings.payment.retrySplit,
                            onPressed: () =>
                                context.read<CheckoutSagaBloc>().add(const CheckoutSagaStarted()),
                          ),
                          const SizedBox(height: Spacing.sm),
                          PosSecondaryButton(
                            key: const ValueKey<String>('split-saga-cancel-btn'),
                            label: context.strings.common.backToRegister,
                            onPressed: () => context.go(Routes.register),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildQrisExecution({required int totalMinor, required DualClock clock}) {
    final nextOrderId = widget.coordinator.peekNextOrderId();
    return BlocProvider<QrisPaymentExecutionBloc>(
      create: (_) => QrisPaymentExecutionBloc(
        paymentGateway: widget.locator<PaymentGatewayPort>(),
        clock: clock,
        orderId: nextOrderId,
        paymentLegId: 'leg-$nextOrderId-1',
        tenderType: widget.coordinator.selectedTender,
        amountMinor: Money(totalMinor, widget.coordinator.moneySettings.currency),
      )..add(const QrisPaymentExecutionAuthorizationStarted()),
      child: BlocConsumer<QrisPaymentExecutionBloc, QrisPaymentExecutionState>(
        listenWhen: (previous, current) => !previous.isSettled && current.isSettled,
        listener: (context, state) => unawaited(_commitQrisSettlement(state)),
        builder: (context, state) {
          final bloc = context.read<QrisPaymentExecutionBloc>();
          return DynamicQrisExecutionScreen(
            tenderType: widget.coordinator.selectedTender,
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
            onCancel: () => context.go(Routes.register),
          );
        },
      ),
    );
  }

  Widget _buildEdcExecution({required int totalMinor, required DualClock clock}) {
    return BlocProvider<EdcPaymentExecutionBloc>(
      create: (_) => EdcPaymentExecutionBloc(
        edcDriver: widget.locator<EdcDriverPort>(),
        clock: clock,
        amountMinor: Money(totalMinor, widget.coordinator.moneySettings.currency),
      )..add(const EdcPaymentExecutionSaleStarted()),
      child: BlocConsumer<EdcPaymentExecutionBloc, EdcPaymentExecutionState>(
        listenWhen: (previous, current) => !previous.isApproved && current.isApproved,
        listener: (context, state) => unawaited(_commitEdcSettlement(state)),
        builder: (context, state) {
          final bloc = context.read<EdcPaymentExecutionBloc>();
          return EdcCardExecutionScreen(
            amountMinor: state.amountMinor,
            phase: state.phase,
            idempotencyKey: state.idempotencyKey,
            isVelocityLocked: state.isVelocityLocked,
            terminalErrorMessage: state.terminalErrorMessage,
            onRetryWithIdempotencyKey: (key) =>
                bloc.add(EdcPaymentExecutionSaleStarted(reuseIdempotencyKey: key)),
            onCancel: () {
              bloc.add(const EdcPaymentExecutionSaleCancelled());
              if (context.mounted) {
                context.go(Routes.register);
              }
            },
          );
        },
      ),
    );
  }
}

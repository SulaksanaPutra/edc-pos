import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/cart_addon_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_header_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_search_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_workspace_tab_capability.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/language_picker_helper.dart';
import 'package:pos/core/routing/hosts/pin_lockout_helper.dart';
import 'package:pos/core/routing/hosts/reseller_booking_helper.dart';
import 'package:pos/core/routing/hosts/terminal_health_sheet_helper.dart';
import 'package:pos/core/routing/hosts/terminal_lock_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:pos/features/payment_execution/application/payment_method_policy.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/offline_queue_modal.dart';
import 'package:pos/features/register/application/bloc_register_cart_gateway.dart';
import 'package:pos/features/register/application/register_mode_policy.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/bloc/custom_amount_keypad_bloc.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/calculation_details_popover.dart';
import 'package:pos/features/register/presentation/widgets/cashier_session_popover.dart';
import 'package:pos/features/register/presentation/widgets/register_workspace_tab_item.dart';
import 'package:pos/features/register/presentation/widgets/self_checkout_assistance_modal.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_bloc.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_created_modal.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_form_modal.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_session_popover.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class RegisterRouteHost extends StatefulWidget {
  const RegisterRouteHost({
    required this.locator,
    required this.coordinator,
    required this.chaosEnabled,
    super.key,
  });

  final GetIt locator;
  final AppRouteCoordinator coordinator;
  final bool chaosEnabled;

  @override
  State<RegisterRouteHost> createState() => _RegisterRouteHostState();
}

class _RegisterRouteHostState extends State<RegisterRouteHost> {
  int _exceptionCount = 0;
  int _offlineCount = 0;
  bool _isSessionMenuOpen = false;
  bool _isClosingBill = false;
  String _storeName = '';
  String _registerLabel = '';
  String _terminalId = '';
  late final CatalogBloc _catalogBloc;
  late final CartBloc _cartBloc;
  StreamSubscription<SyncResult>? _syncSubscription;

  @override
  void initState() {
    super.initState();
    _catalogBloc = CatalogBloc(walRepository: widget.locator<WalRepositoryPort>())
      ..add(const CatalogLoadRequested());
    _cartBloc = CartBloc(
      heldOrderDao: widget.locator<HeldOrderRepositoryPort>(),
      clock: widget.locator<DualClock>(),
      couponPort: widget.locator.isRegistered<CouponPort>() ? widget.locator<CouponPort>() : null,
      shiftId: widget.coordinator.shiftId,
      operatorId: widget.coordinator.operatorId,
      settings: widget.coordinator.moneySettings,
      initialState: widget.coordinator.takePendingCart(),
    )..add(const CartStarted());
    final cachedConfig = widget.coordinator.terminalConfig;
    if (cachedConfig != null) {
      _storeName = cachedConfig.storeName;
      _registerLabel = cachedConfig.registerLabel;
      _terminalId = cachedConfig.terminalId;
    }
    unawaited(_refreshCounters());
    if (widget.coordinator.accessMode.isSelfCheckout) {
      unawaited(_ensureSelfCheckoutSession());
    }
    if (widget.coordinator.accessMode.isReseller) {
      unawaited(createMissingResellerBookings(widget.locator));
    }
    if (widget.locator.isRegistered<MasterDataSyncPort>()) {
      _syncSubscription = widget.locator<MasterDataSyncPort>().dataChangedStream.listen((_) {
        if (!mounted) {
          return;
        }
        if (!_catalogBloc.isClosed) {
          _catalogBloc.add(const CatalogLoadRequested());
        }
        unawaited(_refreshCounters());
      });
    }
  }

  @override
  void dispose() {
    unawaited(_syncSubscription?.cancel());
    unawaited(_catalogBloc.close());
    unawaited(_cartBloc.close());
    super.dispose();
  }

  Future<void> _refreshCounters() async {
    final wal = widget.locator<WalRepositoryPort>();
    final config = await wal.getTerminalConfig();
    final exceptions = await wal.getOpenExceptions();
    final offline = await wal.getOfflineQueue();
    if (!mounted) {
      return;
    }
    if (config != null) {
      _cartBloc.add(CartMoneySettingsChanged(config.moneySettings));
    }
    setState(() {
      if (config != null) {
        widget.coordinator.terminalConfig = config;
        _storeName = config.storeName;
        _registerLabel = config.registerLabel;
        _terminalId = config.terminalId;
      }
      _exceptionCount = exceptions.length;
      _offlineCount = offline.length;
    });
  }

  String _formatUptime(int elapsedMs) {
    final strings = context.strings.common;
    final totalSeconds = (elapsedMs < 0 ? 0 : elapsedMs) ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return strings.hoursMinutes(hours, DateTimeFormatter.twoDigits(minutes));
    }
    if (minutes > 0) {
      return strings.minutesSeconds(minutes, DateTimeFormatter.twoDigits(seconds));
    }
    return strings.secondsShort(seconds);
  }

  Future<void> _ensureSelfCheckoutSession() async {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final masterDataSync = widget.locator.isRegistered<MasterDataSyncPort>()
        ? widget.locator<MasterDataSyncPort>()
        : null;

    if (widget.coordinator.activeShift == null) {
      final config = masterDataSync != null
          ? await masterDataSync.ensureGuestSelfCheckoutReady()
          : await wal.getTerminalConfig();
      final guestOperator = masterDataSync?.guestSelfCheckoutOperator;
      if (config == null || guestOperator == null) {
        if (mounted) {
          PosToast.show(
            context,
            message: context.strings.register.notProvisioned,
            tone: PosToastTone.warning,
          );
        }
        return;
      }
      final existingShift = await wal.getActiveShift();
      if (existingShift != null && !existingShift.isGuestShift) {
        if (mounted) {
          widget.coordinator.clearSession();
          context.go(Routes.boot);
        }
        return;
      }
      final ShiftSession shift;
      if (existingShift != null && existingShift.status != ShiftStatus.closed) {
        shift = existingShift;
      } else {
        shift = ShiftSession(
          id: '${ShiftSession.guestIdPrefix}${clock.serverSyncedMs}',
          terminalId: config.terminalId,
          batchNumber: await wal.getNextBatchNumber(),
          batchStatus: BatchStatus.open,
          ownerOperatorId: guestOperator.id,
          activeOperatorId: guestOperator.id,
          openingFloatMinor: Money.zero(config.moneySettings.currency),
          status: ShiftStatus.open,
          openedAtServerMs: clock.serverSyncedMs,
          openedAtMonotonicMs: clock.monotonicMs,
        );
        await wal.saveShiftSession(shift);
      }
      widget.coordinator
        ..activeShift = shift
        ..activeOperator = guestOperator
        ..terminalConfig = config;
    }

    if (widget.coordinator.activeSelfCheckoutSession == null &&
        widget.locator.isRegistered<SelfCheckoutSessionPort>()) {
      final terminalId = widget.coordinator.terminalConfig?.terminalId ?? 'KIOSK-SCO-01';
      final result = await widget.locator<SelfCheckoutSessionPort>().startSession(
        terminalId: terminalId,
      );
      if (result case Ok(:final value)) {
        widget.coordinator.activeSelfCheckoutSession = value;
      }
    }
    if (mounted) {
      setState(() {
        final cfg = widget.coordinator.terminalConfig;
        if (cfg != null) {
          _storeName = cfg.storeName;
          _registerLabel = cfg.registerLabel;
          _terminalId = cfg.terminalId;
        }
      });
    }
  }

  Future<void> _openAssistanceModal(BuildContext context) async {
    final sessionPort = widget.locator.isRegistered<SelfCheckoutSessionPort>()
        ? widget.locator<SelfCheckoutSessionPort>()
        : null;
    final session = widget.coordinator.activeSelfCheckoutSession;

    await PosModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => SelfCheckoutAssistanceModal(
        initialRequested: session?.assistanceRequested ?? false,
        onRequestHelp: (reason) {
          if (sessionPort != null && session != null) {
            unawaited(
              sessionPort.requestAssistance(sessionId: session.sessionId, reason: reason).then((r) {
                if (r case Ok(:final value)) {
                  widget.coordinator.activeSelfCheckoutSession = value;
                }
              }),
            );
          }
        },
        onAttendantUnlock: () {
          Navigator.of(dialogContext).pop();
          unawaited(_openStaffOverrideUnlock(context));
        },
        onCancel: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  Future<void> _openStaffOverrideUnlock(BuildContext context) async {
    final wal = widget.locator<WalRepositoryPort>();
    final operators = await wal.getActiveOperators();
    final lockoutBloc = createPinLockout(
      widget.locator,
      scope: PinAttemptScope.supervisor,
      terminalId: _terminalId,
      currency: widget.coordinator.moneySettings.currency,
    );
    final elevationBloc = SupervisorElevationBloc(
      operators: operators,
      allowedReasonCodes: const <StructuredReasonCode>[],
      lockoutBloc: lockoutBloc,
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
    );

    if (!context.mounted) {
      await elevationBloc.close();
      await lockoutBloc.close();
      return;
    }

    final supervisorId = await PosModalSheet.present<String>(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
          BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
        ],
        child: SupervisorElevationModal(
          title: context.strings.register.assistanceTitle,
          actionSummary: context.strings.register.unlockStaffSummary,
          terminalId: _terminalId,
          onScanSupervisorOverrideQr: () {},
          onAuthorized: () =>
              Navigator.of(dialogContext).pop(elevationBloc.state.authorizedResult?.supervisorId),
        ),
      ),
    );

    await elevationBloc.close();
    await lockoutBloc.close();

    if (supervisorId != null && context.mounted) {
      final session = widget.coordinator.activeSelfCheckoutSession;
      if (session != null && widget.locator.isRegistered<SelfCheckoutSessionPort>()) {
        await widget.locator<SelfCheckoutSessionPort>().resolveAssistance(
          sessionId: session.sessionId,
          supervisorId: supervisorId,
        );
      }
      widget.coordinator.clearSession();
      if (context.mounted) {
        context.go(Routes.boot);
      }
    }
  }

  Future<void> _openSessionMenu(BuildContext context) async {
    if (_isSessionMenuOpen) {
      return;
    }
    _isSessionMenuOpen = true;
    const anchorRect = Rect.fromLTWH(20, 28, 200, 48);
    if (widget.coordinator.accessMode.isReseller) {
      await _openResellerMenu(context, anchorRect);
      _isSessionMenuOpen = false;
      return;
    }
    final operator = widget.coordinator.activeOperator;
    final shift = widget.coordinator.activeShift;
    final clock = widget.locator<DualClock>();
    final openedMs = shift?.openedAtMonotonicMs ?? clock.monotonicMs;
    final uptime = _formatUptime(clock.monotonicMs - openedMs);

    try {
      await PosAnchoredPopover.present<void>(
        context: context,
        closeSemanticLabel: context.strings.register.closeSessionMenu,
        builder: (dialogContext) => CashierSessionPopover(
          anchorRect: anchorRect,
          operatorName: operator?.displayName ?? '-',
          operatorRole: operator?.role.name.toUpperCase() ?? '-',
          shiftLabel: '#${shift?.batchNumber ?? 1}',
          shiftStartedTimeLabel: context.strings.register.boot,
          uptimeLabel: uptime,
          openingFloatMinor: shift?.openingFloatMinor.minor ?? 0,
          exceptionCount: _exceptionCount,
          enableChaosEntry: widget.chaosEnabled && widget.coordinator.accessMode.isCashierAdmin,
          onClose: () => Navigator.of(dialogContext).pop(),
          onExitGuestSelfCheckout: widget.coordinator.isGuestSelfCheckout
              ? () {
                  Navigator.of(dialogContext).pop();
                  unawaited(_exitGuestSelfCheckout(context));
                }
              : null,
          onLockTerminal: () {
            Navigator.of(dialogContext).pop();
            unawaited(_openTerminalLock(context));
          },
          onOpenDiagnostics: () {
            Navigator.of(dialogContext).pop();
            unawaited(showTerminalHealthSheet(context, widget.locator, widget.coordinator));
          },
          onOpenSupervisorConsole: () {
            Navigator.of(dialogContext).pop();
            unawaited(_openSupervisorWithRbac(context));
          },
          onOpenChaosConsole: widget.chaosEnabled
              ? () {
                  Navigator.of(dialogContext).pop();
                  context.go(Routes.chaos);
                }
              : null,
        ),
      );
    } finally {
      _isSessionMenuOpen = false;
    }
  }

  Future<void> _openResellerMenu(BuildContext context, Rect anchorRect) {
    final reseller = widget.coordinator.resellerSession?.reseller;
    return PosAnchoredPopover.present<void>(
      context: context,
      closeSemanticLabel: context.strings.register.closeSessionMenu,
      builder: (dialogContext) => ResellerSessionPopover(
        anchorRect: anchorRect,
        resellerName: reseller?.displayName ?? '-',
        onOpenSales: () {
          Navigator.of(dialogContext).pop();
          widget.coordinator.pendingCartState = _cartBloc.state;
          context.go(Routes.resellerSales);
        },
        onClose: () => Navigator.of(dialogContext).pop(),
        onSignOut: () {
          Navigator.of(dialogContext).pop();
          widget.coordinator.clearSession();
          context.go(Routes.boot);
        },
      ),
    );
  }

  Future<void> _exitGuestSelfCheckout(BuildContext context) async {
    final shift = widget.coordinator.activeShift;
    if (shift != null && shift.isGuestShift && shift.status != ShiftStatus.closed) {
      final wal = widget.locator<WalRepositoryPort>();
      final clock = widget.locator<DualClock>();
      await wal.saveShiftSession(
        shift.copyWith(status: ShiftStatus.closed, closedAtServerMs: clock.serverSyncedMs),
      );
    }
    widget.coordinator.clearSession();
    if (context.mounted) {
      context.go(Routes.boot);
    }
  }

  Future<void> _openTerminalLock(BuildContext context) async {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final shift =
        widget.coordinator.activeShift ??
        await wal.getActiveShift() ??
        ShiftSession(
          id: widget.coordinator.shiftId,
          terminalId: _terminalId,
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: widget.coordinator.operatorId,
          activeOperatorId: widget.coordinator.operatorId,
          openingFloatMinor: Money.zero(widget.coordinator.moneySettings.currency),
          status: ShiftStatus.open,
          openedAtServerMs: clock.serverSyncedMs,
          openedAtMonotonicMs: clock.monotonicMs,
        );

    if (!context.mounted) {
      return;
    }
    await showTerminalLock(context, widget.locator, widget.coordinator, shift: shift);
  }

  Future<void> _openSupervisorWithRbac(BuildContext context) async {
    if (widget.coordinator.accessMode.isReseller) {
      return;
    }
    if (widget.coordinator.canOpenSupervisorConsole) {
      context.go(Routes.supervisor);
      return;
    }

    final wal = widget.locator<WalRepositoryPort>();
    final operators = await wal.getActiveOperators();
    final lockoutBloc = createPinLockout(
      widget.locator,
      scope: PinAttemptScope.supervisor,
      terminalId: _terminalId,
      currency: widget.coordinator.moneySettings.currency,
    );
    final elevationBloc = SupervisorElevationBloc(
      operators: operators,
      allowedReasonCodes: const <StructuredReasonCode>[],
      lockoutBloc: lockoutBloc,
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
    );

    if (!context.mounted) {
      await elevationBloc.close();
      await lockoutBloc.close();
      return;
    }

    final supervisorId = await PosModalSheet.present<String>(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
          BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
        ],
        child: SupervisorElevationModal(
          title: context.strings.register.elevationTitle,
          actionSummary: context.strings.register.elevationSummary,
          terminalId: _terminalId,
          onScanSupervisorOverrideQr: () {},
          onAuthorized: () =>
              Navigator.of(dialogContext).pop(elevationBloc.state.authorizedResult?.supervisorId),
        ),
      ),
    );

    await elevationBloc.close();
    await lockoutBloc.close();

    if (supervisorId != null && context.mounted) {
      widget.coordinator.approvingSupervisorId = supervisorId;
      context.go(Routes.supervisor);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<CatalogBloc>.value(value: _catalogBloc),
        BlocProvider<CartBloc>.value(value: _cartBloc),
        BlocProvider<CustomAmountKeypadBloc>(create: (_) => CustomAmountKeypadBloc()),
      ],
      child: Builder(
        builder: (innerContext) {
          final isGuest = widget.coordinator.isGuestSelfCheckout;
          final canSeeStoreActivity = widget.coordinator.accessMode.isCashierAdmin;
          void openTerminalHealth() =>
              unawaited(showTerminalHealthSheet(innerContext, widget.locator, widget.coordinator));
          final tenantCaps = widget.locator.isRegistered<ActiveTenantCapabilities>()
              ? widget.locator<ActiveTenantCapabilities>().forAccessMode(
                  widget.coordinator.accessMode,
                )
              : null;
          final nextOrderNumber = widget.coordinator.peekNextOrderId(
            clock: widget.locator<DualClock>(),
          );
          final capabilityContext = RegisterCapabilityContext(
            accessMode: widget.coordinator.accessMode,
            copy: innerContext.posCopy,
            cartGateway: BlocRegisterCartGateway(innerContext.read<CartBloc>()),
            isOnline: true,
            terminalId: widget.coordinator.terminalConfig?.terminalId ?? _terminalId,
            orderNumber: nextOrderNumber,
            onCheckoutRequested: () {
              final cartState = innerContext.read<CartBloc>().state;
              unawaited(_startCheckout(innerContext, cartState));
            },
            onOrderNumberConsumed: () {
              widget.coordinator.orderCounter += 1;
            },
          );
          RegisterSearchActionCapability? activeSearchAction;
          for (final action
              in tenantCaps?.searchActions ?? const <RegisterSearchActionCapability>[]) {
            if (action.isVisible(capabilityContext)) {
              activeSearchAction = action;
              break;
            }
          }
          final headerActions = <Widget>[
            for (final action
                in tenantCaps?.headerActions ?? const <RegisterHeaderActionCapability>[])
              if (action.isVisible(capabilityContext))
                PosSecondaryButton(
                  key: action.buttonKey,
                  label: action.label(capabilityContext),
                  leadingIcon: action.icon,
                  onPressed: () => action.onTrigger(innerContext, capabilityContext),
                ),
          ];
          final workspaceTabs = <RegisterWorkspaceTabItem>[
            for (final tab in tenantCaps?.workspaceTabs ?? const <RegisterWorkspaceTabCapability>[])
              if (tab.isVisible(capabilityContext))
                RegisterWorkspaceTabItem(
                  id: tab.id,
                  label: tab.label(capabilityContext),
                  child: tab.buildWorkspace(innerContext, capabilityContext),
                ),
          ];
          final cartHeaderActions = <Widget>[
            for (final action
                in tenantCaps?.cartHeaderActions ?? const <CartHeaderActionCapability>[])
              if (action.isVisible(capabilityContext))
                action.buildTrigger(innerContext, capabilityContext),
          ];
          final cartAddons = <Widget>[
            for (final addon in tenantCaps?.cartAddons ?? const <CartAddonCapability>[])
              if (addon.isVisible(capabilityContext))
                addon.buildAddon(innerContext, capabilityContext),
          ];
          final cartFooterActions = <Widget>[
            for (final action
                in tenantCaps?.cartFooterActions ?? const <CartFooterActionCapability>[])
              if (action.isVisible(capabilityContext))
                action.buildAction(innerContext, capabilityContext),
          ];
          return RegisterScreen(
            accessMode: widget.coordinator.accessMode,
            storeName: _storeName,
            registerLabel: isGuest ? context.strings.register.selfCheckout : _registerLabel,
            cashierShortName: isGuest
                ? context.strings.register.guest
                : (widget.coordinator.activeOperator?.shortName ?? '-'),
            orderNumber: nextOrderNumber,
            exceptionCount: canSeeStoreActivity ? _exceptionCount : 0,
            offlineQueuedCount: canSeeStoreActivity ? _offlineCount : 0,
            headerActionWidgets: headerActions,
            extraWorkspaceTabs: workspaceTabs,
            cartHeaderActionWidgets: cartHeaderActions,
            cartAddonWidgets: cartAddons,
            cartFooterActionWidgets: cartFooterActions,
            allowSplitPayment: tenantCaps?.allowSplitPayment,
            catalogCard: tenantCaps?.catalogCard,
            cartItems: tenantCaps?.cartItems,
            onRequestAssistance: () => unawaited(_openAssistanceModal(innerContext)),
            onStaffLogin: () => unawaited(_openStaffOverrideUnlock(innerContext)),
            onLanguageTap: () => unawaited(showLanguagePicker(innerContext, widget.coordinator)),
            onCartCleared: widget.coordinator.endGuestLanguage,
            onSessionTap: () => unawaited(_openSessionMenu(innerContext)),
            onTitleTap: widget.chaosEnabled && widget.coordinator.accessMode.isCashierAdmin
                ? () => innerContext.go(Routes.chaos)
                : null,
            onExceptionTap: () => unawaited(_openSupervisorWithRbac(innerContext)),
            onOfflineQueueTap: () => unawaited(
              PosModalSheet.present<void>(
                context: innerContext,
                builder: (dialogContext) => OfflineQueueModal(
                  queuedCount: _offlineCount,
                  aggregateExposureMinor: 0,
                  declinedCount: 0,
                  isOnline: true,
                  onSyncNow: () => Navigator.of(dialogContext).pop(),
                  onClose: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
            onSystemStatusTap: canSeeStoreActivity ? openTerminalHealth : null,
            onEdcStatusTap: canSeeStoreActivity ? openTerminalHealth : null,
            onPrinterStatusTap: canSeeStoreActivity ? openTerminalHealth : null,
            onScanBarcode: activeSearchAction != null
                ? () => activeSearchAction!.onTrigger(innerContext, capabilityContext)
                : null,
            onTaxInfoPressed: () => unawaited(
              CalculationDetailsPopover.show(
                context: innerContext,
                anchorRect: Rect.fromLTWH(size.width - 340, size.height - 220, 40, 40),
                cartBloc: innerContext.read<CartBloc>(),
              ),
            ),
            onSplitPayment: () {
              final cartState = innerContext.read<CartBloc>().state;
              widget.coordinator.setPendingCart(cartState, TenderType.edcCard, isSplit: true);
              innerContext.go(Routes.payment);
            },
            onCharge: () {
              final cartState = innerContext.read<CartBloc>().state;
              unawaited(_startCheckout(innerContext, cartState));
            },
          );
        },
      ),
    );
  }

  Future<void> _startCheckout(BuildContext innerContext, CartState cartState) async {
    if (widget.coordinator.accessMode.isReseller) {
      final bookingHours = widget.coordinator.terminalConfig?.bookingHours;
      if (bookingHours == null) {
        PosToast.show(
          innerContext,
          message: innerContext.strings.notices.text(const Notice(NoticeCode.storeSettingsMissing)),
          tone: PosToastTone.warning,
        );
        return;
      }
      final bloc = ResellerBookingFormBloc(
        bookingHours: bookingHours,
        clock: widget.locator<DualClock>(),
        initialDraft: widget.coordinator.resellerBookingDraft,
        totalMinor: cartState.pricing.totalMinor,
        canPayLater: cartState.discountMinor == 0,
        createUnpaidBooking: (draft) =>
            createUnpaidResellerBooking(widget.locator, widget.coordinator, draft, cartState),
      );
      await ResellerBookingFormModal.show(innerContext, bloc);
      final form = bloc.state;
      widget.coordinator.resellerBookingDraft = form.draft;
      unawaited(bloc.close());
      if (!form.isConfirmed || !innerContext.mounted) {
        return;
      }
      final createdBooking = form.createdBooking;
      if (createdBooking != null) {
        widget.coordinator.clearResellerBooking();
        innerContext.read<CartBloc>().add(const CartCleared());
        await ResellerBookingCreatedModal.show(innerContext, createdBooking);
        return;
      }
    }
    final policy = RegisterModePolicy.fromAccessMode(widget.coordinator.accessMode);
    if (policy.canCloseWithNothingDue && !cartState.isEmpty && cartState.totalMinor == 0) {
      await _closeBillWithNothingDue(innerContext, cartState);
      return;
    }
    _openChoosePaymentModal(innerContext, cartState);
  }

  Future<void> _closeBillWithNothingDue(BuildContext innerContext, CartState cartState) async {
    if (_isClosingBill) {
      return;
    }
    _isClosingBill = true;
    final Notice? problem;
    try {
      problem = await widget.coordinator.closeBillWithNothingDue(
        walRepository: widget.locator<WalRepositoryPort>(),
        checkInPort: widget.locator<BookingCheckInPort>(),
        clock: widget.locator<DualClock>(),
        cart: cartState,
      );
    } finally {
      _isClosingBill = false;
    }
    if (!innerContext.mounted) {
      return;
    }
    if (problem != null) {
      PosToast.show(
        innerContext,
        message: innerContext.strings.notices.text(problem),
        tone: PosToastTone.warning,
      );
      return;
    }
    innerContext.go(Routes.receipt);
  }

  void _openChoosePaymentModal(BuildContext innerContext, CartState cartState) {
    final totalMinor = widget.coordinator.amountDueNowMinor(cartState);
    final tenantCaps = widget.locator.isRegistered<ActiveTenantCapabilities>()
        ? widget.locator<ActiveTenantCapabilities>().forAccessMode(widget.coordinator.accessMode)
        : null;
    final basePolicy = PaymentMethodPolicy.fromAccessMode(widget.coordinator.accessMode);
    final effectivePolicy = tenantCaps == null
        ? basePolicy
        : PaymentMethodPolicy(
            accessMode: basePolicy.accessMode,
            allowCash: basePolicy.allowCash,
            allowSplitPayment: basePolicy.allowSplitPayment && tenantCaps.allowSplitPayment,
            showOrderNumberCaption: basePolicy.showOrderNumberCaption,
          );
    unawaited(
      ChoosePaymentMethodModal.show(
        context: innerContext,
        orderNumber: widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>()),
        totalDueMinor: totalMinor,
        cashRoundingDeltaMinor: CashRoundingCalculator(
          widget.coordinator.moneySettings,
        ).roundingDeltaMinor(totalMinor),
        dualClock: widget.locator<DualClock>(),
        policy: effectivePolicy,
        paymentRails: tenantCaps?.enabledPaymentRails,
        accessMode: widget.coordinator.accessMode,
        onTenderSelected: (tender) {
          Navigator.of(innerContext).pop();
          widget.coordinator.setPendingCart(cartState, tender);
          innerContext.go(Routes.payment);
        },
        onOpenSplitPayment: () {
          Navigator.of(innerContext).pop();
          widget.coordinator.setPendingCart(cartState, TenderType.edcCard, isSplit: true);
          innerContext.go(Routes.payment);
        },
      ),
    );
  }
}

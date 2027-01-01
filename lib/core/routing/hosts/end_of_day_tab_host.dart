import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/boot_recovery_helper.dart';
import 'package:pos/core/routing/hosts/end_of_day_approval_helper.dart';
import 'package:pos/core/routing/hosts/split_payment_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_amount_entry_form.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_closing.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/end_of_day_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class EndOfDayTabHost extends StatefulWidget {
  const EndOfDayTabHost({
    required this.locator,
    required this.coordinator,
    required this.shift,
    required this.openExceptionCount,
    required this.onExceptionsChanged,
    super.key,
  });

  final GetIt locator;
  final AppRouteCoordinator coordinator;
  final ShiftSession shift;
  final int openExceptionCount;
  final VoidCallback onExceptionsChanged;

  @override
  State<EndOfDayTabHost> createState() => _EndOfDayTabHostState();
}

class _EndOfDayTabHostState extends State<EndOfDayTabHost> {
  late final EndOfDayBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = EndOfDayBloc(
      walRepository: widget.locator<WalRepositoryPort>(),
      reversals: widget.locator<OrderReversalPort>(),
      edcDriver: widget.locator<EdcDriverPort>(),
      paymentGateway: widget.locator<PaymentGatewayPort>(),
      clock: widget.locator<DualClock>(),
      shift: widget.shift,
    )..add(const EndOfDayLoadRequested());
  }

  @override
  void dispose() {
    unawaited(_bloc.close());
    super.dispose();
  }

  Future<void> _countCash() async {
    final copy = context.strings.supervisor;
    final counted = await PosModalSheet.show<int>(
      context: context,
      title: copy.countedCash,
      maxWidth: 480,
      child: PosAmountEntryForm(
        initialAmountMinor: _bloc.state.countedCash?.minor,
        fieldKey: const ValueKey<String>('eod-counted-cash-input'),
        applyKey: const ValueKey<String>('eod-counted-cash-apply'),
        labelText: copy.countedCash,
        invalidMessage: copy.countedCashInvalid,
        applyLabel: copy.saveCount,
      ),
    );
    if (counted != null && !_bloc.isClosed) {
      _bloc.add(EndOfDayCashCounted(counted));
    }
  }

  Future<void> _checkPayments() async {
    await closeOpenSplitPayments(widget.locator);
    if (!mounted) {
      return;
    }
    await showBootRecoveryIfNeeded(context, widget.locator, terminalId: widget.shift.terminalId);
    if (!mounted || _bloc.isClosed) {
      return;
    }
    widget.onExceptionsChanged();
    _bloc.add(const EndOfDayLoadRequested());
  }

  Future<void> _settle(EndOfDayClosing closing) async {
    if (!closing.needsApproval) {
      _bloc.add(EndOfDayCloseRequested(openExceptionCount: widget.openExceptionCount));
      return;
    }
    final approval = await requestEndOfDayApproval(
      context,
      widget.locator,
      terminalId: widget.shift.terminalId,
    );
    if (approval != null && !_bloc.isClosed) {
      _bloc.add(
        EndOfDayCloseRequested(
          openExceptionCount: widget.openExceptionCount,
          reasonCode: approval.reasonCode,
          supervisorId: approval.supervisorId,
        ),
      );
    }
  }

  void _leaveClosedShift(BuildContext context) {
    widget.coordinator
      ..activeShift = null
      ..activeOperator = null
      ..totalSalesMinor = 0
      ..recordedHistory.clear();
    context.go(Routes.boot);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EndOfDayBloc, EndOfDayState>(
      bloc: _bloc,
      listenWhen: (previous, current) => current.status == EndOfDayStatus.closed,
      listener: (context, _) => _leaveClosedShift(context),
      builder: (context, state) {
        final totals = state.totals;
        if (state.status == EndOfDayStatus.loadFailed) {
          return Center(
            child: PosPrimaryButton(
              label: context.strings.supervisor.checkTotalsAgain,
              isExpanded: false,
              onPressed: () => _bloc.add(const EndOfDayLoadRequested()),
            ),
          );
        }
        if (totals == null || state.status == EndOfDayStatus.loading) {
          return Center(
            child: PosAnimatedIcon(
              LucideIcons.loaderCircle,
              size: PosIconSize.xxl,
              color: PosColors.primary,
              loop: true,
            ),
          );
        }
        return EndOfDayReconciliationView(
          batchNumber: widget.shift.batchNumber,
          totals: totals,
          countedCash: state.countedCash,
          openExceptionCount: widget.openExceptionCount,
          isClosing:
              state.status == EndOfDayStatus.closing || state.status == EndOfDayStatus.closed,
          hasCloseFailed: state.status == EndOfDayStatus.closeFailed,
          onCountCash: () => unawaited(_countCash()),
          onCheckTotalsAgain: () => _bloc.add(const EndOfDayLoadRequested()),
          onCheckPayments: () => unawaited(_checkPayments()),
          onSettleBatch: (closing) => unawaited(_settle(closing)),
        );
      },
    );
  }
}

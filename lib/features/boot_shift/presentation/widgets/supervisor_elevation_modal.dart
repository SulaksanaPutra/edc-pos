import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/core/utils/digit_entry.dart';
import 'package:pos/domain/financial/money_formatter.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_details_step.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_pin_step.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';

class SupervisorElevationModal extends StatefulWidget {
  const SupervisorElevationModal({
    required this.title,
    required this.actionSummary,
    required this.onScanSupervisorOverrideQr,
    super.key,
    this.terminalId,
    this.onAuthorized,
  });

  final String title;
  final String actionSummary;
  final VoidCallback onScanSupervisorOverrideQr;
  final String? terminalId;
  final VoidCallback? onAuthorized;

  @override
  State<SupervisorElevationModal> createState() => _SupervisorElevationModalState();
}

enum _ElevationStep { details, pin }

class _SupervisorElevationModalState extends State<SupervisorElevationModal> {
  static const int _maxRefundDigits = 10;

  final TextEditingController _refundController = TextEditingController();
  String _rawRefundDigits = '';
  bool _hasDetailsStep = true;
  final ValueNotifier<_ElevationStep> _step = ValueNotifier<_ElevationStep>(_ElevationStep.details);

  @override
  void initState() {
    super.initState();
    final initialState = context.read<SupervisorElevationBloc>().state;
    _hasDetailsStep =
        initialState.allowedReasonCodes.isNotEmpty ||
        initialState.refundBounds != null ||
        initialState.requiresVelocityReauth;
    _step.value = _hasDetailsStep ? _ElevationStep.details : _ElevationStep.pin;

    final initialAmount = initialState.refundAmountMinor;
    if (initialAmount != null && initialAmount >= 0) {
      _rawRefundDigits = initialAmount.toString();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRefundController();
  }

  void _syncRefundController() {
    final amount = int.tryParse(_rawRefundDigits);
    final formatted = amount == null
        ? ''
        : MoneyFormatter.formatNumber(amount, context.storeMoney.currency);
    _refundController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _appendRefundDigits(SupervisorElevationBloc bloc, String digits) {
    final normalized = DigitEntry.append(
      current: _rawRefundDigits,
      digits: digits,
      maxDigits: _maxRefundDigits,
    );
    if (normalized == null) {
      return;
    }
    _rawRefundDigits = normalized;
    _syncRefundController();
    bloc.add(SupervisorElevationRefundAmountChanged(int.tryParse(_rawRefundDigits) ?? 0));
  }

  void _backspaceRefund(SupervisorElevationBloc bloc) {
    if (_rawRefundDigits.isEmpty) {
      return;
    }
    _rawRefundDigits = _rawRefundDigits.substring(0, _rawRefundDigits.length - 1);
    _syncRefundController();
    bloc.add(SupervisorElevationRefundAmountChanged(int.tryParse(_rawRefundDigits) ?? 0));
  }

  @override
  void dispose() {
    _step.dispose();
    _refundController.dispose();
    super.dispose();
  }

  void _handleAuthorize(SupervisorElevationBloc bloc) {
    bloc.add(const SupervisorElevationSubmitted());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PinLockoutBloc, PinLockoutState>(
      builder: (context, lockoutState) {
        return BlocConsumer<SupervisorElevationBloc, SupervisorElevationState>(
          listenWhen: (previous, current) =>
              previous.authorizedResult == null && current.authorizedResult != null,
          listener: (context, state) {
            widget.onAuthorized?.call();
          },
          builder: (context, state) {
            final bloc = context.read<SupervisorElevationBloc>();

            return PosModalSheet(
              title: widget.title,
              maxWidth: 520,
              child: ValueListenableBuilder<_ElevationStep>(
                valueListenable: _step,
                builder: (context, step, _) {
                  final stepChild = lockoutState.isKeypadLocked
                      ? TerminalLockoutCard(
                          key: const ValueKey<String>('elevation-step-lockout'),
                          state: lockoutState,
                          terminalId: widget.terminalId,
                          onScanSupervisorOverrideQr: widget.onScanSupervisorOverrideQr,
                        )
                      : step == _ElevationStep.details
                      ? KeyedSubtree(
                          key: const ValueKey<String>('elevation-step-details'),
                          child: SupervisorDetailsStep(
                            bloc: bloc,
                            state: state,
                            refundController: _refundController,
                            onRefundDigits: (d) => _appendRefundDigits(bloc, d),
                            onRefundBackspace: () => _backspaceRefund(bloc),
                            onContinue: () => _step.value = _ElevationStep.pin,
                          ),
                        )
                      : KeyedSubtree(
                          key: const ValueKey<String>('elevation-step-pin'),
                          child: SupervisorPinStep(
                            bloc: bloc,
                            lockoutState: lockoutState,
                            state: state,
                            hasDetailsStep: _hasDetailsStep,
                            onBack: () => _step.value = _ElevationStep.details,
                            onAuthorize: () => _handleAuthorize(bloc),
                          ),
                        );

                  return PosSmoothStepSwitcher(child: stepChild);
                },
              ),
            );
          },
        );
      },
    );
  }
}

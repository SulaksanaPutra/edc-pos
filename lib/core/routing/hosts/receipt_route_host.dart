import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_bloc.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';
import 'package:pos/ports/digital_receipt_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class ReceiptRouteHost extends StatefulWidget {
  const ReceiptRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<ReceiptRouteHost> createState() => _ReceiptRouteHostState();
}

class _ReceiptRouteHostState extends State<ReceiptRouteHost> {
  late final ReceiptHostBloc _receiptBloc;

  @override
  void initState() {
    super.initState();
    _receiptBloc = ReceiptHostBloc();
    unawaited(_printReceipt(silentOnError: true));
  }

  @override
  void dispose() {
    unawaited(_receiptBloc.close());
    super.dispose();
  }

  Future<void> _printReceipt({bool silentOnError = false}) async {
    final printer = widget.locator<ReceiptPrinterPort>();
    final config =
        widget.coordinator.terminalConfig ??
        await widget.locator<WalRepositoryPort>().getTerminalConfig();
    final orderId =
        widget.coordinator.lastOrderId ??
        widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>());
    final totalMinor = widget.coordinator.lastPaidAmountMinor ?? 0;
    final railLabel = widget.coordinator.lastRailLabel ?? 'Cash';
    final lineWidth = widget.locator.isRegistered<HardwareProfile>()
        ? widget.locator<HardwareProfile>().receiptWidthChars
        : null;
    final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
      orderId: orderId,
      totalMinor: totalMinor,
      railLabel: railLabel,
      printCountBeforeIncrement: _receiptBloc.state.printCount,
      terminalConfig: config,
      order: widget.coordinator.lastOrder,
      items: widget.coordinator.lastOrderItems,
      booking: widget.coordinator.lastBooking,
      maskedPan: widget.coordinator.lastMaskedPan,
      approvalCode: widget.coordinator.lastApprovalCode,
      depositPaidMinor: widget.coordinator.lastDepositPaidMinor,
      lineWidth: lineWidth,
    );
    final status = await printer.printReceipt(
      ReceiptPrintRequest(
        orderId: orderId,
        receiptNumber: '#$orderId',
        contentLines: lines,
        printCount: _receiptBloc.state.printCount,
      ),
    );
    if (!mounted || _receiptBloc.isClosed) {
      return;
    }
    if (status == PrinterStatus.paperOk) {
      _receiptBloc.add(const ReceiptPrintSucceeded());
      return;
    }
    _receiptBloc.add(ReceiptPrintFaulted(status));
    if (!silentOnError) {
      PosToast.show(context, message: 'Printer fault: ${status.name}', tone: PosToastTone.warning);
    }
  }

  Future<void> _sendDigitalReceipt(String channelLabel) async {
    final channel = DigitalReceiptChannel.fromLabel(channelLabel);
    if (channel == null || !widget.locator.isRegistered<DigitalReceiptPort>()) {
      return;
    }
    final orderId =
        widget.coordinator.lastOrderId ??
        widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>());
    final totalMinor = widget.coordinator.lastPaidAmountMinor ?? 0;
    final railLabel = widget.coordinator.lastRailLabel ?? 'Cash';
    final port = widget.locator<DigitalReceiptPort>();

    final sent = await PosModalSheet.show<DigitalReceiptSent>(
      context: context,
      title: 'Send via ${channel.label}',
      maxWidth: 440,
      child: _DigitalReceiptModalContent(
        channel: channel,
        orderId: orderId,
        amountMinor: totalMinor,
        railLabel: railLabel,
        port: port,
      ),
    );
    if (sent == null || !mounted) {
      return;
    }
    PosToast.show(
      context,
      message: 'Receipt sent to ${sent.destination} via ${sent.channel.label}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReceiptHostBloc>.value(
      value: _receiptBloc,
      child: BlocBuilder<ReceiptHostBloc, ReceiptHostState>(
        builder: (context, state) {
          return Scaffold(
            backgroundColor: PosColors.surface,
            body: SafeArea(
              child: ReceiptConfirmedScreen(
                orderId:
                    widget.coordinator.lastOrderId ??
                    widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>()),
                amountMinor: widget.coordinator.lastPaidAmountMinor ?? 0,
                railLabel: widget.coordinator.lastRailLabel ?? 'Cash',
                printCount: state.printCount,
                isSelfCheckout: widget.coordinator.accessMode.isSelfCheckout,
                onPrintReceipt: () => unawaited(_printReceipt()),
                onSendDigitalReceipt: widget.locator.isRegistered<DigitalReceiptPort>()
                    ? (channel) => unawaited(_sendDigitalReceipt(channel))
                    : null,
                onStartNewSale: () {
                  final session = widget.coordinator.activeSelfCheckoutSession;
                  if (widget.coordinator.accessMode.isSelfCheckout &&
                      session != null &&
                      widget.locator.isRegistered<SelfCheckoutSessionPort>()) {
                    unawaited(
                      widget.locator<SelfCheckoutSessionPort>().completeSession(
                        sessionId: session.sessionId,
                        orderId: widget.coordinator.lastOrderId,
                      ),
                    );
                    widget.coordinator.activeSelfCheckoutSession = null;
                  }
                  context.go(Routes.register);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DigitalReceiptModalContent extends StatefulWidget {
  const _DigitalReceiptModalContent({
    required this.channel,
    required this.orderId,
    required this.amountMinor,
    required this.railLabel,
    required this.port,
  });

  final DigitalReceiptChannel channel;
  final String orderId;
  final int amountMinor;
  final String railLabel;
  final DigitalReceiptPort port;

  @override
  State<_DigitalReceiptModalContent> createState() => _DigitalReceiptModalContentState();
}

class _DigitalReceiptModalContentState extends State<_DigitalReceiptModalContent> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isSending = false;
  String? _errorMessage;

  bool get _isPhoneChannel =>
      widget.channel == DigitalReceiptChannel.whatsapp ||
      widget.channel == DigitalReceiptChannel.sms;

  @override
  void initState() {
    super.initState();
    if (!_isPhoneChannel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _appendKey(String key) {
    final current = _controller.text;
    if (key == '+' && current.isNotEmpty) {
      return;
    }
    if (current.length >= 16) {
      return;
    }
    final next = '$current$key';
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  void _backspace() {
    final current = _controller.text;
    if (current.isEmpty) {
      return;
    }
    final next = current.substring(0, current.length - 1);
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _submit() async {
    if (_isSending) {
      return;
    }
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    final result = await widget.port.sendReceipt(
      orderId: widget.orderId,
      amountMinor: Money(widget.amountMinor),
      channel: widget.channel,
      destination: _controller.text,
      railLabel: widget.railLabel,
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pop(value);
      case Err(:final error):
        setState(() {
          _isSending = false;
          _errorMessage = error.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardType = switch (widget.channel) {
      DigitalReceiptChannel.email => TextInputType.emailAddress,
      DigitalReceiptChannel.whatsapp || DigitalReceiptChannel.sms => TextInputType.none,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PosTextField(
          key: const ValueKey<String>('digital-receipt-destination-input'),
          controller: _controller,
          focusNode: _focusNode,
          labelText: widget.channel.recipientLabel,
          hintText: widget.channel.recipientHint,
          keyboardType: keyboardType,
          readOnly: _isPhoneChannel,
          autofocus: !_isPhoneChannel,
          showCursor: true,
          enabled: !_isSending,
          textInputAction: TextInputAction.send,
          errorText: _errorMessage,
          onSubmitted: (_) => unawaited(_submit()),
        ),
        if (_isPhoneChannel) ...<Widget>[
          const SizedBox(height: Spacing.md),
          PosNumericKeypad(
            mode: KeypadMode.phoneGrid,
            spacing: Spacing.sm,
            enabled: !_isSending,
            onDigitPressed: _appendKey,
            onBackspace: _backspace,
          ),
        ],
        const SizedBox(height: Spacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PosSecondaryButton(
                label: 'Cancel',
                onPressed: _isSending ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: PosPrimaryButton(
                key: const ValueKey<String>('digital-receipt-send-btn'),
                label: _isSending ? 'Sending...' : 'Send Receipt',
                isEnabled: !_isSending,
                onPressed: _isSending ? null : () => unawaited(_submit()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

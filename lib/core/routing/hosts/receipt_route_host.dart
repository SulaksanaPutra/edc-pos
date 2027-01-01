import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/printer_status_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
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
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_bloc.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_bloc.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_card.dart';
import 'package:pos/ports/digital_receipt_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/reseller_booking_port.dart';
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
  ResellerBookingBloc? _resellerBookingBloc;

  @override
  void initState() {
    super.initState();
    _receiptBloc = ReceiptHostBloc();
    final order = widget.coordinator.lastOrder;
    if (order?.resellerBooking != null && widget.locator.isRegistered<ResellerBookingPort>()) {
      _resellerBookingBloc = ResellerBookingBloc(
        bookingPort: widget.locator<ResellerBookingPort>(),
        orderId: order!.id,
      )..add(const ResellerBookingCreationRequested());
      return;
    }
    unawaited(_printReceipt(silentOnError: true));
  }

  @override
  void dispose() {
    unawaited(_receiptBloc.close());
    unawaited(_resellerBookingBloc?.close());
    super.dispose();
  }

  void _onResellerBookingCreated(ResellerBookingState state) {
    widget.coordinator.lastBooking = state.booking;
    unawaited(_printReceipt(silentOnError: true));
  }

  Future<void> _printReceipt({bool silentOnError = false}) async {
    final printer = widget.locator<ReceiptPrinterPort>();
    final config =
        widget.coordinator.terminalConfig ??
        await widget.locator<WalRepositoryPort>().getTerminalConfig();
    final orderId =
        widget.coordinator.lastOrderId ??
        widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>());
    final currency = widget.coordinator.moneySettings.currency;
    final strings = PosStrings.forLanguage(widget.coordinator.language);
    final lineWidth = widget.locator.isRegistered<HardwareProfile>()
        ? widget.locator<HardwareProfile>().receiptWidthChars
        : null;
    final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
      orderId: orderId,
      totalMinor: Money(widget.coordinator.lastPaidAmountMinor ?? 0, currency),
      railLabel: strings.common.paymentMethod(
        widget.coordinator.lastPaymentMethod ?? PaymentMethodKind.cash,
      ),
      strings: strings.receipt,
      printCountBeforeIncrement: _receiptBloc.state.printCount,
      terminalConfig: config,
      order: widget.coordinator.lastOrder,
      items: widget.coordinator.lastOrderItems,
      payments: <ReceiptPayment>[
        for (final leg in widget.coordinator.lastSplitLegs)
          (label: strings.common.tender(leg.tenderType), amount: leg.amountMinor),
      ],
      booking: widget.coordinator.lastBooking,
      maskedPan: widget.coordinator.lastMaskedPan,
      approvalCode: widget.coordinator.lastApprovalCode,
      depositPaidMinor: Money(widget.coordinator.lastDepositPaidMinor, currency),
      cashTenderedMinor: switch (widget.coordinator.lastCashTenderedMinor) {
        final tendered? => Money(tendered, currency),
        null => null,
      },
      lineWidth: lineWidth,
    );
    final status = await printer.printReceipt(
      ReceiptPrintRequest(
        orderId: orderId,
        receiptNumber: '#$orderId',
        contentLines: lines,
        printCount: _receiptBloc.state.printCount,
        duplicateLabel: strings.receipt.printDuplicate,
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
      PosToast.show(
        context,
        message: context.strings.receipt.printerFault(
          context.strings.receipt.printerStatus(status),
        ),
        tone: PosToastTone.warning,
      );
    }
  }

  Future<void> _sendDigitalReceipt(DigitalReceiptChannel channel) async {
    if (!widget.locator.isRegistered<DigitalReceiptPort>()) {
      return;
    }
    final orderId =
        widget.coordinator.lastOrderId ??
        widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>());
    final totalMinor = widget.coordinator.lastPaidAmountMinor ?? 0;
    final railLabel = (widget.coordinator.lastPaymentMethod ?? PaymentMethodKind.cash).wireValue;
    final port = widget.locator<DigitalReceiptPort>();

    final sent = await PosModalSheet.show<DigitalReceiptSent>(
      context: context,
      title: context.strings.receipt.sendVia(channel.label),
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
      message: context.strings.receipt.sentTo(sent.destination, sent.channel.label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resellerBookingBloc = _resellerBookingBloc;
    final resellerBooking = widget.coordinator.lastOrder?.resellerBooking;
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
                changeDueMinor: widget.coordinator.lastChangeDueMinor,
                printCount: state.printCount,
                details: resellerBookingBloc == null || resellerBooking == null
                    ? null
                    : _ResellerBookingDetails(
                        bloc: resellerBookingBloc,
                        request: resellerBooking,
                        onCreated: _onResellerBookingCreated,
                      ),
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
                  widget.coordinator.endGuestLanguage();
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

class _ResellerBookingDetails extends StatelessWidget {
  const _ResellerBookingDetails({
    required this.bloc,
    required this.request,
    required this.onCreated,
  });

  final ResellerBookingBloc bloc;
  final ResellerBookingRequest request;
  final ValueChanged<ResellerBookingState> onCreated;

  @override
  Widget build(BuildContext context) => BlocConsumer<ResellerBookingBloc, ResellerBookingState>(
    bloc: bloc,
    listenWhen: (previous, current) => previous.booking == null && current.booking != null,
    listener: (_, state) => onCreated(state),
    builder: (_, state) => ResellerBookingCard(
      guestName: request.guestName,
      scheduledTimeLabel: request.scheduledTimeLabel,
      state: state,
      onRetry: () => bloc.add(const ResellerBookingCreationRequested()),
    ),
  );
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
  Notice? _errorMessage;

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
      amountMinor: Money(widget.amountMinor, context.storeMoney.currency),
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
          _errorMessage = Notice.fromError(error);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.receipt;
    final errorMessage = _errorMessage;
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
          labelText: switch (widget.channel) {
            DigitalReceiptChannel.whatsapp => strings.whatsappNumber,
            DigitalReceiptChannel.sms => strings.mobileNumber,
            DigitalReceiptChannel.email => strings.emailAddress,
          },
          hintText: _isPhoneChannel ? strings.phoneHint : strings.emailHint,
          keyboardType: keyboardType,
          readOnly: _isPhoneChannel,
          autofocus: !_isPhoneChannel,
          showCursor: true,
          enabled: !_isSending,
          textInputAction: TextInputAction.send,
          errorText: errorMessage == null ? null : context.strings.notices.text(errorMessage),
          onSubmitted: (_) => unawaited(_submit()),
        ),
        if (_isPhoneChannel) ...<Widget>[
          SizedBox(height: Spacing.md),
          PosNumericKeypad(
            mode: KeypadMode.phoneGrid,
            spacing: Spacing.sm,
            enabled: !_isSending,
            onDigitPressed: _appendKey,
            onBackspace: _backspace,
          ),
        ],
        SizedBox(height: Spacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PosSecondaryButton(
                label: context.strings.common.cancel,
                onPressed: _isSending ? null : () => Navigator.of(context).pop(),
              ),
            ),
            SizedBox(width: Spacing.md),
            Expanded(
              child: PosPrimaryButton(
                key: const ValueKey<String>('digital-receipt-send-btn'),
                label: _isSending ? strings.sending : strings.sendReceipt,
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

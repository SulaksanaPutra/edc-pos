import 'dart:async';

import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Connection readiness state for the paired EDC terminal.
enum EdcConnectionState { unknown, ready, reconnecting, disconnected }

/// Events handled by [PeripheralHealthBloc].
sealed class PeripheralHealthEvent extends Equatable {
  const PeripheralHealthEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Begins listening to peripheral streams and executes an initial probe.
final class PeripheralHealthStarted extends PeripheralHealthEvent {
  const PeripheralHealthStarted();
}

/// Executes an on-demand quick-check ping against EDC and receipt printer.
final class PeripheralQuickCheckRequested extends PeripheralHealthEvent {
  const PeripheralQuickCheckRequested();
}

final class _EdcHealthUpdated extends PeripheralHealthEvent {
  const _EdcHealthUpdated({required this.connectionState, required this.message});

  final EdcConnectionState connectionState;
  final String message;

  @override
  List<Object?> get props => <Object?>[connectionState, message];
}

final class _PrinterHealthUpdated extends PeripheralHealthEvent {
  const _PrinterHealthUpdated({required this.status});

  final PrinterStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}

/// Immutable live peripheral health state.
@immutable
class PeripheralHealthState extends Equatable {
  const PeripheralHealthState({
    this.edcState = EdcConnectionState.unknown,
    this.edcMessage = 'Pending check',
    this.printerStatus = PrinterStatus.paperOk,
    this.isChecking = false,
    this.lastQuickCheckPassed,
  });

  final EdcConnectionState edcState;
  final String edcMessage;
  final PrinterStatus printerStatus;
  final bool isChecking;
  final bool? lastQuickCheckPassed;

  bool get isEdcReady => edcState == EdcConnectionState.ready;
  bool get isPrinterReady => printerStatus == PrinterStatus.paperOk;
  bool get hasPrinterFault => printerStatus != PrinterStatus.paperOk;
  bool get allPeripheralsReady => isEdcReady && isPrinterReady;

  String get printerFaultLabel => switch (printerStatus) {
    PrinterStatus.paperOk => 'Paper OK',
    PrinterStatus.paperOut => 'Paper Out',
    PrinterStatus.lidOpen => 'Lid Open',
    PrinterStatus.lowBattery => 'Low Battery',
    PrinterStatus.bluetoothTimeout => 'Bluetooth Timeout',
  };

  PeripheralHealthState copyWith({
    EdcConnectionState? edcState,
    String? edcMessage,
    PrinterStatus? printerStatus,
    bool? isChecking,
    bool? lastQuickCheckPassed,
  }) {
    return PeripheralHealthState(
      edcState: edcState ?? this.edcState,
      edcMessage: edcMessage ?? this.edcMessage,
      printerStatus: printerStatus ?? this.printerStatus,
      isChecking: isChecking ?? this.isChecking,
      lastQuickCheckPassed: lastQuickCheckPassed ?? this.lastQuickCheckPassed,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    edcState,
    edcMessage,
    printerStatus,
    isChecking,
    lastQuickCheckPassed,
  ];
}

/// Streams live EDC and receipt printer readiness/fault states and executes
/// quick-check pings without exposing raw Bluetooth MAC addresses or keys.
class PeripheralHealthBloc extends Bloc<PeripheralHealthEvent, PeripheralHealthState> {
  PeripheralHealthBloc({
    required EdcDriverPort edcDriver,
    required ReceiptPrinterPort receiptPrinter,
    Stream<EdcConnectionState>? edcStatusStream,
    Stream<PrinterStatus>? printerStatusStream,
  }) : _edcDriver = edcDriver,
       _receiptPrinter = receiptPrinter,
       _edcStatusStream = edcStatusStream,
       _printerStatusStream = printerStatusStream,
       super(const PeripheralHealthState()) {
    on<PeripheralHealthStarted>(_onStarted);
    on<PeripheralQuickCheckRequested>(_onQuickCheckRequested);
    on<_EdcHealthUpdated>(_onEdcHealthUpdated);
    on<_PrinterHealthUpdated>(_onPrinterHealthUpdated);
  }

  static final RegExp _macColonRx = RegExp(r'\b[0-9A-Fa-f]{2}(?::[0-9A-Fa-f]{2}){5}\b');
  static final RegExp _macDashRx = RegExp(r'\b[0-9A-Fa-f]{2}(?:-[0-9A-Fa-f]{2}){5}\b');
  static final RegExp _keyMaterialRx = RegExp(
    r'''\b(key|secret|token|hmac|psk)\b(["'\s:=]+)[A-Za-z0-9+/=_-]{8,}''',
    caseSensitive: false,
  );

  final EdcDriverPort _edcDriver;
  final ReceiptPrinterPort _receiptPrinter;
  final Stream<EdcConnectionState>? _edcStatusStream;
  final Stream<PrinterStatus>? _printerStatusStream;

  StreamSubscription<EdcConnectionState>? _edcSubscription;
  StreamSubscription<PrinterStatus>? _printerSubscription;

  Future<void> _onStarted(
    PeripheralHealthStarted event,
    Emitter<PeripheralHealthState> emit,
  ) async {
    await _edcSubscription?.cancel();
    await _printerSubscription?.cancel();

    final edcStream = _edcStatusStream;
    if (edcStream != null) {
      _edcSubscription = edcStream.listen((EdcConnectionState status) {
        add(_EdcHealthUpdated(connectionState: status, message: _edcLabelFor(status)));
      });
    }

    final printerStream = _printerStatusStream;
    if (printerStream != null) {
      _printerSubscription = printerStream.listen((PrinterStatus status) {
        add(_PrinterHealthUpdated(status: status));
      });
    }

    await _runQuickCheck(emit);
  }

  Future<void> _onQuickCheckRequested(
    PeripheralQuickCheckRequested event,
    Emitter<PeripheralHealthState> emit,
  ) async {
    await _runQuickCheck(emit);
  }

  void _onEdcHealthUpdated(_EdcHealthUpdated event, Emitter<PeripheralHealthState> emit) {
    emit(
      state.copyWith(
        edcState: event.connectionState,
        edcMessage: sanitizePeripheralMessage(event.message),
      ),
    );
  }

  void _onPrinterHealthUpdated(_PrinterHealthUpdated event, Emitter<PeripheralHealthState> emit) {
    emit(state.copyWith(printerStatus: event.status));
  }

  Future<void> _runQuickCheck(Emitter<PeripheralHealthState> emit) async {
    emit(state.copyWith(isChecking: true));

    var edcState = EdcConnectionState.disconnected;
    var edcMessage = 'EDC disconnected';
    try {
      final connected = await _edcDriver.checkConnection();
      edcState = connected ? EdcConnectionState.ready : EdcConnectionState.disconnected;
      edcMessage = _edcLabelFor(edcState);
    } on Object catch (error) {
      edcState = EdcConnectionState.disconnected;
      edcMessage = sanitizePeripheralMessage('EDC check failed: $error');
    }

    var printerStatus = PrinterStatus.bluetoothTimeout;
    try {
      printerStatus = await _receiptPrinter.getStatus();
    } on Object {
      printerStatus = PrinterStatus.bluetoothTimeout;
    }

    final passed = edcState == EdcConnectionState.ready && printerStatus == PrinterStatus.paperOk;
    emit(
      PeripheralHealthState(
        edcState: edcState,
        edcMessage: sanitizePeripheralMessage(edcMessage),
        printerStatus: printerStatus,
        lastQuickCheckPassed: passed,
      ),
    );
  }

  static String _edcLabelFor(EdcConnectionState state) => switch (state) {
    EdcConnectionState.unknown => 'Pending check',
    EdcConnectionState.ready => 'EDC ready',
    EdcConnectionState.reconnecting => 'EDC reconnecting',
    EdcConnectionState.disconnected => 'EDC disconnected',
  };

  /// Redacts PANs, Bluetooth MAC addresses, and key material from messages.
  static String sanitizePeripheralMessage(String raw) {
    var output = PanMasker.sanitize(raw);
    output = output.replaceAll(_macColonRx, '[REDACTED_MAC]');
    output = output.replaceAll(_macDashRx, '[REDACTED_MAC]');
    output = output.replaceAllMapped(
      _keyMaterialRx,
      (Match match) => '${match.group(1) ?? 'key'}${match.group(2) ?? '='}[REDACTED_KEY]',
    );
    return output;
  }

  @override
  Future<void> close() async {
    await _edcSubscription?.cancel();
    await _printerSubscription?.cancel();
    return super.close();
  }
}

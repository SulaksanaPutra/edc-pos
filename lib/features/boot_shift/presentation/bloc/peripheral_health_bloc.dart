import 'dart:async';

import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/peripheral_health_event.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/peripheral_health_state.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:aegistill_mpos/features/boot_shift/presentation/bloc/peripheral_health_event.dart';
export 'package:aegistill_mpos/features/boot_shift/presentation/bloc/peripheral_health_state.dart';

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
    on<PeripheralEdcHealthUpdated>(_onEdcHealthUpdated);
    on<PeripheralPrinterHealthUpdated>(_onPrinterHealthUpdated);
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
      _edcSubscription = edcStream.listen(
        (EdcConnectionState status) {
          if (!isClosed) {
            add(PeripheralEdcHealthUpdated(connectionState: status, message: _edcLabelFor(status)));
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!isClosed) {
            add(
              const PeripheralEdcHealthUpdated(
                connectionState: EdcConnectionState.disconnected,
                message: 'EDC stream interrupted',
              ),
            );
          }
        },
      );
    }

    final printerStream = _printerStatusStream;
    if (printerStream != null) {
      _printerSubscription = printerStream.listen(
        (PrinterStatus status) {
          if (!isClosed) {
            add(PeripheralPrinterHealthUpdated(status: status));
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!isClosed) {
            add(const PeripheralPrinterHealthUpdated(status: PrinterStatus.bluetoothTimeout));
          }
        },
      );
    }

    await _runQuickCheck(emit);
  }

  Future<void> _onQuickCheckRequested(
    PeripheralQuickCheckRequested event,
    Emitter<PeripheralHealthState> emit,
  ) async {
    await _runQuickCheck(emit);
  }

  void _onEdcHealthUpdated(PeripheralEdcHealthUpdated event, Emitter<PeripheralHealthState> emit) {
    emit(
      state.copyWith(
        edcState: event.connectionState,
        edcMessage: sanitizePeripheralMessage(event.message),
      ),
    );
  }

  void _onPrinterHealthUpdated(
    PeripheralPrinterHealthUpdated event,
    Emitter<PeripheralHealthState> emit,
  ) {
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
    if (isClosed) return;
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

import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Connection readiness state for the paired EDC terminal.
enum EdcConnectionState { unknown, ready, reconnecting, disconnected }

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

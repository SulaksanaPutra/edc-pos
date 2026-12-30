import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/ports/receipt_printer_port.dart';

enum EdcConnectionState { unknown, ready, reconnecting, disconnected }

@immutable
final class PeripheralHealthState extends Equatable {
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
    bool clearLastQuickCheckPassed = false,
  }) {
    return PeripheralHealthState(
      edcState: edcState ?? this.edcState,
      edcMessage: edcMessage ?? this.edcMessage,
      printerStatus: printerStatus ?? this.printerStatus,
      isChecking: isChecking ?? this.isChecking,
      lastQuickCheckPassed: clearLastQuickCheckPassed
          ? null
          : (lastQuickCheckPassed ?? this.lastQuickCheckPassed),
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

import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:equatable/equatable.dart';

class ShiftSession extends Equatable {
  const ShiftSession({
    required this.id,
    required this.terminalId,
    required this.batchNumber,
    required this.batchStatus,
    required this.ownerOperatorId,
    required this.activeOperatorId,
    required this.openingFloatMinor,
    required this.status,
    required this.openedAtServerMs,
    required this.openedAtMonotonicMs,
    this.closedAtServerMs,
  });

  factory ShiftSession.fromJson(Map<String, Object?> json) {
    return ShiftSession(
      id: _req<String>(json, 'id'),
      terminalId: _req<String>(json, 'terminalId'),
      batchNumber: _req<int>(json, 'batchNumber'),
      batchStatus: BatchStatus.fromWireValue(_req<String>(json, 'batchStatus')),
      ownerOperatorId: _req<String>(json, 'ownerOperatorId'),
      activeOperatorId: _req<String>(json, 'activeOperatorId'),
      openingFloatMinor: _req<int>(json, 'openingFloatMinor'),
      status: ShiftStatus.fromWireValue(_req<String>(json, 'status')),
      openedAtServerMs: _req<int>(json, 'openedAtServerMs'),
      openedAtMonotonicMs: _req<int>(json, 'openedAtMonotonicMs'),
      closedAtServerMs: json['closedAtServerMs'] as int?,
    );
  }

  final String id;
  final String terminalId;
  final int batchNumber;
  final BatchStatus batchStatus;
  final String ownerOperatorId;
  final String activeOperatorId;
  final int openingFloatMinor;
  final ShiftStatus status;
  final int openedAtServerMs;
  final int openedAtMonotonicMs;
  final int? closedAtServerMs;

  ShiftSession copyWith({
    String? id,
    String? terminalId,
    int? batchNumber,
    BatchStatus? batchStatus,
    String? ownerOperatorId,
    String? activeOperatorId,
    int? openingFloatMinor,
    ShiftStatus? status,
    int? openedAtServerMs,
    int? openedAtMonotonicMs,
    int? closedAtServerMs,
  }) {
    return ShiftSession(
      id: id ?? this.id,
      terminalId: terminalId ?? this.terminalId,
      batchNumber: batchNumber ?? this.batchNumber,
      batchStatus: batchStatus ?? this.batchStatus,
      ownerOperatorId: ownerOperatorId ?? this.ownerOperatorId,
      activeOperatorId: activeOperatorId ?? this.activeOperatorId,
      openingFloatMinor: openingFloatMinor ?? this.openingFloatMinor,
      status: status ?? this.status,
      openedAtServerMs: openedAtServerMs ?? this.openedAtServerMs,
      openedAtMonotonicMs: openedAtMonotonicMs ?? this.openedAtMonotonicMs,
      closedAtServerMs: closedAtServerMs ?? this.closedAtServerMs,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'terminalId': terminalId,
      'batchNumber': batchNumber,
      'batchStatus': batchStatus.wireValue,
      'ownerOperatorId': ownerOperatorId,
      'activeOperatorId': activeOperatorId,
      'openingFloatMinor': openingFloatMinor,
      'status': status.wireValue,
      'openedAtServerMs': openedAtServerMs,
      'openedAtMonotonicMs': openedAtMonotonicMs,
      'closedAtServerMs': closedAtServerMs,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      terminalId,
      batchNumber,
      batchStatus,
      ownerOperatorId,
      activeOperatorId,
      openingFloatMinor,
      status,
      openedAtServerMs,
      openedAtMonotonicMs,
      closedAtServerMs,
    ];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

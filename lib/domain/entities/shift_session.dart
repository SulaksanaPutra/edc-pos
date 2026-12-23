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

  factory ShiftSession.fromJson(Map<String, dynamic> json) {
    return ShiftSession(
      id: json['id'] as String,
      terminalId: json['terminalId'] as String,
      batchNumber: json['batchNumber'] as int,
      batchStatus: BatchStatus.fromWireValue(json['batchStatus'] as String),
      ownerOperatorId: json['ownerOperatorId'] as String,
      activeOperatorId: json['activeOperatorId'] as String,
      openingFloatMinor: json['openingFloatMinor'] as int,
      status: ShiftStatus.fromWireValue(json['status'] as String),
      openedAtServerMs: json['openedAtServerMs'] as int,
      openedAtMonotonicMs: json['openedAtMonotonicMs'] as int,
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

  Map<String, dynamic> toJson() {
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
  List<Object?> get props => <Object?>[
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

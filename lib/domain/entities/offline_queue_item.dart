import 'package:aegistill_mpos/domain/enums/offline_replay_status.dart';
import 'package:equatable/equatable.dart';

class OfflineQueueItem extends Equatable {
  const OfflineQueueItem({
    required this.id,
    required this.paymentLegId,
    required this.payloadJson,
    required this.queuedAtMonotonicMs,
    required this.ttlMs,
    required this.retryCount,
    required this.replayStatus,
    this.maskedCardHash,
    this.lastError,
  });

  factory OfflineQueueItem.fromJson(Map<String, dynamic> json) {
    return OfflineQueueItem(
      id: json['id'] as String,
      paymentLegId: json['paymentLegId'] as String,
      payloadJson: json['payloadJson'] as String,
      maskedCardHash: json['maskedCardHash'] as String?,
      queuedAtMonotonicMs: json['queuedAtMonotonicMs'] as int,
      ttlMs: json['ttlMs'] as int,
      retryCount: json['retryCount'] as int,
      replayStatus: OfflineReplayStatus.fromWireValue(json['replayStatus'] as String),
      lastError: json['lastError'] as String?,
    );
  }

  final String id;
  final String paymentLegId;
  final String payloadJson;
  final String? maskedCardHash;
  final int queuedAtMonotonicMs;
  final int ttlMs;
  final int retryCount;
  final OfflineReplayStatus replayStatus;
  final String? lastError;

  OfflineQueueItem copyWith({
    String? id,
    String? paymentLegId,
    String? payloadJson,
    String? maskedCardHash,
    int? queuedAtMonotonicMs,
    int? ttlMs,
    int? retryCount,
    OfflineReplayStatus? replayStatus,
    String? lastError,
  }) {
    return OfflineQueueItem(
      id: id ?? this.id,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      payloadJson: payloadJson ?? this.payloadJson,
      maskedCardHash: maskedCardHash ?? this.maskedCardHash,
      queuedAtMonotonicMs: queuedAtMonotonicMs ?? this.queuedAtMonotonicMs,
      ttlMs: ttlMs ?? this.ttlMs,
      retryCount: retryCount ?? this.retryCount,
      replayStatus: replayStatus ?? this.replayStatus,
      lastError: lastError ?? this.lastError,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'id': id,
      'paymentLegId': paymentLegId,
      'payloadJson': payloadJson,
      'maskedCardHash': maskedCardHash,
      'queuedAtMonotonicMs': queuedAtMonotonicMs,
      'ttlMs': ttlMs,
      'retryCount': retryCount,
      'replayStatus': replayStatus.wireValue,
      'lastError': lastError,
    };
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    paymentLegId,
    payloadJson,
    maskedCardHash,
    queuedAtMonotonicMs,
    ttlMs,
    retryCount,
    replayStatus,
    lastError,
  ];
}

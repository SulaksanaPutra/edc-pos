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

  factory OfflineQueueItem.fromJson(Map<String, Object?> json) {
    return OfflineQueueItem(
      id: _req<String>(json, 'id'),
      paymentLegId: _req<String>(json, 'paymentLegId'),
      payloadJson: _req<String>(json, 'payloadJson'),
      maskedCardHash: json['maskedCardHash'] as String?,
      queuedAtMonotonicMs: _req<int>(json, 'queuedAtMonotonicMs'),
      ttlMs: _req<int>(json, 'ttlMs'),
      retryCount: _req<int>(json, 'retryCount'),
      replayStatus: OfflineReplayStatus.fromWireValue(_req<String>(json, 'replayStatus')),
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

  Map<String, Object?> toJson() {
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
  List<Object?> get props {
    return <Object?>[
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
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

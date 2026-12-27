import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/self_checkout_session.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/ports/self_checkout_session_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:dio/dio.dart';

/// Adapter implementing [SelfCheckoutSessionPort] over Cloud BFF `/v1/self-checkout/*`
/// endpoints with a deterministic local sandbox fallback when [Dio] is absent.
final class SelfCheckoutBffAdapter implements SelfCheckoutSessionPort {
  SelfCheckoutBffAdapter({
    required WalRepositoryPort walRepository,
    required DualClock clock,
    Dio? dio,
    int sessionTtlMs = 900000,
  }) : _walRepository = walRepository,
       _clock = clock,
       _dio = dio,
       _sessionTtlMs = sessionTtlMs;

  final WalRepositoryPort _walRepository;
  final DualClock _clock;
  final Dio? _dio;
  final int _sessionTtlMs;

  int _sequence = 0;
  final Map<String, SelfCheckoutSession> _localSessions = <String, SelfCheckoutSession>{};

  SelfCheckoutApiError _parseError(
    Object? data, {
    required String fallbackCode,
    required String fallbackMessage,
  }) {
    if (data is Map<String, Object?>) {
      final code = data['errorCode'];
      final message = data['errorMessage'];
      final retryable = data['retryable'];
      final serverEpoch = data['serverEpochMs'];
      return SelfCheckoutApiError(
        errorCode: code is String && code.isNotEmpty ? code : fallbackCode,
        errorMessage: message is String && message.isNotEmpty ? message : fallbackMessage,
        retryable: retryable is bool && retryable,
        serverEpochMs: serverEpoch is int ? serverEpoch : _clock.serverSyncedMs,
      );
    }
    return SelfCheckoutApiError(
      errorCode: fallbackCode,
      errorMessage: fallbackMessage,
      retryable: true,
      serverEpochMs: _clock.serverSyncedMs,
    );
  }

  SelfCheckoutSession _parseSession(
    Map<String, Object?> json, {
    required String fallbackTerminalId,
  }) {
    final nowMono = _clock.monotonicMs;
    final nowWall = _clock.serverSyncedMs;
    return SelfCheckoutSession(
      sessionId: (json['sessionId'] as String?) ?? 'sco-${++_sequence}',
      terminalId: (json['terminalId'] as String?) ?? fallbackTerminalId,
      status: SelfCheckoutSessionStatus.fromWireValue((json['status'] as String?) ?? 'ACTIVE'),
      createdAtServerMs: (json['createdAtServerMs'] as int?) ?? nowWall,
      expiresAtMonotonicMs: nowMono + ((json['ttlMs'] as int?) ?? _sessionTtlMs),
      assistanceRequested: (json['assistanceRequested'] as bool?) ?? false,
      assistanceReason: json['assistanceReason'] as String?,
      resolvedBySupervisorId: json['resolvedBySupervisorId'] as String?,
    );
  }

  @override
  Future<SelfCheckoutResult<SelfCheckoutSession>> startSession({required String terminalId}) async {
    final dio = _dio;
    if (dio != null) {
      try {
        final response = await dio.post<Map<String, Object?>>(
          '/v1/self-checkout/sessions',
          data: <String, Object?>{'terminalId': terminalId},
        );
        final body = response.data;
        if (body != null) {
          final session = _parseSession(body, fallbackTerminalId: terminalId);
          _localSessions[session.sessionId] = session;
          return SelfCheckoutResult<SelfCheckoutSession>.ok(session);
        }
      } on DioException catch (error) {
        return SelfCheckoutResult<SelfCheckoutSession>.failure(
          _parseError(
            error.response?.data,
            fallbackCode: 'KIOSK_UNAVAILABLE',
            fallbackMessage: 'Unable to start a self-checkout session. Please ask an attendant.',
          ),
        );
      }
    }

    _sequence += 1;
    final session = SelfCheckoutSession(
      sessionId: 'sco-$terminalId-$_sequence',
      terminalId: terminalId,
      status: SelfCheckoutSessionStatus.active,
      createdAtServerMs: _clock.serverSyncedMs,
      expiresAtMonotonicMs: _clock.monotonicMs + _sessionTtlMs,
    );
    _localSessions[session.sessionId] = session;
    return SelfCheckoutResult<SelfCheckoutSession>.ok(session);
  }

  @override
  Future<SelfCheckoutResult<CatalogItem>> scanItem({
    required String sessionId,
    required String barcode,
  }) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) {
      return SelfCheckoutResult<CatalogItem>.failure(
        SelfCheckoutApiError(
          errorCode: 'INVALID_BARCODE',
          errorMessage: 'Please scan a valid item barcode.',
          retryable: true,
          serverEpochMs: _clock.serverSyncedMs,
        ),
      );
    }

    final dio = _dio;
    if (dio != null) {
      try {
        final response = await dio.post<Map<String, Object?>>(
          '/v1/self-checkout/sessions/$sessionId/scan',
          data: <String, Object?>{'barcode': trimmed},
        );
        final body = response.data;
        final itemJson = body?['item'];
        if (itemJson is Map<String, Object?>) {
          return SelfCheckoutResult<CatalogItem>.ok(
            CatalogItem(
              id: (itemJson['id'] as String?) ?? trimmed,
              sku: (itemJson['sku'] as String?) ?? trimmed,
              name: (itemJson['name'] as String?) ?? 'Item',
              category: CatalogCategory.fromWireValue((itemJson['category'] as String?) ?? 'BEV'),
              unitPriceMinor: (itemJson['unitPriceMinor'] as int?) ?? 0,
              stockCount: (itemJson['stockCount'] as int?) ?? 0,
            ),
          );
        }
      } on DioException catch (error) {
        return SelfCheckoutResult<CatalogItem>.failure(
          _parseError(
            error.response?.data,
            fallbackCode: 'ITEM_NOT_FOUND',
            fallbackMessage: 'We could not find that item. Please try again or tap Need Help.',
          ),
        );
      }
    }

    final items = await _walRepository.getActiveCatalogItems();
    final lower = trimmed.toLowerCase();
    for (final item in items) {
      if (item.sku.toLowerCase() == lower || item.id.toLowerCase() == lower) {
        return SelfCheckoutResult<CatalogItem>.ok(item);
      }
    }
    return SelfCheckoutResult<CatalogItem>.failure(
      SelfCheckoutApiError(
        errorCode: 'ITEM_NOT_FOUND',
        errorMessage: 'Item "$trimmed" was not found. Please scan again or tap Need Help.',
        retryable: true,
        serverEpochMs: _clock.serverSyncedMs,
      ),
    );
  }

  @override
  Future<SelfCheckoutResult<SelfCheckoutSession>> requestAssistance({
    required String sessionId,
    required String reason,
  }) async {
    final dio = _dio;
    if (dio != null) {
      try {
        final response = await dio.post<Map<String, Object?>>(
          '/v1/self-checkout/sessions/$sessionId/assistance',
          data: <String, Object?>{'action': 'REQUEST', 'reason': reason},
        );
        final body = response.data;
        if (body != null) {
          final updated = _parseSession(body, fallbackTerminalId: 'KIOSK-SCO-01');
          _localSessions[updated.sessionId] = updated;
          return SelfCheckoutResult<SelfCheckoutSession>.ok(updated);
        }
      } on DioException catch (error) {
        return SelfCheckoutResult<SelfCheckoutSession>.failure(
          _parseError(
            error.response?.data,
            fallbackCode: 'INVALID_SESSION',
            fallbackMessage: 'Unable to notify an attendant right now. Please wave for assistance.',
          ),
        );
      }
    }

    final existing = _localSessions[sessionId];
    if (existing == null) {
      return SelfCheckoutResult<SelfCheckoutSession>.failure(
        SelfCheckoutApiError(
          errorCode: 'INVALID_SESSION',
          errorMessage: 'Session not found.',
          retryable: false,
          serverEpochMs: _clock.serverSyncedMs,
        ),
      );
    }
    final updated = existing.copyWith(
      status: SelfCheckoutSessionStatus.assistancePending,
      assistanceRequested: true,
      assistanceReason: reason,
    );
    _localSessions[sessionId] = updated;
    return SelfCheckoutResult<SelfCheckoutSession>.ok(updated);
  }

  @override
  Future<SelfCheckoutResult<SelfCheckoutSession>> resolveAssistance({
    required String sessionId,
    required String supervisorId,
  }) async {
    final dio = _dio;
    if (dio != null) {
      try {
        final response = await dio.post<Map<String, Object?>>(
          '/v1/self-checkout/sessions/$sessionId/assistance',
          data: <String, Object?>{'action': 'RESOLVE', 'supervisorId': supervisorId},
        );
        final body = response.data;
        if (body != null) {
          final updated = _parseSession(body, fallbackTerminalId: 'KIOSK-SCO-01');
          _localSessions[updated.sessionId] = updated;
          return SelfCheckoutResult<SelfCheckoutSession>.ok(updated);
        }
      } on DioException catch (error) {
        return SelfCheckoutResult<SelfCheckoutSession>.failure(
          _parseError(
            error.response?.data,
            fallbackCode: 'INVALID_SESSION',
            fallbackMessage: 'Unable to resolve assistance request.',
          ),
        );
      }
    }

    final existing = _localSessions[sessionId];
    if (existing == null) {
      return SelfCheckoutResult<SelfCheckoutSession>.failure(
        SelfCheckoutApiError(
          errorCode: 'INVALID_SESSION',
          errorMessage: 'Session not found.',
          retryable: false,
          serverEpochMs: _clock.serverSyncedMs,
        ),
      );
    }
    final updated = existing.copyWith(
      status: SelfCheckoutSessionStatus.active,
      assistanceRequested: false,
      clearAssistanceReason: true,
      resolvedBySupervisorId: supervisorId,
    );
    _localSessions[sessionId] = updated;
    return SelfCheckoutResult<SelfCheckoutSession>.ok(updated);
  }

  @override
  Future<SelfCheckoutResult<SelfCheckoutSession>> completeSession({
    required String sessionId,
    String? orderId,
  }) async {
    final dio = _dio;
    if (dio != null) {
      try {
        final response = await dio.post<Map<String, Object?>>(
          '/v1/self-checkout/sessions/$sessionId/complete',
          data: <String, Object?>{'orderId': orderId},
        );
        final body = response.data;
        if (body != null) {
          final updated = _parseSession(body, fallbackTerminalId: 'KIOSK-SCO-01');
          _localSessions[updated.sessionId] = updated;
          return SelfCheckoutResult<SelfCheckoutSession>.ok(updated);
        }
      } on DioException catch (error) {
        return SelfCheckoutResult<SelfCheckoutSession>.failure(
          _parseError(
            error.response?.data,
            fallbackCode: 'SESSION_NOT_ACTIVE',
            fallbackMessage: 'Session is already closed.',
          ),
        );
      }
    }

    final existing = _localSessions[sessionId];
    if (existing == null || existing.status == SelfCheckoutSessionStatus.completed) {
      return SelfCheckoutResult<SelfCheckoutSession>.failure(
        SelfCheckoutApiError(
          errorCode: 'SESSION_NOT_ACTIVE',
          errorMessage: 'Session is not active.',
          retryable: false,
          serverEpochMs: _clock.serverSyncedMs,
        ),
      );
    }
    final updated = existing.copyWith(
      status: SelfCheckoutSessionStatus.completed,
      assistanceRequested: false,
      clearAssistanceReason: true,
    );
    _localSessions[sessionId] = updated;
    return SelfCheckoutResult<SelfCheckoutSession>.ok(updated);
  }
}

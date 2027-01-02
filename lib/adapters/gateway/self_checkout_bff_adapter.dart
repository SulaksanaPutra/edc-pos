import 'package:dio/dio.dart';
import 'package:pos/adapters/gateway/bff_image_url_mapper.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:pos/ports/store_settings_port.dart';

final class SelfCheckoutBffAdapter implements SelfCheckoutSessionPort {
  SelfCheckoutBffAdapter({
    required DualClock clock,
    required Dio dio,
    required StoreSettingsPort storeSettings,
    int sessionTtlMs = 900000,
  }) : _clock = clock,
       _dio = dio,
       _storeSettings = storeSettings,
       _sessionTtlMs = sessionTtlMs;

  final DualClock _clock;
  final Dio _dio;
  final StoreSettingsPort _storeSettings;
  final int _sessionTtlMs;

  int _sequence = 0;

  ResultError _parseError(
    Object? data, {
    required String fallbackCode,
    required String fallbackMessage,
  }) {
    if (data is Map<String, Object?>) {
      final code = data['errorCode'];
      final message = data['errorMessage'];
      final retryable = data['retryable'];
      final serverEpoch = data['serverEpochMs'];
      return ResultError(
        code: code is String && code.isNotEmpty ? code : fallbackCode,
        message: message is String && message.isNotEmpty ? message : fallbackMessage,
        retryable: retryable is bool && retryable,
        serverEpochMs: serverEpoch is int ? serverEpoch : _clock.serverSyncedMs,
      );
    }
    return ResultError(
      code: fallbackCode,
      message: fallbackMessage,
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
  Future<Result<SelfCheckoutSession>> startSession({required String terminalId}) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/self-checkout/sessions',
        data: <String, Object?>{'terminalId': terminalId},
      );
      final body = response.data;
      if (body != null) {
        return Ok<SelfCheckoutSession>(_parseSession(body, fallbackTerminalId: terminalId));
      }
      return Err<SelfCheckoutSession>(
        _parseError(
          null,
          fallbackCode: 'KIOSK_UNAVAILABLE',
          fallbackMessage: 'Unable to start a self-checkout session. Please ask an attendant.',
        ),
      );
    } on DioException catch (error) {
      return Err<SelfCheckoutSession>(
        _parseError(
          error.response?.data,
          fallbackCode: 'KIOSK_UNAVAILABLE',
          fallbackMessage: 'Unable to start a self-checkout session. Please ask an attendant.',
        ),
      );
    }
  }

  @override
  Future<Result<CatalogItem>> scanItem({required String sessionId, required String barcode}) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) {
      return Err<CatalogItem>(
        ResultError(
          code: 'INVALID_BARCODE',
          message: 'Please scan a valid item barcode.',
          retryable: true,
          serverEpochMs: _clock.serverSyncedMs,
        ),
      );
    }

    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/self-checkout/sessions/$sessionId/scan',
        data: <String, Object?>{'barcode': trimmed},
      );
      final body = response.data;
      final itemJson = body?['item'];
      final unitPriceMinor = itemJson is Map<String, Object?> ? itemJson['unitPriceMinor'] : null;
      if (itemJson is Map<String, Object?> && unitPriceMinor is int && unitPriceMinor >= 0) {
        final currency = (await _storeSettings.requireMoneySettings()).currency;
        return Ok<CatalogItem>(
          CatalogItem(
            id: (itemJson['id'] as String?) ?? trimmed,
            sku: (itemJson['sku'] as String?) ?? trimmed,
            name: (itemJson['name'] as String?) ?? 'Item',
            categoryId: (itemJson['category_id'] as String?) ?? '',
            categoryName: (itemJson['category_name'] as String?) ?? '',
            unitPriceMinor: Money(unitPriceMinor, currency),
            thumbnailUrl: resolveBffImageUrl(
              _dio.options.baseUrl,
              itemJson['thumbnail_url'] as String?,
            ),
          ),
        );
      }
      return Err<CatalogItem>(
        _parseError(
          null,
          fallbackCode: 'ITEM_NOT_FOUND',
          fallbackMessage: 'We could not find that item. Please try again or tap Need Help.',
        ),
      );
    } on DioException catch (error) {
      return Err<CatalogItem>(
        _parseError(
          error.response?.data,
          fallbackCode: 'ITEM_NOT_FOUND',
          fallbackMessage: 'We could not find that item. Please try again or tap Need Help.',
        ),
      );
    }
  }

  @override
  Future<Result<SelfCheckoutSession>> requestAssistance({
    required String sessionId,
    required String reason,
  }) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/self-checkout/sessions/$sessionId/assistance',
        data: <String, Object?>{'action': 'REQUEST', 'reason': reason},
      );
      final body = response.data;
      if (body != null) {
        return Ok<SelfCheckoutSession>(_parseSession(body, fallbackTerminalId: 'KIOSK-SCO-01'));
      }
      return Err<SelfCheckoutSession>(
        _parseError(
          null,
          fallbackCode: 'INVALID_SESSION',
          fallbackMessage: 'Unable to notify an attendant right now. Please wave for assistance.',
        ),
      );
    } on DioException catch (error) {
      return Err<SelfCheckoutSession>(
        _parseError(
          error.response?.data,
          fallbackCode: 'INVALID_SESSION',
          fallbackMessage: 'Unable to notify an attendant right now. Please wave for assistance.',
        ),
      );
    }
  }

  @override
  Future<Result<SelfCheckoutSession>> resolveAssistance({
    required String sessionId,
    required String supervisorId,
  }) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/self-checkout/sessions/$sessionId/assistance',
        data: <String, Object?>{'action': 'RESOLVE', 'supervisorId': supervisorId},
      );
      final body = response.data;
      if (body != null) {
        return Ok<SelfCheckoutSession>(_parseSession(body, fallbackTerminalId: 'KIOSK-SCO-01'));
      }
      return Err<SelfCheckoutSession>(
        _parseError(
          null,
          fallbackCode: 'INVALID_SESSION',
          fallbackMessage: 'Unable to resolve assistance request.',
        ),
      );
    } on DioException catch (error) {
      return Err<SelfCheckoutSession>(
        _parseError(
          error.response?.data,
          fallbackCode: 'INVALID_SESSION',
          fallbackMessage: 'Unable to resolve assistance request.',
        ),
      );
    }
  }

  @override
  Future<Result<SelfCheckoutSession>> completeSession({
    required String sessionId,
    String? orderId,
  }) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/self-checkout/sessions/$sessionId/complete',
        data: <String, Object?>{'orderId': orderId},
      );
      final body = response.data;
      if (body != null) {
        return Ok<SelfCheckoutSession>(_parseSession(body, fallbackTerminalId: 'KIOSK-SCO-01'));
      }
      return Err<SelfCheckoutSession>(
        _parseError(
          null,
          fallbackCode: 'SESSION_NOT_ACTIVE',
          fallbackMessage: 'Session is already closed.',
        ),
      );
    } on DioException catch (error) {
      return Err<SelfCheckoutSession>(
        _parseError(
          error.response?.data,
          fallbackCode: 'SESSION_NOT_ACTIVE',
          fallbackMessage: 'Session is already closed.',
        ),
      );
    }
  }
}

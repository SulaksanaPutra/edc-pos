import 'package:dio/dio.dart';
import 'package:pos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/store_settings_port.dart';
import 'package:uuid/uuid.dart';

final class CloudBffGatewayException implements Exception {
  const CloudBffGatewayException({required this.errorCode, required this.message, this.statusCode});

  final String errorCode;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'CloudBffGatewayException($errorCode, statusCode: $statusCode): $message';
}

final class CloudBffGatewayAdapter implements PaymentGatewayPort {
  CloudBffGatewayAdapter({
    required Dio dio,
    required StoreSettingsPort storeSettings,
    DualClock? clock,
    Uuid? uuid,
    String Function()? idempotencyKeyGenerator,
  }) : _dio = dio,
       _storeSettings = storeSettings,
       _clock = clock ?? SystemDualClock(),
       _uuid = uuid ?? const Uuid(),
       _idempotencyKeyGenerator = idempotencyKeyGenerator;

  static const String idempotencyKeyHeader = 'Idempotency-Key';
  static const String _dateHeader = 'date';

  final Dio _dio;
  final StoreSettingsPort _storeSettings;
  final DualClock _clock;
  final Uuid _uuid;
  final String Function()? _idempotencyKeyGenerator;

  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) {
    final resolvedKey = _resolveIdempotencyKey(request.idempotencyKey);
    return _postPaymentAction(
      path: '/v1/payments/authorize',
      idempotencyKey: resolvedKey,
      body: _serializePaymentRequest(request, resolvedKey: resolvedKey),
    );
  }

  @override
  Future<GatewayPaymentResult> hold(GatewayPaymentRequest request) {
    final resolvedKey = _resolveIdempotencyKey(request.idempotencyKey);
    return _postPaymentAction(
      path: '/v1/payments/holds',
      idempotencyKey: resolvedKey,
      body: _serializePaymentRequest(request, resolvedKey: resolvedKey),
    );
  }

  @override
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) {
    final resolvedKey = _resolveIdempotencyKey(idempotencyKey);
    return _postPaymentAction(
      path: '/v1/payments/holds/${Uri.encodeComponent(gatewayIntentId)}/commit',
      idempotencyKey: resolvedKey,
      body: <String, Object?>{'gatewayIntentId': gatewayIntentId, 'idempotencyKey': resolvedKey},
    );
  }

  @override
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) {
    final resolvedKey = _resolveIdempotencyKey(idempotencyKey);
    return _postPaymentAction(
      path: '/v1/payments/holds/${Uri.encodeComponent(gatewayIntentId)}/release',
      idempotencyKey: resolvedKey,
      body: <String, Object?>{'gatewayIntentId': gatewayIntentId, 'idempotencyKey': resolvedKey},
    );
  }

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async {
    final resolvedKey = _resolveIdempotencyKey(idempotencyKey);
    final hasIntentId = gatewayIntentId != null && gatewayIntentId.isNotEmpty;
    final path = hasIntentId
        ? '/v1/payments/${Uri.encodeComponent(gatewayIntentId)}/status'
        : '/v1/payments/status';
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: <String, Object?>{'idempotencyKey': resolvedKey},
        options: Options(headers: <String, Object?>{idempotencyKeyHeader: resolvedKey}),
      );
      _syncClockFromHeaders(response.headers);
      return _parsePaymentResult(response.data, fallbackStatusCode: response.statusCode);
    } on DioException catch (error) {
      return _mapDioExceptionToResult(error);
    }
  }

  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) {
    return _postPaymentAction(
      path: '/v1/payments/${Uri.encodeComponent(gatewayIntentId)}/void',
      idempotencyKey: idempotencyKey,
      body: <String, Object?>{'gatewayIntentId': gatewayIntentId, 'reasonCode': reasonCode},
    );
  }

  @override
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required Money amountMinor,
    required String reasonCode,
  }) {
    if (!amountMinor.isPositive) {
      throw ArgumentError.value(
        amountMinor,
        'amountMinor',
        'Refund amountMinor must be a positive integer amount',
      );
    }
    return _postPaymentAction(
      path: '/v1/payments/${Uri.encodeComponent(gatewayIntentId)}/refund',
      idempotencyKey: idempotencyKey,
      body: <String, Object?>{
        'gatewayIntentId': gatewayIntentId,
        'amountMinor': amountMinor.minor,
        'currency': amountMinor.currency.code,
        'reasonCode': reasonCode,
      },
    );
  }

  @override
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId) async {
    if (batchId.trim().isEmpty) {
      throw ArgumentError.value(batchId, 'batchId', 'batchId must not be empty');
    }
    try {
      final response = await _dio.get<Object?>(
        '/v1/clearing/batches/${Uri.encodeComponent(batchId)}/summary',
      );
      _syncClockFromHeaders(response.headers);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const CloudBffGatewayException(
          errorCode: 'GATEWAY_INVALID_RESPONSE',
          message: 'Clearing summary response must be a JSON object',
        );
      }
      final parsedBatchId = _readString(data, 'batchId') ?? batchId;
      final cardTotalMinor = _readInt(data, 'cardTotalMinor');
      final qrisWalletTotalMinor = _readInt(data, 'qrisWalletTotalMinor');
      if (cardTotalMinor == null || qrisWalletTotalMinor == null) {
        throw const CloudBffGatewayException(
          errorCode: 'GATEWAY_INVALID_RESPONSE',
          message: 'Clearing summary missing integer totals',
        );
      }
      final currency = (await _storeSettings.requireMoneySettings()).currency;
      return AcquirerClearingSummary(
        batchId: parsedBatchId,
        cardTotalMinor: Money(cardTotalMinor, currency),
        qrisWalletTotalMinor: Money(qrisWalletTotalMinor, currency),
      );
    } on DioException catch (error) {
      _syncClockFromHeaders(error.response?.headers);
      final sanitized = _sanitizeErrorMessage(
        _extractMessageFromData(error.response?.data) ?? 'Clearing query failed',
      );
      throw CloudBffGatewayException(
        errorCode: _errorCodeForDioType(error.type, statusCode: error.response?.statusCode),
        message: sanitized,
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<GatewayPaymentResult> _postPaymentAction({
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> body,
  }) async {
    final resolvedKey = _resolveIdempotencyKey(idempotencyKey);
    try {
      final response = await _dio.post<Object?>(
        path,
        data: body,
        options: Options(headers: <String, Object?>{idempotencyKeyHeader: resolvedKey}),
      );
      _syncClockFromHeaders(response.headers);
      return _parsePaymentResult(response.data, fallbackStatusCode: response.statusCode);
    } on DioException catch (error) {
      return _mapDioExceptionToResult(error);
    }
  }

  Map<String, Object?> _serializePaymentRequest(
    GatewayPaymentRequest request, {
    required String resolvedKey,
  }) {
    final payload = <String, Object?>{
      'orderId': request.orderId,
      'paymentLegId': request.paymentLegId,
      'idempotencyKey': resolvedKey,
      'tenderType': request.tenderType.wireValue,
      'amountMinor': request.amountMinor.minor,
      'currency': request.amountMinor.currency.code,
    };
    final maskedCardHash = request.maskedCardHash;
    if (maskedCardHash != null && maskedCardHash.isNotEmpty) {
      payload['maskedCardHash'] = maskedCardHash;
    }
    final resellerId = request.resellerId;
    if (resellerId != null) {
      payload['resellerId'] = resellerId;
    }
    return payload;
  }

  String _resolveIdempotencyKey(String candidate) {
    final trimmed = candidate.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final customGenerator = _idempotencyKeyGenerator;
    if (customGenerator != null) {
      return customGenerator();
    }
    return _uuid.v7();
  }

  void _syncClockFromHeaders(Headers? headers) {
    if (headers == null) {
      return;
    }
    final dateHeader = headers.value(_dateHeader);
    final parsedEpochMs = SystemDualClock.parseHttpDateMs(dateHeader);
    if (parsedEpochMs != null) {
      _clock.syncServerTime(parsedEpochMs);
    }
  }

  GatewayPaymentResult _parsePaymentResult(Object? rawData, {int? fallbackStatusCode}) {
    if (rawData is! Map<String, dynamic>) {
      return GatewayPaymentResult(
        state: PaymentLegState.unknownTimeout,
        serverEventSeq: 0,
        errorCode: 'GATEWAY_INVALID_RESPONSE',
        errorMessage: _sanitizeErrorMessage(
          'Expected JSON object response (HTTP ${fallbackStatusCode ?? 0})',
        ),
      );
    }

    final rawState = _readString(rawData, 'state');
    final parsedState = _tryParseState(rawState);
    if (parsedState == null) {
      return GatewayPaymentResult(
        state: PaymentLegState.unknownTimeout,
        serverEventSeq: _readInt(rawData, 'serverEventSeq') ?? 0,
        gatewayIntentId: _readString(rawData, 'gatewayIntentId'),
        errorCode: 'GATEWAY_UNKNOWN_STATE',
        errorMessage: _sanitizeErrorMessage('Unrecognized gateway state: ${rawState ?? 'null'}'),
      );
    }

    final rawErrorMessage = _readString(rawData, 'errorMessage');
    final rawPan = _readString(rawData, 'maskedPan');
    return GatewayPaymentResult(
      state: parsedState,
      serverEventSeq: _readInt(rawData, 'serverEventSeq') ?? 0,
      gatewayIntentId: _readString(rawData, 'gatewayIntentId'),
      approvalCode: _readString(rawData, 'approvalCode'),
      rrn: _readString(rawData, 'rrn'),
      maskedPan: rawPan == null || rawPan.isEmpty ? null : PanMasker.mask(rawPan),
      qrPayload: _readString(rawData, 'qrPayload'),
      vaNumber: _readString(rawData, 'vaNumber'),
      vaBank: _readString(rawData, 'vaBank'),
      errorCode: _readString(rawData, 'errorCode'),
      errorMessage: rawErrorMessage == null ? null : _sanitizeErrorMessage(rawErrorMessage),
    );
  }

  GatewayPaymentResult _mapDioExceptionToResult(DioException error) {
    _syncClockFromHeaders(error.response?.headers);
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;
    final errorCode =
        _extractErrorCodeFromData(data) ?? _errorCodeForDioType(error.type, statusCode: statusCode);
    final rawMessage = _extractMessageFromData(data) ?? errorCode;
    final state = _stateForDioException(error.type, statusCode: statusCode, data: data);
    final serverEventSeq = data is Map<String, dynamic>
        ? (_readInt(data, 'serverEventSeq') ?? 0)
        : 0;
    final gatewayIntentId = data is Map<String, dynamic>
        ? _readString(data, 'gatewayIntentId')
        : null;

    return GatewayPaymentResult(
      state: state,
      serverEventSeq: serverEventSeq,
      gatewayIntentId: gatewayIntentId,
      errorCode: errorCode,
      errorMessage: _sanitizeErrorMessage(rawMessage),
    );
  }

  PaymentLegState _stateForDioException(DioExceptionType type, {int? statusCode, Object? data}) {
    if (type == DioExceptionType.badResponse && data is Map<String, dynamic>) {
      final parsedState = _tryParseState(_readString(data, 'state'));
      if (parsedState != null) {
        return parsedState;
      }
    }
    return switch (type) {
      DioExceptionType.connectionTimeout => PaymentLegState.unknownTimeout,
      DioExceptionType.sendTimeout => PaymentLegState.unknownTimeout,
      DioExceptionType.receiveTimeout => PaymentLegState.unknownTimeout,
      DioExceptionType.transformTimeout => PaymentLegState.unknownTimeout,
      DioExceptionType.connectionError => PaymentLegState.unknownTimeout,
      DioExceptionType.unknown => PaymentLegState.unknownTimeout,
      DioExceptionType.cancel => PaymentLegState.failed,
      DioExceptionType.badCertificate => PaymentLegState.failed,
      DioExceptionType.badResponse =>
        (statusCode == null || statusCode == 408 || statusCode >= 500)
            ? PaymentLegState.unknownTimeout
            : PaymentLegState.failed,
    };
  }

  String _errorCodeForDioType(DioExceptionType type, {int? statusCode}) {
    return switch (type) {
      DioExceptionType.connectionTimeout => 'GATEWAY_CONNECT_TIMEOUT',
      DioExceptionType.sendTimeout => 'GATEWAY_SEND_TIMEOUT',
      DioExceptionType.receiveTimeout => 'GATEWAY_RECEIVE_TIMEOUT',
      DioExceptionType.transformTimeout => 'GATEWAY_TRANSFORM_TIMEOUT',
      DioExceptionType.connectionError => 'GATEWAY_CONNECTION_ERROR',
      DioExceptionType.cancel => 'GATEWAY_REQUEST_CANCELLED',
      DioExceptionType.badCertificate => 'GATEWAY_TLS_ERROR',
      DioExceptionType.unknown => 'GATEWAY_UNKNOWN_ERROR',
      DioExceptionType.badResponse => switch (statusCode) {
        408 => 'GATEWAY_HTTP_TIMEOUT',
        504 => 'GATEWAY_HTTP_TIMEOUT',
        null => 'GATEWAY_BAD_RESPONSE',
        _ => statusCode >= 500 ? 'GATEWAY_HTTP_5XX' : 'GATEWAY_HTTP_$statusCode',
      },
    };
  }

  PaymentLegState? _tryParseState(String? rawState) {
    if (rawState == null || rawState.isEmpty) {
      return null;
    }
    if (rawState == 'PENDING') {
      return PaymentLegState.inFlight;
    }
    for (final candidate in PaymentLegState.values) {
      if (candidate.wireValue == rawState) {
        return candidate;
      }
    }
    return null;
  }

  String? _readString(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is String ? value : null;
  }

  int? _readInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is int ? value : null;
  }

  String? _extractErrorCodeFromData(Object? data) {
    if (data is Map<String, dynamic>) {
      return _readString(data, 'errorCode');
    }
    return null;
  }

  String? _extractMessageFromData(Object? data) {
    if (data is Map<String, dynamic>) {
      return _readString(data, 'errorMessage') ?? _readString(data, 'message');
    }
    if (data is String && data.isNotEmpty) {
      return data;
    }
    return null;
  }

  String _sanitizeErrorMessage(String raw) => PanMasker.sanitize(raw);
}

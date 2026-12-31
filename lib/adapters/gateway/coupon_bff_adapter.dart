import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/store_settings_port.dart';

final class CouponBffAdapter implements CouponPort {
  CouponBffAdapter({required Dio dio, required StoreSettingsPort storeSettings, Dio? sessionDio})
    : _dio = dio,
      _storeSettings = storeSettings,
      _sessionDio = sessionDio ?? dio;

  final Dio _dio;
  final Dio _sessionDio;
  final StoreSettingsPort _storeSettings;

  Future<Currency> _currency() async => (await _storeSettings.requireMoneySettings()).currency;

  static String normalizeCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final upper = trimmed.toUpperCase();
    if (upper.startsWith('COUPON:')) {
      return upper.substring('COUPON:'.length).trim();
    }
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      final queryCode = uri.queryParameters['code'] ?? uri.queryParameters['couponCode'];
      if (queryCode != null && queryCode.trim().isNotEmpty) {
        return queryCode.trim().toUpperCase();
      }
      if (uri.pathSegments.isNotEmpty) {
        return uri.pathSegments.last.trim().toUpperCase();
      }
    }
    return upper;
  }

  @override
  Future<CouponScanSession> createCouponSession({required String terminalId}) async {
    final resolvedTerminal = terminalId.trim().isEmpty ? 'POS-TERM-01' : terminalId.trim();
    final response = await _sessionDio.post<Map<String, Object?>>(
      '/v1/coupons/sessions',
      data: <String, Object?>{'terminalId': resolvedTerminal},
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty coupon scan session response.');
    }
    return CouponScanSession.fromJson(data);
  }

  @override
  Stream<String> watchCouponSession({required String sessionId}) {
    final cancelToken = CancelToken();
    StreamSubscription<String>? lineSubscription;
    late final StreamController<String> controller;

    Future<void> tearDown() async {
      if (!cancelToken.isCancelled) {
        cancelToken.cancel('closed');
      }
      final cancelFuture = lineSubscription?.cancel();
      lineSubscription = null;
      if (cancelFuture != null) {
        await cancelFuture;
      }
      if (!controller.isClosed) {
        await controller.close();
      }
    }

    controller = StreamController<String>(
      onListen: () {
        unawaited(() async {
          try {
            final response = await _sessionDio.get<ResponseBody>(
              '/v1/coupons/sessions/${Uri.encodeComponent(sessionId)}/stream',
              cancelToken: cancelToken,
              options: Options(
                responseType: ResponseType.stream,
                receiveTimeout: const Duration(minutes: 10),
                headers: const <String, Object?>{'Accept': 'text/event-stream'},
              ),
            );
            final body = response.data;
            if (body == null || controller.isClosed || cancelToken.isCancelled) {
              await tearDown();
              return;
            }
            final lines = body.stream
                .cast<List<int>>()
                .transform(utf8.decoder)
                .transform(const LineSplitter());

            lineSubscription = lines.listen(
              (line) {
                if (!line.startsWith('data:')) {
                  return;
                }
                final rawPayload = line.substring(5).trim();
                if (rawPayload.isEmpty) {
                  return;
                }
                final couponCode = _decodeClaimedCouponCode(rawPayload);
                if (couponCode != null && !controller.isClosed) {
                  controller.add(couponCode);
                  unawaited(tearDown());
                }
              },
              onError: (Object _, StackTrace _) {
                unawaited(tearDown());
              },
              onDone: () {
                unawaited(tearDown());
              },
              cancelOnError: true,
            );
          } on DioException {
            await tearDown();
          }
        }());
      },
      onCancel: () async {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel('closed');
        }
        final cancelFuture = lineSubscription?.cancel();
        lineSubscription = null;
        if (cancelFuture != null) {
          await cancelFuture;
        }
      },
    );

    return controller.stream;
  }

  String? _decodeClaimedCouponCode(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, Object?>) {
        final direct = decoded['couponCode'] ?? decoded['code'];
        if (direct is String && direct.trim().isNotEmpty) {
          return normalizeCode(direct);
        }
        final nested = decoded['coupon'];
        if (nested is Map<String, Object?>) {
          final nestedCode = nested['code'];
          if (nestedCode is String && nestedCode.trim().isNotEmpty) {
            return normalizeCode(nestedCode);
          }
        }
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<Result<AppliedCoupon>> validateCoupon({
    required String code,
    required Money subtotalMinor,
  }) async {
    final normalized = normalizeCode(code);
    if (normalized.isEmpty) {
      return Err<AppliedCoupon>(
        ResultError(
          message: 'Enter a coupon code to apply.',
          code: NoticeCode.couponCodeRequired.wireValue,
        ),
      );
    }

    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/coupons/redeem',
        data: <String, Object?>{
          'code': normalized,
          'subtotalMinor': subtotalMinor.minor,
          'currency': subtotalMinor.currency.code,
        },
      );
      final data = response.data;
      if (data == null) {
        return Err<AppliedCoupon>(
          ResultError(
            message: 'Could not validate coupon. Please try again.',
            code: NoticeCode.couponValidateFailed.wireValue,
          ),
        );
      }
      final coupon = AppliedCoupon.fromJson(data, subtotalMinor.currency);
      if (subtotalMinor < coupon.minSubtotalMinor) {
        return Err<AppliedCoupon>(
          ResultError(
            message:
                'Minimum order ${coupon.minSubtotalMinor.format()} required for ${coupon.code}.',
            code: NoticeCode.couponMinSpend.wireValue,
            amount: coupon.minSubtotalMinor,
            subject: coupon.code,
          ),
        );
      }
      return Ok<AppliedCoupon>(coupon);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return Err<AppliedCoupon>(ResultError(message: message.trim()));
        }
      }
      if (error.response?.statusCode == 404) {
        return Err<AppliedCoupon>(
          ResultError(
            message: 'Coupon code not found. Please check and try again.',
            code: NoticeCode.couponNotFound.wireValue,
          ),
        );
      }
      if (error.response?.statusCode == 400) {
        return Err<AppliedCoupon>(
          ResultError(
            message: 'This coupon cannot be applied to your order.',
            code: NoticeCode.couponNotApplicable.wireValue,
          ),
        );
      }
      return Err<AppliedCoupon>(
        ResultError(
          message: 'Unable to verify coupon right now. Please try again.',
          code: NoticeCode.couponUnreachable.wireValue,
        ),
      );
    } on FormatException {
      return Err<AppliedCoupon>(
        ResultError(
          message: 'Invalid coupon response. Please try again.',
          code: NoticeCode.couponInvalidResponse.wireValue,
        ),
      );
    }
  }

  @override
  Future<List<AppliedCoupon>> getActiveCoupons() async {
    try {
      final response = await _dio.get<List<Object?>>('/v1/coupons');
      final data = response.data;
      if (data == null) {
        return const <AppliedCoupon>[];
      }
      final currency = await _currency();
      final coupons = <AppliedCoupon>[];
      for (final raw in data) {
        if (raw is Map<String, Object?>) {
          coupons.add(AppliedCoupon.fromJson(raw, currency));
        }
      }
      return coupons;
    } on DioException {
      return const <AppliedCoupon>[];
    } on FormatException {
      return const <AppliedCoupon>[];
    }
  }

  @override
  Future<void> dispose() async {}
}

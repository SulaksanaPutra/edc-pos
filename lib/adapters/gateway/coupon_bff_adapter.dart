import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/ports/coupon_port.dart';

final class CouponBffAdapter implements CouponPort {
  CouponBffAdapter({Dio? dio, Dio? sessionDio}) : _dio = dio, _sessionDio = sessionDio ?? dio;

  final Dio? _dio;
  final Dio? _sessionDio;
  final Random _random = Random.secure();
  int _offlineSessionCounter = 0;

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
    final sessionDio = _sessionDio;
    if (sessionDio != null) {
      try {
        final response = await sessionDio.post<Map<String, Object?>>(
          '/v1/coupons/sessions',
          data: <String, Object?>{'terminalId': resolvedTerminal},
        );
        final data = response.data;
        if (data != null) {
          return CouponScanSession.fromJson(data);
        }
      } on DioException {
        return _createOfflineSession(resolvedTerminal);
      } on FormatException {
        return _createOfflineSession(resolvedTerminal);
      }
    }
    return _createOfflineSession(resolvedTerminal);
  }

  CouponScanSession _createOfflineSession(String terminalId) {
    _offlineSessionCounter += 1;
    final suffix = _offlineSessionCounter.toString().padLeft(4, '0');
    final idSalt = _randomHex(6);
    final sessionId = 'CPN-$suffix-$idSalt';
    final issuedAtServerMs = DateTime.now().millisecondsSinceEpoch;
    final expiresAtServerMs = issuedAtServerMs + 60000;
    final nonce = _randomHex(12);
    final watermark = _computeOfflineWatermark('$sessionId|$terminalId|$issuedAtServerMs|$nonce');
    return CouponScanSession(
      sessionId: sessionId,
      terminalId: terminalId,
      qrPayload: 'COUPON:$sessionId:$terminalId:$issuedAtServerMs:$nonce:$watermark',
      issuedAtServerMs: issuedAtServerMs,
      expiresAtServerMs: expiresAtServerMs,
      watermark: watermark,
    );
  }

  String _randomHex(int length) {
    const hexChars = '0123456789ABCDEF';
    final buffer = StringBuffer();
    for (var i = 0; i < length; i += 1) {
      buffer.write(hexChars[_random.nextInt(16)]);
    }
    return buffer.toString();
  }

  String _computeOfflineWatermark(String input) {
    var hashA = 0x811C9DC5;
    var hashB = 0x9E3779B9;
    for (final unit in utf8.encode(input)) {
      hashA = ((hashA ^ unit) * 0x01000193) & 0xFFFFFFFF;
      hashB = ((hashB ^ (unit * 31)) * 0x85EBCA6B) & 0xFFFFFFFF;
    }
    return '${hashA.toRadixString(16).padLeft(8, '0')}${hashB.toRadixString(16).padLeft(8, '0')}'
        .toUpperCase();
  }

  @override
  Stream<String> watchCouponSession({required String sessionId}) {
    final sessionDio = _sessionDio;
    if (sessionDio == null) {
      return const Stream<String>.empty();
    }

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
            final response = await sessionDio.get<ResponseBody>(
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
  Future<CouponValidationResult> validateCoupon({
    required String code,
    required int subtotalMinor,
  }) async {
    final normalized = normalizeCode(code);
    if (normalized.isEmpty) {
      return const CouponValidationFailure('Enter a coupon code to apply.');
    }

    final dio = _dio;
    if (dio == null) {
      return const CouponValidationFailure(
        'Coupon service is unavailable. Please connect to the server.',
      );
    }

    try {
      final response = await dio.post<Map<String, Object?>>(
        '/v1/coupons/redeem',
        data: <String, Object?>{'code': normalized, 'subtotalMinor': subtotalMinor},
      );
      final data = response.data;
      if (data == null) {
        return const CouponValidationFailure('Could not validate coupon. Please try again.');
      }
      final coupon = AppliedCoupon.fromJson(data);
      if (subtotalMinor < coupon.minSubtotalMinor) {
        return CouponValidationFailure(
          'Minimum order ${IdrFormatter.format(coupon.minSubtotalMinor)} required for ${coupon.code}.',
        );
      }
      return CouponValidationSuccess(coupon);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return CouponValidationFailure(message.trim());
        }
      }
      if (error.response?.statusCode == 404) {
        return const CouponValidationFailure('Coupon code not found. Please check and try again.');
      }
      if (error.response?.statusCode == 400) {
        return const CouponValidationFailure('This coupon cannot be applied to your order.');
      }
      return const CouponValidationFailure('Unable to verify coupon right now. Please try again.');
    } on FormatException {
      return const CouponValidationFailure('Invalid coupon response. Please try again.');
    }
  }

  @override
  Future<List<AppliedCoupon>> getActiveCoupons() async {
    final dio = _dio;
    if (dio == null) {
      return const <AppliedCoupon>[];
    }
    try {
      final response = await dio.get<List<Object?>>('/v1/coupons');
      final data = response.data;
      if (data == null) {
        return const <AppliedCoupon>[];
      }
      final coupons = <AppliedCoupon>[];
      for (final raw in data) {
        if (raw is Map<String, Object?>) {
          coupons.add(AppliedCoupon.fromJson(raw));
        }
      }
      return coupons;
    } on DioException {
      return const <AppliedCoupon>[];
    } on FormatException {
      return const <AppliedCoupon>[];
    }
  }
}

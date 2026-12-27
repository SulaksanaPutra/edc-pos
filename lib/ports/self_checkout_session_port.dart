import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/self_checkout_session.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Structured error payload returned by self-checkout BFF endpoints.
@immutable
final class SelfCheckoutApiError extends Equatable {
  const SelfCheckoutApiError({
    required this.errorCode,
    required this.errorMessage,
    required this.retryable,
    required this.serverEpochMs,
  });

  final String errorCode;
  final String errorMessage;
  final bool retryable;
  final int serverEpochMs;

  @override
  List<Object?> get props => <Object?>[errorCode, errorMessage, retryable, serverEpochMs];
}

/// Typed result wrapper for [SelfCheckoutSessionPort] operations.
@immutable
final class SelfCheckoutResult<T> extends Equatable {
  const SelfCheckoutResult.ok(this.data) : error = null;

  const SelfCheckoutResult.failure(this.error) : data = null;

  final T? data;
  final SelfCheckoutApiError? error;

  bool get isOk => error == null && data != null;

  @override
  List<Object?> get props => <Object?>[data, error];
}

/// Port contract for the customer-facing Self-Checkout session pipeline.
abstract interface class SelfCheckoutSessionPort {
  Future<SelfCheckoutResult<SelfCheckoutSession>> startSession({required String terminalId});

  Future<SelfCheckoutResult<CatalogItem>> scanItem({
    required String sessionId,
    required String barcode,
  });

  Future<SelfCheckoutResult<SelfCheckoutSession>> requestAssistance({
    required String sessionId,
    required String reason,
  });

  Future<SelfCheckoutResult<SelfCheckoutSession>> resolveAssistance({
    required String sessionId,
    required String supervisorId,
  });

  Future<SelfCheckoutResult<SelfCheckoutSession>> completeSession({
    required String sessionId,
    String? orderId,
  });
}

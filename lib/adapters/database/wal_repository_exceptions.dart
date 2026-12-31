import 'package:meta/meta.dart';

@immutable
class WalException implements Exception {
  const WalException({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}

final class SingleActiveShiftException extends WalException {
  const SingleActiveShiftException(String message)
    : super(code: 'ERR_ACTIVE_SHIFT_EXISTS', message: message);
}

final class UnbalancedLedgerBatchException extends WalException {
  const UnbalancedLedgerBatchException(String message)
    : super(code: 'ERR_UNBALANCED_LEDGER_BATCH', message: message);
}

final class ConcurrentRefundException extends WalException {
  const ConcurrentRefundException(String message)
    : super(code: 'ERR_CONCURRENT_REFUND_ATTEMPT', message: message);
}

final class OrderNotLockedException extends WalException {
  const OrderNotLockedException(String message)
    : super(code: 'ERR_ORDER_NOT_LOCKED', message: message);
}

final class OfflineCapExceededException extends WalException {
  const OfflineCapExceededException(String message)
    : super(code: 'ERR_OFFLINE_CAP_EXCEEDED', message: message);
}

class StoreNotConfiguredException implements Exception {
  const StoreNotConfiguredException();

  @override
  String toString() => 'StoreNotConfiguredException: store settings have not been synced yet.';
}

class StoreCurrencyChangedException implements Exception {
  const StoreCurrencyChangedException({required this.from, required this.to});

  final String from;
  final String to;

  @override
  String toString() =>
      'StoreCurrencyChangedException: cannot change from $from to $to while orders exist.';
}

final class ReversalRejectedException implements Exception {
  const ReversalRejectedException(this.message);

  final String message;

  @override
  String toString() => 'ReversalRejectedException: $message';
}

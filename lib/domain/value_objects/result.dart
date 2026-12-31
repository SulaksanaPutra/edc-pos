import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class ResultError extends Equatable {
  const ResultError({
    required this.message,
    this.code,
    this.retryable = false,
    this.serverEpochMs,
    this.amount = Money.zero,
    this.subject = '',
  });

  final String message;
  final String? code;
  final bool retryable;
  final int? serverEpochMs;
  final Money amount;
  final String subject;

  @override
  List<Object?> get props => <Object?>[message, code, retryable, serverEpochMs, amount, subject];
}

@immutable
sealed class Result<T> extends Equatable {
  const Result();

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  @override
  List<Object?> get props => const <Object?>[];
}

@immutable
final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;

  @override
  List<Object?> get props => <Object?>[value];
}

@immutable
final class Err<T> extends Result<T> {
  const Err(this.error);

  final ResultError error;

  @override
  List<Object?> get props => <Object?>[error];
}

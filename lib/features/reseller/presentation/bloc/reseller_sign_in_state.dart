import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/value_objects/notice.dart';

final class ResellerSignInState extends Equatable {
  const ResellerSignInState({
    this.code = '',
    this.pin = '',
    this.isSubmitting = false,
    this.failedAttempts = 0,
    this.error,
    this.session,
  });

  static const int pinLength = 6;

  final String code;
  final String pin;
  final bool isSubmitting;
  final int failedAttempts;
  final Notice? error;
  final ResellerSession? session;

  bool get canSubmit =>
      code.trim().isNotEmpty && pin.length == pinLength && !isSubmitting && session == null;

  ResellerSignInState copyWith({
    String? code,
    String? pin,
    bool? isSubmitting,
    int? failedAttempts,
    Notice? error,
    ResellerSession? session,
  }) {
    return ResellerSignInState(
      code: code ?? this.code,
      pin: pin ?? this.pin,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      error: error,
      session: session ?? this.session,
    );
  }

  @override
  bool get stringify => false;

  @override
  List<Object?> get props => <Object?>[code, pin, isSubmitting, failedAttempts, error, session];
}

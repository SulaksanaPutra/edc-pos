import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sign_in_event.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sign_in_state.dart';
import 'package:pos/ports/reseller_account_port.dart';

export 'package:pos/features/reseller/presentation/bloc/reseller_sign_in_event.dart';
export 'package:pos/features/reseller/presentation/bloc/reseller_sign_in_state.dart';

class ResellerSignInBloc extends Bloc<ResellerSignInEvent, ResellerSignInState> {
  ResellerSignInBloc({required ResellerAccountPort accounts})
    : _accounts = accounts,
      super(const ResellerSignInState()) {
    on<ResellerSignInCodeChanged>(_onCodeChanged);
    on<ResellerSignInPinDigitPressed>(_onPinDigitPressed);
    on<ResellerSignInPinBackspacePressed>(_onPinBackspacePressed);
    on<ResellerSignInPinCleared>(_onPinCleared);
    on<ResellerSignInSubmitted>(_onSubmitted);
  }

  final ResellerAccountPort _accounts;

  void _onCodeChanged(ResellerSignInCodeChanged event, Emitter<ResellerSignInState> emit) {
    if (!state.isSubmitting) {
      emit(state.copyWith(code: event.code));
    }
  }

  void _onPinDigitPressed(ResellerSignInPinDigitPressed event, Emitter<ResellerSignInState> emit) {
    if (!state.isSubmitting && state.pin.length < ResellerSignInState.pinLength) {
      emit(state.copyWith(pin: '${state.pin}${event.digit}'));
    }
  }

  void _onPinBackspacePressed(
    ResellerSignInPinBackspacePressed event,
    Emitter<ResellerSignInState> emit,
  ) {
    if (!state.isSubmitting && state.pin.isNotEmpty) {
      emit(state.copyWith(pin: state.pin.substring(0, state.pin.length - 1)));
    }
  }

  void _onPinCleared(ResellerSignInPinCleared event, Emitter<ResellerSignInState> emit) {
    if (!state.isSubmitting) {
      emit(state.copyWith(pin: ''));
    }
  }

  Future<void> _onSubmitted(
    ResellerSignInSubmitted event,
    Emitter<ResellerSignInState> emit,
  ) async {
    if (!state.canSubmit) {
      return;
    }
    emit(state.copyWith(isSubmitting: true));
    final result = await _accounts.signIn(resellerCode: state.code, pin: state.pin);
    if (isClosed) {
      return;
    }
    emit(switch (result) {
      Ok(:final value) => state.copyWith(isSubmitting: false, session: value),
      Err(:final error) => state.copyWith(
        pin: '',
        isSubmitting: false,
        failedAttempts: state.failedAttempts + 1,
        error: Notice.fromError(error),
      ),
    });
  }
}

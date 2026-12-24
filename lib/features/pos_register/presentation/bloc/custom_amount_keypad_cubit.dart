import 'package:aegistill_mpos/features/pos_register/presentation/bloc/custom_amount_keypad_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages integer IDR input with leading-zero guard, 9-digit cap, and
/// additive presets for Screen 02E (`#48`).
class CustomAmountKeypadCubit extends Cubit<CustomAmountKeypadState> {
  CustomAmountKeypadCubit() : super(const CustomAmountKeypadState());

  void appendDigit(String token) {
    if (token.isEmpty) {
      return;
    }
    if (state.amountMinor == 0 && (token == '0' || token == '000')) {
      return;
    }
    final currentStr = state.amountMinor == 0 ? '' : '${state.amountMinor}';
    final candidateStr = '$currentStr$token';
    if (candidateStr.length > 9) {
      emit(state.copyWith(isAtCap: true));
      return;
    }
    final parsed = int.tryParse(candidateStr);
    if (parsed == null || parsed > CustomAmountKeypadState.maxAmountMinor) {
      emit(state.copyWith(isAtCap: true));
      return;
    }
    emit(state.copyWith(amountMinor: parsed, isAtCap: false));
  }

  void addPreset(int deltaMinor) {
    if (deltaMinor <= 0) {
      return;
    }
    final next = state.amountMinor + deltaMinor;
    if (next > CustomAmountKeypadState.maxAmountMinor) {
      emit(state.copyWith(amountMinor: CustomAmountKeypadState.maxAmountMinor, isAtCap: true));
      return;
    }
    emit(state.copyWith(amountMinor: next, isAtCap: false));
  }

  void backspace() {
    if (state.amountMinor == 0) {
      return;
    }
    emit(state.copyWith(amountMinor: state.amountMinor ~/ 10, isAtCap: false));
  }

  void setNote(String value) {
    emit(state.copyWith(note: value));
  }

  void clear() {
    emit(const CustomAmountKeypadState());
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/custom_amount_keypad_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/custom_amount_keypad_state.dart';

export 'package:pos/features/pos_register/presentation/bloc/custom_amount_keypad_event.dart';
export 'package:pos/features/pos_register/presentation/bloc/custom_amount_keypad_state.dart';

class CustomAmountKeypadBloc extends Bloc<CustomAmountKeypadEvent, CustomAmountKeypadState> {
  CustomAmountKeypadBloc() : super(const CustomAmountKeypadState()) {
    on<CustomAmountDigitAppended>(_onDigitAppended);
    on<CustomAmountPresetAdded>(_onPresetAdded);
    on<CustomAmountBackspacePressed>(_onBackspacePressed);
    on<CustomAmountNoteChanged>(_onNoteChanged);
    on<CustomAmountCleared>(_onCleared);
  }

  void _onDigitAppended(CustomAmountDigitAppended event, Emitter<CustomAmountKeypadState> emit) {
    final token = event.token;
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

  void _onPresetAdded(CustomAmountPresetAdded event, Emitter<CustomAmountKeypadState> emit) {
    final deltaMinor = event.deltaMinor;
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

  void _onBackspacePressed(
    CustomAmountBackspacePressed event,
    Emitter<CustomAmountKeypadState> emit,
  ) {
    if (state.amountMinor == 0) {
      return;
    }
    emit(state.copyWith(amountMinor: state.amountMinor ~/ 10, isAtCap: false));
  }

  void _onNoteChanged(CustomAmountNoteChanged event, Emitter<CustomAmountKeypadState> emit) {
    emit(state.copyWith(note: event.value));
  }

  void _onCleared(CustomAmountCleared event, Emitter<CustomAmountKeypadState> emit) {
    emit(const CustomAmountKeypadState());
  }
}

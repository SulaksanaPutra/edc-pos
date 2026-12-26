import 'package:equatable/equatable.dart';

/// Immutable state for Screen 02E Custom Amount Keypad (`#48`).
final class CustomAmountKeypadState extends Equatable {
  const CustomAmountKeypadState({this.amountMinor = 0, this.note = '', this.isAtCap = false});

  static const int maxAmountMinor = 999999999;

  final int amountMinor;
  final String note;
  final bool isAtCap;

  bool get canSubmit => amountMinor > 0;

  CustomAmountKeypadState copyWith({int? amountMinor, String? note, bool? isAtCap}) {
    return CustomAmountKeypadState(
      amountMinor: amountMinor ?? this.amountMinor,
      note: note ?? this.note,
      isAtCap: isAtCap ?? this.isAtCap,
    );
  }

  @override
  List<Object?> get props => <Object?>[amountMinor, note, isAtCap];
}

import 'package:equatable/equatable.dart';

sealed class CartTableEvent extends Equatable {
  const CartTableEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CartTableLoadRequested extends CartTableEvent {
  const CartTableLoadRequested();
}

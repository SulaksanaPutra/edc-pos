import 'package:equatable/equatable.dart';

sealed class ResellerSalesEvent extends Equatable {
  const ResellerSalesEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ResellerSalesRequested extends ResellerSalesEvent {
  const ResellerSalesRequested();
}

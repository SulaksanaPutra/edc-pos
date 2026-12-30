import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_event.dart';
import 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_state.dart';

export 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_event.dart';
export 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_state.dart';

class ReceiptHostBloc extends Bloc<ReceiptHostEvent, ReceiptHostState> {
  ReceiptHostBloc() : super(const ReceiptHostState()) {
    on<ReceiptPrintSucceeded>(_onPrintSucceeded);
    on<ReceiptPrintFaulted>(_onPrintFaulted);
  }

  void _onPrintSucceeded(ReceiptPrintSucceeded event, Emitter<ReceiptHostState> emit) {
    emit(ReceiptHostState(printCount: state.printCount + 1));
  }

  void _onPrintFaulted(ReceiptPrintFaulted event, Emitter<ReceiptHostState> emit) {
    emit(ReceiptHostState(printCount: state.printCount, lastFaultStatus: event.status));
  }
}

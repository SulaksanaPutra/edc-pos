import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sales_event.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sales_state.dart';
import 'package:pos/ports/reseller_account_port.dart';

export 'package:pos/features/reseller/presentation/bloc/reseller_sales_event.dart';
export 'package:pos/features/reseller/presentation/bloc/reseller_sales_state.dart';

class ResellerSalesBloc extends Bloc<ResellerSalesEvent, ResellerSalesState> {
  ResellerSalesBloc({required ResellerAccountPort accountPort, required ResellerSession session})
    : _accountPort = accountPort,
      _session = session,
      super(const ResellerSalesState()) {
    on<ResellerSalesRequested>(_onRequested);
  }

  final ResellerAccountPort _accountPort;
  final ResellerSession _session;

  Future<void> _onRequested(ResellerSalesRequested event, Emitter<ResellerSalesState> emit) async {
    if (isClosed || state.isLoading) {
      return;
    }
    emit(ResellerSalesState(summary: state.summary, isLoading: true));
    final result = await _accountPort.getSales(_session);
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        emit(ResellerSalesState(summary: value));
      case Err(:final error):
        emit(ResellerSalesState(summary: state.summary, errorNotice: Notice.fromError(error)));
    }
  }
}

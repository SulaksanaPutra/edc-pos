import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_state.dart';
import 'package:pos/ports/cart_table_port.dart';

final class CartTableBloc extends Bloc<CartTableEvent, CartTableState> {
  CartTableBloc({required CartTablePort? tablePort})
    : _tablePort = tablePort,
      super(const CartTableState()) {
    on<CartTableLoadRequested>(_onLoadRequested);
  }

  final CartTablePort? _tablePort;
  bool _isLoading = false;

  Future<void> _onLoadRequested(CartTableLoadRequested event, Emitter<CartTableState> emit) async {
    final port = _tablePort;
    if (port == null || _isLoading || state.scene != null) {
      return;
    }
    _isLoading = true;
    final result = await port.loadScene();
    _isLoading = false;
    if (isClosed) {
      return;
    }
    if (result case Ok<CartTableScene>(:final value)) {
      emit(CartTableState(scene: value));
    }
  }
}

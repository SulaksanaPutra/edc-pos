import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';

final class CartTableState extends Equatable {
  const CartTableState({this.scene});

  final CartTableScene? scene;

  @override
  List<Object?> get props => <Object?>[scene];
}

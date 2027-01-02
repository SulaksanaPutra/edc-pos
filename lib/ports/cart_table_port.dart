import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class CartTablePort {
  Future<Result<CartTableScene>> loadScene();
}

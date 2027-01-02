import 'dart:ui';

import 'package:equatable/equatable.dart';

final class CartTablePlacement extends Equatable {
  const CartTablePlacement({required this.lineId, required this.rect});

  final String lineId;
  final Rect rect;

  @override
  List<Object?> get props => <Object?>[lineId, rect];
}

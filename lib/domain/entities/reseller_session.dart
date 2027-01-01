import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/operator.dart';

final class ResellerSession extends Equatable {
  const ResellerSession({required this.reseller, required this.accessToken});

  final Operator reseller;
  final String accessToken;

  @override
  bool get stringify => false;

  @override
  List<Object?> get props => <Object?>[reseller, accessToken];
}

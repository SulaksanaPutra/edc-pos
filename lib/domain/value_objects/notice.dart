import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';

@immutable
final class Notice extends Equatable {
  const Notice(this.code, {this.count = 0, this.name = '', this.amount = Money.zero});

  factory Notice.fromError(ResultError error) => Notice(
    NoticeCode.fromWire(error.code) ?? NoticeCode.genericFailure,
    name: error.subject,
    amount: error.amount,
  );

  final NoticeCode code;
  final int count;
  final String name;
  final Money amount;

  @override
  List<Object?> get props => <Object?>[code, count, name, amount];
}

import 'package:pos/domain/value_objects/notice.dart';

abstract class NoticeStrings {
  const NoticeStrings();

  String text(Notice notice);

  String amountText(Notice notice) => notice.amount?.format() ?? '';
}

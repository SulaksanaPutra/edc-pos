import 'package:pos/core/copy/strings/notice_strings.dart';
import 'package:pos/domain/value_objects/notice.dart';

extension NoticeText on NoticeStrings {
  String? maybeText(Notice? notice) => notice == null ? null : text(notice);
}

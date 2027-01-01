import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/booking_list_strings.dart';
import 'package:pos/core/copy/strings/booking_list_strings_en.dart';
import 'package:pos/core/copy/strings/booking_list_strings_id.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/core/copy/strings/boot_shift_strings_en.dart';
import 'package:pos/core/copy/strings/boot_shift_strings_id.dart';
import 'package:pos/core/copy/strings/common_strings.dart';
import 'package:pos/core/copy/strings/common_strings_en.dart';
import 'package:pos/core/copy/strings/common_strings_id.dart';
import 'package:pos/core/copy/strings/notice_strings.dart';
import 'package:pos/core/copy/strings/notice_strings_en.dart';
import 'package:pos/core/copy/strings/notice_strings_id.dart';
import 'package:pos/core/copy/strings/payment_strings.dart';
import 'package:pos/core/copy/strings/payment_strings_en.dart';
import 'package:pos/core/copy/strings/payment_strings_id.dart';
import 'package:pos/core/copy/strings/receipt_strings.dart';
import 'package:pos/core/copy/strings/receipt_strings_en.dart';
import 'package:pos/core/copy/strings/receipt_strings_id.dart';
import 'package:pos/core/copy/strings/register_strings.dart';
import 'package:pos/core/copy/strings/register_strings_en.dart';
import 'package:pos/core/copy/strings/register_strings_id.dart';
import 'package:pos/core/copy/strings/reseller_strings.dart';
import 'package:pos/core/copy/strings/reseller_strings_en.dart';
import 'package:pos/core/copy/strings/reseller_strings_id.dart';
import 'package:pos/core/copy/strings/scanner_strings.dart';
import 'package:pos/core/copy/strings/scanner_strings_en.dart';
import 'package:pos/core/copy/strings/scanner_strings_id.dart';
import 'package:pos/core/copy/strings/supervisor_strings.dart';
import 'package:pos/core/copy/strings/supervisor_strings_en.dart';
import 'package:pos/core/copy/strings/supervisor_strings_id.dart';
import 'package:pos/domain/enums/app_language.dart';

final class PosStrings extends ThemeExtension<PosStrings> {
  const PosStrings._({
    required this.language,
    required this.bookingList,
    required this.bootShift,
    required this.common,
    required this.notices,
    required this.payment,
    required this.receipt,
    required this.register,
    required this.reseller,
    required this.scanner,
    required this.supervisor,
  });

  factory PosStrings.forLanguage(AppLanguage language) => switch (language) {
    AppLanguage.english => english,
    AppLanguage.indonesian => indonesian,
  };

  static const PosStrings english = PosStrings._(
    language: AppLanguage.english,
    bookingList: BookingListStringsEn(),
    bootShift: BootShiftStringsEn(),
    common: CommonStringsEn(),
    notices: NoticeStringsEn(),
    payment: PaymentStringsEn(),
    receipt: ReceiptStringsEn(),
    register: RegisterStringsEn(),
    reseller: ResellerStringsEn(),
    scanner: ScannerStringsEn(),
    supervisor: SupervisorStringsEn(),
  );

  static const PosStrings indonesian = PosStrings._(
    language: AppLanguage.indonesian,
    bookingList: BookingListStringsId(),
    bootShift: BootShiftStringsId(),
    common: CommonStringsId(),
    notices: NoticeStringsId(),
    payment: PaymentStringsId(),
    receipt: ReceiptStringsId(),
    register: RegisterStringsId(),
    reseller: ResellerStringsId(),
    scanner: ScannerStringsId(),
    supervisor: SupervisorStringsId(),
  );

  final AppLanguage language;
  final BookingListStrings bookingList;
  final BootShiftStrings bootShift;
  final CommonStrings common;
  final NoticeStrings notices;
  final PaymentStrings payment;
  final ReceiptStrings receipt;
  final RegisterStrings register;
  final ResellerStrings reseller;
  final ScannerStrings scanner;
  final SupervisorStrings supervisor;

  @override
  PosStrings copyWith() => this;

  @override
  PosStrings lerp(covariant ThemeExtension<PosStrings>? other, double t) {
    if (other is! PosStrings) {
      return this;
    }
    return t < 0.5 ? this : other;
  }
}

extension PosStringsContext on BuildContext {
  PosStrings get strings => Theme.of(this).extension<PosStrings>() ?? PosStrings.english;
}

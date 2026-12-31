import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_status_labels.dart';

import 'support/store_money_fixtures.dart';

void main() {
  for (final language in AppLanguage.values) {
    final strings = PosStrings.forLanguage(language);

    test('${language.wireValue}: every notice, payment method, and status has text', () {
      for (final code in NoticeCode.values) {
        final text = strings.notices.text(
          Notice(code, count: 2, name: '3/8', amount: const Money(5000, idr)),
        );
        expect(text.trim(), isNotEmpty, reason: code.name);
      }
      for (final method in PaymentMethodKind.values) {
        expect(strings.common.paymentMethod(method), isNotEmpty);
      }
      for (final status in <TransactionStatus?>[null, ...TransactionStatus.values]) {
        expect(strings.supervisor.transactionStatus(status), isNotEmpty);
      }
    });
  }

  test('an unknown error code shows the general message, never the raw text', () {
    const error = ResultError(code: 'SOMETHING_NEW', message: 'java.net.SocketException: reset');
    final notice = Notice.fromError(error);
    expect(notice.code, NoticeCode.genericFailure);
    for (final language in AppLanguage.values) {
      final text = PosStrings.forLanguage(language).notices.maybeText(notice);
      expect(text, isNot(contains('Socket')));
    }
    expect(PosStrings.english.notices.maybeText(null), isNull);
  });

  for (final width in <int>[ReceiptPrintFormatter.width58mm, ReceiptPrintFormatter.width80mm]) {
    test('an Indonesian receipt fits $width characters', () {
      const strings = PosStrings.indonesian;
      final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
        strings: strings.receipt,
        orderId: 'ORD-1001',
        totalMinor: const Money(150000, idr),
        railLabel: strings.common.paymentMethod(PaymentMethodKind.cash),
        printCountBeforeIncrement: 1,
        lineWidth: width,
        items: const <OrderLineItem>[
          OrderLineItem(
            id: 'L1',
            orderId: 'ORD-1001',
            sku: 'KOPI-01',
            name: 'Kopi Susu Gula Aren Dengan Es Batu Dan Extra Shot',
            unitPriceMinor: Money(150000, idr),
            quantity: 1,
            lineTotalMinor: Money(150000, idr),
          ),
        ],
      );
      expect(lines.every((line) => line.length <= width), isTrue, reason: lines.join('\n'));
      expect(lines.join('\n'), contains('TUNAI'));
      expect(lines.join(' '), isNot(contains('Payment')));
    });
  }

  test('dates use the month names of the chosen language', () {
    final date = DateTime.utc(2026, 8, 17, 9, 5);
    String format(AppLanguage language) => DateTimeFormatter.formatDateTime(
      date,
      language: language,
      offsetOverride: const Duration(hours: 7),
    );
    expect(format(AppLanguage.english), '17 Aug 2026, 16:05 WIB');
    expect(format(AppLanguage.indonesian), '17 Agu 2026, 16:05 WIB');
  });
}

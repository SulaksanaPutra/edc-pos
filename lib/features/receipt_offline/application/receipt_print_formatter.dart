import 'package:pos/core/copy/strings/receipt_strings.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/value_objects/money.dart';

typedef ReceiptPayment = ({String label, Money amount});

abstract final class ReceiptPrintFormatter {
  static const int width58mm = 32;
  static const int width80mm = 48;
  static const String _defaultSeparator = '------------------------';

  static List<String> formatReceiptLines({
    required ReceiptStrings strings,
    required String orderId,
    required Money amountMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
    int? lineWidth,
  }) {
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(strings.printDuplicate);
    }
    lines
      ..add(strings.printReceiptTitle)
      ..add(strings.printOrder(orderId))
      ..add(strings.printRail(railLabel))
      ..add(strings.printTotalAmount(amountMinor.format()))
      ..add(strings.printStatusPaid);
    return _applyWidth(lines, lineWidth);
  }

  static List<String> formatItemizedReceiptLines({
    required ReceiptStrings strings,
    required String orderId,
    required Money totalMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
    TerminalConfig? terminalConfig,
    Order? order,
    List<OrderLineItem> items = const <OrderLineItem>[],
    List<ReceiptPayment> payments = const <ReceiptPayment>[],
    Booking? booking,
    String? maskedPan,
    String? approvalCode,
    Money? cashTenderedMinor,
    DateTime? timestamp,
    int? lineWidth,
  }) {
    final separator = _separatorFor(lineWidth);
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(strings.printDuplicate);
    }
    final storeName = terminalConfig?.storeName.trim() ?? '';
    lines.add(storeName.isNotEmpty ? storeName.toUpperCase() : strings.printReceiptTitle);

    final locationParts = <String>[
      if (terminalConfig != null && terminalConfig.registerLabel.trim().isNotEmpty)
        terminalConfig.registerLabel.trim(),
      if (terminalConfig != null && terminalConfig.terminalId.trim().isNotEmpty)
        terminalConfig.terminalId.trim(),
    ];
    if (locationParts.isNotEmpty) {
      lines.add(locationParts.join(' • '));
    }

    final time = timestamp ?? DateTime.now();
    final clock = DateTimeFormatter.formatTime(time);

    lines
      ..add(separator)
      ..add('${strings.printOrderNumber(orderId)} | $clock')
      ..add(separator);

    for (final item in items) {
      lines.add(
        '${item.quantity}x ${strings.itemName(item.sku, item.name)} | ${item.lineTotalMinor.format()}',
      );
    }

    if (items.isNotEmpty) {
      lines.add(separator);
    }

    final resellerBooking = order?.resellerBooking;
    if (resellerBooking != null) {
      if (booking != null) {
        lines.add(strings.printCheckIn(booking.bookingCode));
      }
      lines
        ..add('${strings.printGuest} | ${resellerBooking.guestName}')
        ..add(resellerBooking.scheduledTimeLabel)
        ..add(separator);
    }

    if (order != null) {
      lines.add('${strings.printSubtotal} | ${order.subtotalMinor.format()}');
      if (order.discountMinor.isPositive) {
        lines.add('${strings.printDiscount} | -${order.discountMinor.format()}');
      }
      if (order.taxMinor.isPositive) {
        lines.add('${order.tax.displayLabel} | ${order.taxMinor.format()}');
      }
      final depositPaidMinor = order.depositPaidMinor;
      if (depositPaidMinor != null && depositPaidMinor.isPositive) {
        final depositLabel = booking != null && booking.hasCredit
            ? strings.printCredit
            : strings.printDeposit;
        final bookingSuffix = booking != null
            ? ' (${booking.guestName} · ${booking.bookingCode})'
            : '';
        lines.add('$depositLabel$bookingSuffix | -${depositPaidMinor.format()}');
      }
      if (!order.cashRoundingMinor.isZero) {
        lines.add(
          '${strings.printRounding} | ${order.cashRoundingMinor.format(showPlusSign: true)}',
        );
      }
    }

    if (resellerBooking != null && resellerBooking.dueAtCheckInMinor.isPositive) {
      lines
        ..add('${strings.printTotal} | ${resellerBooking.totalMinor.format()}')
        ..add('${strings.printPaidLine} | ${totalMinor.format()}')
        ..add('${strings.printBalanceDue} | ${resellerBooking.dueAtCheckInMinor.format()}');
    } else {
      lines.add('${strings.printTotal} | ${totalMinor.format()}');
    }
    lines.add(separator);

    final panSuffix = (maskedPan != null && maskedPan.trim().isNotEmpty) ? ' $maskedPan' : '';
    lines.add('${strings.printPaid(railLabel.toUpperCase())}$panSuffix');
    for (final payment in payments) {
      lines.add('${payment.label} | ${payment.amount.format()}');
    }
    if (cashTenderedMinor != null) {
      lines
        ..add('${strings.printCashReceived} | ${cashTenderedMinor.format()}')
        ..add('${strings.printChange} | ${(cashTenderedMinor - totalMinor).format()}');
    }
    if (approvalCode != null && approvalCode.trim().isNotEmpty) {
      lines.add(strings.printApproval(approvalCode.trim()));
    }
    lines.add(strings.printThankYou);
    return _applyWidth(lines, lineWidth);
  }

  static List<String> formatBookingCheckInLines({
    required ReceiptStrings strings,
    required Booking booking,
    required int printCountBeforeIncrement,
    TerminalConfig? terminalConfig,
    DateTime? timestamp,
    int? lineWidth,
  }) {
    final separator = _separatorFor(lineWidth);
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(strings.printDuplicate);
    }
    final storeName = terminalConfig?.storeName.trim() ?? '';
    lines.add(storeName.isNotEmpty ? storeName.toUpperCase() : strings.printCheckInTitle);

    final locationParts = <String>[
      if (terminalConfig != null && terminalConfig.registerLabel.trim().isNotEmpty)
        terminalConfig.registerLabel.trim(),
      if (terminalConfig != null && terminalConfig.terminalId.trim().isNotEmpty)
        terminalConfig.terminalId.trim(),
    ];
    if (locationParts.isNotEmpty) {
      lines.add(locationParts.join(' • '));
    }

    final time = timestamp ?? DateTime.now();
    final clock = DateTimeFormatter.formatTime(time);

    lines
      ..add(separator)
      ..add('${strings.printCheckIn(booking.bookingCode)} | $clock')
      ..add(separator)
      ..add('${strings.printGuest} | ${booking.guestName}');

    final arrival = booking.scheduledTimeLabel?.trim() ?? '';
    if (arrival.isNotEmpty) {
      lines.add('${strings.printScheduled} | $arrival');
    }

    final note = booking.notes?.trim() ?? '';
    if (note.isNotEmpty) {
      lines.add('${strings.printNotes} | $note');
    }

    lines.add(separator);

    if (booking.totalAmountMinor.isPositive) {
      lines
        ..add('${strings.printTotalLine} | ${booking.totalAmountMinor.format()}')
        ..add('${strings.printPaidLine} | ${booking.paidAmountMinor.format()}')
        ..add('${strings.printBalanceDue} | ${booking.remainingBalanceMinor.format()}')
        ..add(separator);
    }

    lines
      ..add(strings.printCheckedIn)
      ..add(strings.printThankYou);
    return _applyWidth(lines, lineWidth);
  }

  static String _separatorFor(int? lineWidth) {
    if (lineWidth == null) {
      return _defaultSeparator;
    }
    final effectiveWidth = lineWidth.clamp(16, 64);
    return '-' * effectiveWidth;
  }

  static List<String> _applyWidth(List<String> lines, int? lineWidth) {
    if (lineWidth == null) {
      return lines;
    }
    final effectiveWidth = lineWidth.clamp(16, 64);
    final wrapped = <String>[];
    for (final line in lines) {
      if (line.length <= effectiveWidth) {
        wrapped.add(line);
        continue;
      }
      var remaining = line;
      while (remaining.length > effectiveWidth) {
        final splitIndex = remaining.lastIndexOf(' ', effectiveWidth);
        if (splitIndex > 0) {
          wrapped.add(remaining.substring(0, splitIndex).trimRight());
          remaining = remaining.substring(splitIndex + 1).trimLeft();
        } else {
          wrapped.add(remaining.substring(0, effectiveWidth));
          remaining = remaining.substring(effectiveWidth);
        }
      }
      if (remaining.isNotEmpty) {
        wrapped.add(remaining);
      }
    }
    return wrapped;
  }
}

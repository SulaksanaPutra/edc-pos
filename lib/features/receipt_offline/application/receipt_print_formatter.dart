import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

class ReceiptPrintFormatter {
  const ReceiptPrintFormatter._();

  static const String duplicateHeader = '*** DUPLICATE COPY / REPRINT ***';
  static const int width58mm = 32;
  static const int width80mm = 48;
  static const String _defaultSeparator = '------------------------';

  static List<String> formatReceiptLines({
    required String orderId,
    required int amountMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
    int? lineWidth,
  }) {
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(duplicateHeader);
    }
    lines
      ..add('POS RECEIPT')
      ..add('ORDER: $orderId')
      ..add('RAIL: $railLabel')
      ..add('TOTAL IDR: $amountMinor')
      ..add('STATUS: PAID');
    return _applyWidth(lines, lineWidth);
  }

  static List<String> formatItemizedReceiptLines({
    required String orderId,
    required int totalMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
    TerminalConfig? terminalConfig,
    Order? order,
    List<OrderLineItem> items = const <OrderLineItem>[],
    Booking? booking,
    String? maskedPan,
    String? approvalCode,
    int depositPaidMinor = 0,
    DateTime? timestamp,
    int? lineWidth,
  }) {
    final separator = _separatorFor(lineWidth);
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(duplicateHeader);
    }
    final storeName = terminalConfig?.storeName.trim() ?? '';
    lines.add(storeName.isNotEmpty ? storeName.toUpperCase() : 'POS RECEIPT');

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
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');

    lines
      ..add(separator)
      ..add('Order #$orderId | $hh:$mm')
      ..add(separator);

    for (final item in items) {
      lines.add('${item.quantity}x ${item.name} | ${IdrFormatter.format(item.lineTotalMinor)}');
    }

    if (items.isNotEmpty) {
      lines.add(separator);
    }

    if (order != null) {
      lines.add('Subtotal | ${IdrFormatter.format(order.subtotalMinor)}');
      if (order.discountMinor > 0) {
        lines.add('Discount | -${IdrFormatter.format(order.discountMinor)}');
      }
      if (order.taxMinor > 0) {
        lines.add('Tax (11%) | ${IdrFormatter.format(order.taxMinor)}');
      }
      if (depositPaidMinor > 0) {
        final bookingSuffix = booking != null
            ? ' (${booking.guestName} · ${booking.bookingCode})'
            : '';
        lines.add('Deposit Paid$bookingSuffix | -${IdrFormatter.format(depositPaidMinor)}');
      }
    }

    lines
      ..add('TOTAL | ${IdrFormatter.format(totalMinor)}')
      ..add(separator);

    final panSuffix = (maskedPan != null && maskedPan.trim().isNotEmpty) ? ' $maskedPan' : '';
    lines.add('PAID: ${railLabel.toUpperCase()}$panSuffix');
    if (approvalCode != null && approvalCode.trim().isNotEmpty) {
      lines.add('APPROVAL CODE: ${approvalCode.trim()}');
    }
    lines.add('Thank you for visiting!');
    return _applyWidth(lines, lineWidth);
  }

  static List<String> formatBookingCheckInLines({
    required Booking booking,
    required int printCountBeforeIncrement,
    TerminalConfig? terminalConfig,
    DateTime? timestamp,
    int? lineWidth,
  }) {
    final separator = _separatorFor(lineWidth);
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(duplicateHeader);
    }
    final storeName = terminalConfig?.storeName.trim() ?? '';
    lines.add(storeName.isNotEmpty ? storeName.toUpperCase() : 'CHECK-IN PASS');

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
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');

    lines
      ..add(separator)
      ..add('Check-In #${booking.bookingCode} | $hh:$mm')
      ..add(separator)
      ..add('Guest | ${booking.guestName}');

    final arrival = booking.scheduledTimeLabel?.trim() ?? '';
    if (arrival.isNotEmpty) {
      lines.add('Scheduled | $arrival');
    }

    final note = booking.notes?.trim() ?? '';
    if (note.isNotEmpty) {
      lines.add('Notes | $note');
    }

    lines.add(separator);

    if (booking.totalAmountMinor > 0) {
      lines
        ..add('Total | ${IdrFormatter.format(booking.totalAmountMinor)}')
        ..add('Paid | ${IdrFormatter.format(booking.paidAmountMinor)}')
        ..add('Balance Due | ${IdrFormatter.format(booking.remainingBalanceMinor)}')
        ..add(separator);
    }

    lines
      ..add('STATUS: CHECKED IN')
      ..add('Thank you for visiting!');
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

import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

class ReceiptPrintFormatter {
  const ReceiptPrintFormatter._();

  static const String duplicateHeader = '*** DUPLICATE COPY / REPRINT ***';

  static List<String> formatReceiptLines({
    required String orderId,
    required int amountMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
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
    return lines;
  }

  static List<String> formatItemizedReceiptLines({
    required String orderId,
    required int totalMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
    TerminalConfig? terminalConfig,
    Order? order,
    List<OrderLineItem> items = const <OrderLineItem>[],
    String? maskedPan,
    String? approvalCode,
    DateTime? timestamp,
  }) {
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
      ..add('------------------------')
      ..add('Order #$orderId | $hh:$mm')
      ..add('------------------------');

    for (final item in items) {
      lines.add('${item.quantity}x ${item.name} | ${IdrFormatter.format(item.lineTotalMinor)}');
    }

    if (items.isNotEmpty) {
      lines.add('------------------------');
    }

    if (order != null) {
      lines.add('Subtotal | ${IdrFormatter.format(order.subtotalMinor)}');
      if (order.discountMinor > 0) {
        lines.add('Discount | -${IdrFormatter.format(order.discountMinor)}');
      }
      if (order.taxMinor > 0) {
        lines.add('Tax (11%) | ${IdrFormatter.format(order.taxMinor)}');
      }
    }

    lines
      ..add('TOTAL | ${IdrFormatter.format(totalMinor)}')
      ..add('------------------------');

    final panSuffix = (maskedPan != null && maskedPan.trim().isNotEmpty) ? ' $maskedPan' : '';
    lines.add('PAID: ${railLabel.toUpperCase()}$panSuffix');
    if (approvalCode != null && approvalCode.trim().isNotEmpty) {
      lines.add('APPROVAL CODE: ${approvalCode.trim()}');
    }
    lines.add('Thank you for visiting!');
    return lines;
  }

  static List<String> formatBookingCheckInLines({
    required Booking booking,
    required int printCountBeforeIncrement,
    TerminalConfig? terminalConfig,
    DateTime? timestamp,
  }) {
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
      ..add('------------------------')
      ..add('Check-In #${booking.bookingCode} | $hh:$mm')
      ..add('------------------------')
      ..add('Guest | ${booking.guestName}');

    final arrival = booking.scheduledTimeLabel?.trim() ?? '';
    if (arrival.isNotEmpty) {
      lines.add('Scheduled | $arrival');
    }

    final note = booking.notes?.trim() ?? '';
    if (note.isNotEmpty) {
      lines.add('Notes | $note');
    }

    lines.add('------------------------');

    if (booking.totalAmountMinor > 0) {
      lines
        ..add('Total | ${IdrFormatter.format(booking.totalAmountMinor)}')
        ..add('Paid | ${IdrFormatter.format(booking.paidAmountMinor)}')
        ..add('Balance Due | ${IdrFormatter.format(booking.remainingBalanceMinor)}')
        ..add('------------------------');
    }

    lines
      ..add('STATUS: CHECKED IN')
      ..add('Thank you for visiting!');
    return lines;
  }
}

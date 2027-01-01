import 'package:pos/core/copy/strings/receipt_strings.dart';

final class ReceiptStringsEn extends ReceiptStrings {
  const ReceiptStringsEn();

  @override
  String get paymentConfirmed => 'Payment Confirmed';

  @override
  String get printReceipt => 'Print Receipt';

  @override
  String get reprintReceipt => 'Reprint Receipt';

  @override
  String get digitalReceipt => 'Digital Receipt';

  @override
  String get startNewOrder => 'Start New Order';

  @override
  String get startNewSale => 'Start New Sale';

  @override
  String sendVia(String channel) => 'Send via $channel';

  @override
  String sentTo(String destination, String channel) => 'Receipt sent to $destination via $channel.';

  @override
  String get sending => 'Sending...';

  @override
  String get sendReceipt => 'Send Receipt';

  @override
  String get whatsappNumber => 'WhatsApp number';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get emailAddress => 'Email address';

  @override
  String get phoneHint => 'e.g. +628123456789';

  @override
  String get emailHint => 'e.g. customer@example.com';

  @override
  String printerFault(String fault) => 'Printer fault: $fault';

  @override
  String get paperOk => 'Paper OK';

  @override
  String get paperOut => 'Paper Out';

  @override
  String get lidOpen => 'Lid Open';

  @override
  String get lowBattery => 'Low Battery';

  @override
  String get bluetoothTimeout => 'Bluetooth Timeout';

  @override
  String get printerOutOfPaper => 'Printer Out of Paper';

  @override
  String get printerLidOpen => 'Printer Lid Open';

  @override
  String get printerLowBattery => 'Printer Low Battery';

  @override
  String get printerTimedOut => 'Printer Connection Timed Out';

  @override
  String get paymentSaved => 'Payment is saved. Reprint a duplicate copy or start the next sale.';

  @override
  String get retryPrint => 'Retry Print (Duplicate Copy)';

  @override
  String get switchPrinter => 'Switch Printer';

  @override
  String get queueForLater => 'Queue for Later';

  @override
  String get switchThermalPrinter => 'Switch Thermal Printer';

  @override
  String get loadingPrinters => 'Loading printers...';

  @override
  String get printersFailed => 'Unable to load printers';

  @override
  String get noPrinters => 'No printers configured';

  @override
  String get reprint => 'Reprint';

  @override
  String get switchAndReprint => 'Switch & Reprint';

  @override
  String get offlineQueue => 'Offline Payment Queue';

  @override
  String get waitingToSync => 'Waiting to Sync';

  @override
  String get totalAmount => 'Total Amount';

  @override
  String queuedTab(int count) => 'Queued ($count)';

  @override
  String declinedTab(int count) => 'Declined ($count)';

  @override
  String declinedTitle(int count) =>
      count == 1 ? '1 Declined Payment Needs Review' : '$count Declined Payments Need Review';

  @override
  String get noDeclined => 'No Declined Payments';

  @override
  String get declinedMessage => 'Ask a supervisor to review declined payments.';

  @override
  String get allSynced => 'All synced payments went through.';

  @override
  String queuedMessage(int count) => count == 1
      ? '1 payment waiting to sync. It expires after 4 hours.'
      : '$count payments waiting to sync. They expire after 4 hours.';

  @override
  String get noQueued => 'No payments waiting to sync.';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get printDuplicate => '*** DUPLICATE COPY / REPRINT ***';

  @override
  String get printReceiptTitle => 'POS RECEIPT';

  @override
  String get printCheckInTitle => 'CHECK-IN PASS';

  @override
  String printOrder(String id) => 'ORDER: $id';

  @override
  String printRail(String method) => 'RAIL: $method';

  @override
  String printTotalAmount(String amount) => 'TOTAL: $amount';

  @override
  String get printStatusPaid => 'STATUS: PAID';

  @override
  String get printDeposit => 'Deposit Paid';

  @override
  String get printCredit => 'Booking Credit';

  @override
  String get printTotal => 'TOTAL';

  @override
  String get printRounding => 'Rounding';

  @override
  String get printCashReceived => 'Cash received';

  @override
  String get printChange => 'Change';

  @override
  String printPaid(String method) => 'PAID: $method';

  @override
  String printApproval(String code) => 'APPROVAL CODE: $code';

  @override
  String get printThankYou => 'Thank you for visiting!';

  @override
  String printCheckIn(String code) => 'Check-In #$code';

  @override
  String get printGuest => 'Guest';

  @override
  String get printScheduled => 'Scheduled';

  @override
  String get printNotes => 'Notes';

  @override
  String get printPaidLine => 'Paid';

  @override
  String get printBalanceDue => 'Balance Due';

  @override
  String get printCheckedIn => 'STATUS: CHECKED IN';

  @override
  String itemName(String sku, String name) => name;

  @override
  String printOrderNumber(String id) => 'Order #$id';

  @override
  String get printSubtotal => 'Subtotal';

  @override
  String get printTotalLine => 'Total';

  @override
  String get printDiscount => 'Discount';
}

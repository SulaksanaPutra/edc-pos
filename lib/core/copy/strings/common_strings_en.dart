import 'package:pos/core/copy/strings/common_strings.dart';

final class CommonStringsEn extends CommonStrings {
  const CommonStringsEn();

  @override
  String get cancel => 'Cancel';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get done => 'Done';

  @override
  String get add => 'Add';

  @override
  String get apply => 'Apply';

  @override
  String get find => 'Find';

  @override
  String get clear => 'Clear';

  @override
  String get total => 'Total';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get amount => 'Amount';

  @override
  String get retry => 'Retry';

  @override
  String get tryAgain => 'Try Again';

  @override
  String get cash => 'Cash';

  @override
  String get qris => 'QRIS';

  @override
  String get virtualAccount => 'Virtual Account';

  @override
  String get edcCard => 'EDC Card';

  @override
  String get splitTender => 'Split Tender';

  @override
  String get nothingDue => 'No Payment Due';

  @override
  String get scanWord => 'Scan';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get status => 'Status';

  @override
  String get systemReady => 'System Ready';

  @override
  String get printer => 'Printer';

  @override
  String cashierLine(String register, String cashier) => '$register · Cashier: $cashier';

  @override
  String resellerLine(String register, String reseller) => '$register · Reseller: $reseller';

  @override
  String terminalCashierLine(String terminal, String cashier) =>
      'Terminal $terminal · Cashier: $cashier';

  @override
  String get systemFault => 'System fault';

  @override
  String get systemAlert => 'System alert';

  @override
  String exceptions(int count) => count == 1 ? '1 Exception' : '$count Exceptions';

  @override
  String offlineQueued(int count) => 'Offline · $count Queued';

  @override
  String get backLocked => 'Back locked during payment';

  @override
  String stepOf(int step, int total) => 'Step $step of $total';

  @override
  String batchLabel(int number, {required bool isOpen}) =>
      'Batch #$number · ${isOpen ? 'Open' : 'Settled'}';

  @override
  String get register => 'Register';

  @override
  String get backToRegister => 'Back to Register';

  @override
  String navigationTabs(String title) => '$title navigation tabs';

  @override
  String openStatusMenu(String label) => '$label, open status menu';

  @override
  String openStatusMenuCount(String label, int count) =>
      '$label, $count status items, open status menu';

  @override
  String get clearPasscode => 'Clear passcode';

  @override
  String get tripleZero => 'Triple zero';

  @override
  String get doubleZero => 'Double zero';

  @override
  String get storeNotReadyTitle => 'Store Settings Not Loaded';

  @override
  String get storeNotReadyMessage =>
      'Currency and tax are not available yet, so sales are paused. Check the internet connection, then try again.';

  @override
  String get plus => 'Plus';

  @override
  String get backspace => 'Backspace';

  @override
  String get selectAnOption => 'Select an option';

  @override
  String get closeOptions => 'Close options';

  @override
  String get passcode => 'Passcode';

  @override
  String digitsEntered(String label, int count, int total) =>
      '$label: $count of $total digits entered';

  @override
  String get searchItemsHint => 'Search items or SKU';

  @override
  String get scanCode => 'Scan barcode or QR code';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get qrExpired => 'QR Code Expired';

  @override
  String get scannableQr => 'Scannable QR code';

  @override
  String decreaseQuantity(String item) => 'Decrease quantity for $item';

  @override
  String increaseQuantity(String item) => 'Increase quantity for $item';

  @override
  String quantityOf(String item, int count) => 'Quantity for $item: $count';

  @override
  String hoursMinutes(int hours, String minutes) => '${hours}h ${minutes}m';

  @override
  String minutesSeconds(int minutes, String seconds) => '${minutes}m ${seconds}s';

  @override
  String secondsShort(int seconds) => '${seconds}s';

  @override
  String order(String id) => 'Order $id';

  @override
  String orderNumber(String id) => 'Order #$id';

  @override
  String get terminalLabel => 'Terminal';

  @override
  String get language => 'Language';

  @override
  String get changeLanguage => 'Change language';

  @override
  String get languageNotSaved => 'Language changed, but it could not be saved on this terminal.';

  @override
  String get ledgerEmpty => 'No ledger entries recorded yet.';

  @override
  String get ledgerBalanced => 'Balanced';

  @override
  String get ledgerUnbalanced => 'Unbalanced Ledger Alert';

  @override
  String get ledgerNetDelta => 'Net Delta';

  @override
  String get ledgerSeq => 'Seq';

  @override
  String get ledgerAccount => 'Account (DR -> CR)';

  @override
  String get ledgerAmount => 'Amount';

  @override
  String get ledgerHash => 'Cryptographic Hash';

  @override
  String get routeList => 'Navigation Routes';

  @override
  String get routeBoot => 'Boot';

  @override
  String get routeRegister => 'Register';

  @override
  String get routePayment => 'Payment';

  @override
  String get routeReceipt => 'Receipt';

  @override
  String get routeSupervisor => 'Supervisor';

  @override
  String get routeLocked => 'Payment in progress';

  @override
  String get routeUnavailable => 'Page Not Available';

  @override
  String get routeUnavailableMessage => 'This page could not be opened. Go back and try again.';

  @override
  String get appNotSetUpTitle => 'This App Is Not Set Up';

  @override
  String get appNotSetUpMessage =>
      'No store is assigned to this app, so it cannot be used. '
      'Please contact support to install the correct version.';
}

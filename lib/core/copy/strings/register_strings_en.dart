import 'package:pos/core/copy/strings/register_strings.dart';

final class RegisterStringsEn extends RegisterStrings {
  const RegisterStringsEn();

  @override
  String heldCount(int count) => 'Held ($count)';

  @override
  String openHeldOrders(int count) => 'Open held orders, $count held';

  @override
  String welcomeTo(String store) => 'Welcome to $store';

  @override
  String get needHelp => 'Need Help';

  @override
  String get selfCheckout => 'Self-Checkout';

  @override
  String get guest => 'Guest';

  @override
  String heldAt(String time) => 'Held $time';

  @override
  String get keep => 'Keep';

  @override
  String get discard => 'Discard';

  @override
  String get confirmDiscard => 'Confirm Discard';

  @override
  String get resumeOrder => 'Resume Order';

  @override
  String get bookingCode => 'Booking Code';

  @override
  String get arrivalTime => 'Arrival Time';

  @override
  String get depositPaid => 'Deposit Paid';

  @override
  String get balanceDue => 'Balance Due';

  @override
  String get bookingCredit => 'Booking Credit';

  @override
  String creditLeft(String amount) => 'Credit left: $amount';

  @override
  String get addCreditToBill => 'Add Credit to Bill';

  @override
  String creditAdded(String guest) => 'Credit added for $guest';

  @override
  String bookingAlreadyHeld(String code) => '$code is already on a held order.';

  @override
  String get closeBill => 'Close Bill';

  @override
  String removeItemNamed(String name) => 'Remove Item $name';

  @override
  String get removeItem => 'Remove Item';

  @override
  String get allItems => 'All items';

  @override
  String moreItems(int count) => '+$count more';

  @override
  String get helpItemWontScan => "Item Won't Scan";

  @override
  String get helpPayment => 'Payment Help';

  @override
  String get helpOther => 'Anything Else';

  @override
  String get assistanceTitle => 'Attendant Assistance Needed';

  @override
  String get helpComingTitle => 'Help Is on the Way';

  @override
  String get helpComingMessage => 'An attendant has been notified. Please wait here.';

  @override
  String get callAgain => 'Call Store Attendant Again';

  @override
  String callAgainIn(int seconds) => 'Call Again in ${seconds}s';

  @override
  String get helpPrompt => 'Tell us what you need help with.';

  @override
  String get callAttendant => 'Call Store Attendant';

  @override
  String get staffLogin => 'Staff Login';

  @override
  String get returnToBasket => 'Return to Basket';

  @override
  String get checkedIn => 'Checked In';

  @override
  String get proceedToPayment => 'Proceed to Payment';

  @override
  String get scanAnother => 'Scan Another Code';

  @override
  String get confirmCheckIn => 'Confirm Check-In';

  @override
  String get alreadyCheckedIn => 'Already Checked In';

  @override
  String get bookingCancelled => 'Booking Cancelled';

  @override
  String get bookingExpired => 'Booking Expired';

  @override
  String get bookingUnavailable => 'Booking Unavailable';

  @override
  String get alreadyCheckedInMessage => 'This pass has already been redeemed at the door.';

  @override
  String get bookingCancelledMessage => 'This booking was cancelled and cannot be redeemed.';

  @override
  String get bookingExpiredMessage => 'This booking has expired. Please ask staff for assistance.';

  @override
  String get askStaff => 'Please ask staff for assistance.';

  @override
  String itemCount(int count) => count == 1 ? '1 item' : '$count items';

  @override
  String get holdOrder => 'Hold Order';

  @override
  String get cartEmptyTitle => 'Cart is empty';

  @override
  String get cartEmptyMessage => 'Add items to the current order before placing it on hold.';

  @override
  String get optionalNote => 'Optional note';

  @override
  String get holdNoteHint => 'e.g., Table 4 waiting for friend';

  @override
  String get scanProductTitle => 'Scan Product Barcode';

  @override
  String get skuFallback => 'Enter SKU manually below.';

  @override
  String get scannerReady => 'Continuous 1D/2D SKU Scanner Ready';

  @override
  String get scannerHint => 'Scan multiple items back-to-back without closing.';

  @override
  String addedOne(String name) => '$name · +1 Added';

  @override
  String skuLine(String sku) => 'SKU: $sku';

  @override
  String skuNotFound(String sku) => 'SKU not found: $sku';

  @override
  String get skuNotFoundHint => 'Check the barcode or enter a valid catalog SKU.';

  @override
  String get manualSku => 'Manual SKU';

  @override
  String get skuHint => 'e.g., BEV-001';

  @override
  String doneScanningCount(int count) => 'Done Scanning ($count added)';

  @override
  String openCount(int count) => '$count open';

  @override
  String get calculationDetails => 'Calculation Details';

  @override
  String get discount => 'Discount';

  @override
  String get afterDiscount => 'After Discount';

  @override
  String get rounding => 'Rounding';

  @override
  String get serviceFee => 'Service Fee';

  @override
  String get accountDetails => 'Account Details';

  @override
  String addItem(String name) => 'Add $name';

  @override
  String addItemIn(String name, String category) => 'Add $name, $category';

  @override
  String inCart(int count) => '$count in cart';

  @override
  String get bookingPass => 'Booking Pass';

  @override
  String get bookingScanHint => 'Scan with your phone to load your booking pass';

  @override
  String get bookingLookupFailed => 'Booking Lookup Failed';

  @override
  String get orEnterBooking => 'Or enter booking code';

  @override
  String get bookingHint => 'e.g., BK-7F4K-9M2P';

  @override
  String get refreshQr => 'Refresh QR';

  @override
  String get customKeypadTitle => 'Custom Amount Keypad';

  @override
  String get noMatchTitle => 'No matching items found';

  @override
  String get noCatalogTitle => 'No catalog items available';

  @override
  String get noMatchMessage => 'Try another name or SKU, or clear the search filter.';

  @override
  String get noCatalogMessage => 'Check catalog synchronization in System Diagnostics.';

  @override
  String get clearSearch => 'Clear Search';

  @override
  String get cashierSession => 'Cashier Session';

  @override
  String uptime(String role, String uptime) => '$role · $uptime uptime';

  @override
  String shiftSince(String role, String shift, String time) => '$role · Shift $shift (since $time)';

  @override
  String get openingFloat => 'Opening Float';

  @override
  String get exitSelfCheckout => 'Exit Self-Checkout (Staff Login)';

  @override
  String get lockTerminal => 'Lock / Switch Cashier';

  @override
  String get supervisorEod => 'Supervisor & EOD';

  @override
  String get systemDiagnostics => 'System Diagnostics';

  @override
  String get closeSessionMenu => 'Close session menu';

  @override
  String get boot => 'Boot';

  @override
  String couponWithCode(String label, String code) => '$label ($code)';

  @override
  String removeCoupon(String code) => 'Remove coupon $code';

  @override
  String minSpend(String amount) => 'Min $amount';

  @override
  String get applyCouponAction => 'Apply coupon';

  @override
  String get discount10 => 'Discount (10%)';

  @override
  String taxTooltip(String tax) => '$tax breakdown';

  @override
  String taxInfo(String tax) => '$tax breakdown info';

  @override
  String get customItem => 'Custom Item';

  @override
  String addAmount(String amount) => 'Add $amount to Order';

  @override
  String get addToOrder => 'Add to Order';

  @override
  String get customAmountTitle => 'Custom Item Amount';

  @override
  String get customNote => 'Custom item note (optional)';

  @override
  String get customNoteHint => 'e.g., Catering Deposit';

  @override
  String get applyCoupon => 'Apply Coupon';

  @override
  String get couponScanHint => 'Scan with your phone to apply a coupon';

  @override
  String get couponNotApplied => 'Coupon Not Applied';

  @override
  String get orEnterCoupon => 'Or enter coupon code';

  @override
  String get couponCode => 'Coupon code';

  @override
  String get couponHint => 'e.g., MEMBER10';

  @override
  String get autoParkedNote => 'Auto-parked on resume';

  @override
  String get closeHeldOrders => 'Close Held Orders';

  @override
  String get heldOrders => 'Held Orders';

  @override
  String heldOrdersCount(int count) => 'Held Orders ($count)';

  @override
  String get noHeldTitle => 'No held orders';

  @override
  String get noHeldMessage => 'Use Hold Order on the register to save a cart for later.';

  @override
  String itemName(String sku, String name) => name;

  @override
  String get notProvisioned => 'Terminal is not provisioned for self-checkout yet.';

  @override
  String get unlockStaffSummary => 'Enter a Supervisor PIN to unlock staff controls.';

  @override
  String get elevationTitle => 'Supervisor Elevation Required';

  @override
  String get elevationSummary => 'Enter a Supervisor PIN to access Supervisor Console & EOD.';
}

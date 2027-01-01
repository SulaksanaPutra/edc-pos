import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/domain/enums/access_mode.dart';

final class RegisterModePolicy {
  const RegisterModePolicy({
    required this.showOrderNumber,
    required this.canHoldOrders,
    required this.canSplitPayment,
    required this.canUseCustomKeypad,
    required this.canViewTaxBreakdown,
    required this.canCloseWithNothingDue,
    required this.cartTitle,
    required this.clearCartLabel,
    required this.primaryCheckoutLabel,
    required this.mobileDockLabel,
    required this.emptyCartTitle,
    required this.emptyCartMessage,
    required this.searchHint,
  });

  factory RegisterModePolicy.fromAccessMode(AccessMode mode, {PosCopy? copy}) {
    if (copy == null) {
      return switch (mode) {
        AccessMode.cashierAdmin => cashierAdmin,
        AccessMode.selfCheckout => selfCheckout,
        AccessMode.reseller => reseller,
      };
    }
    return switch (mode) {
      AccessMode.cashierAdmin => RegisterModePolicy(
        showOrderNumber: true,
        canHoldOrders: true,
        canSplitPayment: true,
        canUseCustomKeypad: true,
        canViewTaxBreakdown: true,
        canCloseWithNothingDue: true,
        cartTitle: copy.cartTitle,
        clearCartLabel: copy.clearCartLabel,
        primaryCheckoutLabel: copy.chargeLabel,
        mobileDockLabel: copy.mobileDockLabel,
        emptyCartTitle: copy.emptyCartTitle,
        emptyCartMessage: copy.emptyCartMessage,
        searchHint: copy.searchHint,
      ),
      AccessMode.selfCheckout => RegisterModePolicy(
        showOrderNumber: false,
        canHoldOrders: false,
        canSplitPayment: false,
        canUseCustomKeypad: false,
        canViewTaxBreakdown: false,
        canCloseWithNothingDue: true,
        cartTitle: copy.selfCheckoutCartTitle,
        clearCartLabel: copy.selfCheckoutClearCartLabel,
        primaryCheckoutLabel: copy.selfCheckoutChargeLabel,
        mobileDockLabel: copy.selfCheckoutMobileDockLabel,
        emptyCartTitle: copy.selfCheckoutEmptyCartTitle,
        emptyCartMessage: copy.selfCheckoutEmptyCartMessage,
        searchHint: copy.selfCheckoutSearchHint,
      ),
      AccessMode.reseller => RegisterModePolicy(
        showOrderNumber: true,
        canHoldOrders: false,
        canSplitPayment: false,
        canUseCustomKeypad: false,
        canViewTaxBreakdown: true,
        canCloseWithNothingDue: false,
        cartTitle: copy.cartTitle,
        clearCartLabel: copy.clearCartLabel,
        primaryCheckoutLabel: copy.chargeLabel,
        mobileDockLabel: copy.mobileDockLabel,
        emptyCartTitle: copy.emptyCartTitle,
        emptyCartMessage: copy.resellerEmptyCartMessage,
        searchHint: copy.searchHint,
      ),
    };
  }

  static const RegisterModePolicy cashierAdmin = RegisterModePolicy(
    showOrderNumber: true,
    canHoldOrders: true,
    canSplitPayment: true,
    canUseCustomKeypad: true,
    canViewTaxBreakdown: true,
    canCloseWithNothingDue: true,
    cartTitle: 'Current Order',
    clearCartLabel: 'Clear Cart',
    primaryCheckoutLabel: 'Charge',
    mobileDockLabel: 'Review Cart',
    emptyCartTitle: 'No items in cart',
    emptyCartMessage: 'Select a product or enter a custom amount to start an order.',
    searchHint: 'Search items or SKU',
  );

  static const RegisterModePolicy selfCheckout = RegisterModePolicy(
    showOrderNumber: false,
    canHoldOrders: false,
    canSplitPayment: false,
    canUseCustomKeypad: false,
    canViewTaxBreakdown: false,
    canCloseWithNothingDue: true,
    cartTitle: 'Your Basket',
    clearCartLabel: 'Start Over',
    primaryCheckoutLabel: 'Pay Now',
    mobileDockLabel: 'View Basket & Pay',
    emptyCartTitle: 'Scan your first item to begin',
    emptyCartMessage: 'Scan a barcode or tap an item on the left to add it to your basket.',
    searchHint: 'Search items or scan barcode',
  );

  static const RegisterModePolicy reseller = RegisterModePolicy(
    showOrderNumber: true,
    canHoldOrders: false,
    canSplitPayment: false,
    canUseCustomKeypad: false,
    canViewTaxBreakdown: true,
    canCloseWithNothingDue: false,
    cartTitle: 'Current Order',
    clearCartLabel: 'Clear Cart',
    primaryCheckoutLabel: 'Charge',
    mobileDockLabel: 'Review Cart',
    emptyCartTitle: 'No items in cart',
    emptyCartMessage: 'Select a product to start an order.',
    searchHint: 'Search items or SKU',
  );

  final bool showOrderNumber;
  final bool canHoldOrders;
  final bool canSplitPayment;
  final bool canUseCustomKeypad;
  final bool canViewTaxBreakdown;
  final bool canCloseWithNothingDue;
  final String cartTitle;
  final String clearCartLabel;
  final String primaryCheckoutLabel;
  final String mobileDockLabel;
  final String emptyCartTitle;
  final String emptyCartMessage;
  final String searchHint;
}

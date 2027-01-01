import 'package:flutter/material.dart';

final class PosCopy extends ThemeExtension<PosCopy> {
  const PosCopy({
    this.registerTitle = 'Register',
    this.cartTitle = 'Current Order',
    this.selfCheckoutCartTitle = 'Your Basket',
    this.clearCartLabel = 'Clear Cart',
    this.selfCheckoutClearCartLabel = 'Start Over',
    this.bookingNoun = 'Booking',
    this.holdOrderLabel = 'Hold Order',
    this.heldOrdersLabel = 'Held',
    this.splitPaymentLabel = 'Split Payment',
    this.chargeLabel = 'Charge',
    this.selfCheckoutChargeLabel = 'Pay Now',
    this.mobileDockLabel = 'Review Cart',
    this.selfCheckoutMobileDockLabel = 'View Basket & Pay',
    this.emptyCartTitle = 'No items in cart',
    this.emptyCartMessage = 'Select a product or enter a custom amount to start an order.',
    this.resellerEmptyCartMessage = 'Select a product to start an order.',
    this.selfCheckoutEmptyCartTitle = 'Scan your first item to begin',
    this.selfCheckoutEmptyCartMessage =
        'Scan a barcode or tap an item on the left to add it to your basket.',
    this.catalogTabLabel = 'Catalog',
    this.keypadTabLabel = 'Keypad',
    this.searchHint = 'Search items or SKU',
    this.selfCheckoutSearchHint = 'Search items or scan barcode',
    this.couponLabel = 'Coupon',
    this.scannerLabel = 'Scan',
    this.allCategoriesLabel = 'All Items',
    this.subtotalLabel = 'Subtotal',
    this.totalLabel = 'Total',
    this.paymentModalTitle = 'Choose Payment Method',
    this.selfCheckoutWelcomeSubtitle = 'Scan or tap your first item to begin',
  });

  static const PosCopy defaults = PosCopy();

  final String registerTitle;
  final String cartTitle;
  final String selfCheckoutCartTitle;
  final String clearCartLabel;
  final String selfCheckoutClearCartLabel;
  final String bookingNoun;
  final String holdOrderLabel;
  final String heldOrdersLabel;
  final String splitPaymentLabel;
  final String chargeLabel;
  final String selfCheckoutChargeLabel;
  final String mobileDockLabel;
  final String selfCheckoutMobileDockLabel;
  final String emptyCartTitle;
  final String emptyCartMessage;
  final String resellerEmptyCartMessage;
  final String selfCheckoutEmptyCartTitle;
  final String selfCheckoutEmptyCartMessage;
  final String catalogTabLabel;
  final String keypadTabLabel;
  final String searchHint;
  final String selfCheckoutSearchHint;
  final String couponLabel;
  final String scannerLabel;
  final String allCategoriesLabel;
  final String subtotalLabel;
  final String totalLabel;
  final String paymentModalTitle;
  final String selfCheckoutWelcomeSubtitle;

  @override
  PosCopy copyWith({
    String? registerTitle,
    String? cartTitle,
    String? selfCheckoutCartTitle,
    String? clearCartLabel,
    String? selfCheckoutClearCartLabel,
    String? bookingNoun,
    String? holdOrderLabel,
    String? heldOrdersLabel,
    String? splitPaymentLabel,
    String? chargeLabel,
    String? selfCheckoutChargeLabel,
    String? mobileDockLabel,
    String? selfCheckoutMobileDockLabel,
    String? emptyCartTitle,
    String? emptyCartMessage,
    String? resellerEmptyCartMessage,
    String? selfCheckoutEmptyCartTitle,
    String? selfCheckoutEmptyCartMessage,
    String? catalogTabLabel,
    String? keypadTabLabel,
    String? searchHint,
    String? selfCheckoutSearchHint,
    String? couponLabel,
    String? scannerLabel,
    String? allCategoriesLabel,
    String? subtotalLabel,
    String? totalLabel,
    String? paymentModalTitle,
    String? selfCheckoutWelcomeSubtitle,
  }) {
    return PosCopy(
      registerTitle: registerTitle ?? this.registerTitle,
      cartTitle: cartTitle ?? this.cartTitle,
      selfCheckoutCartTitle: selfCheckoutCartTitle ?? this.selfCheckoutCartTitle,
      clearCartLabel: clearCartLabel ?? this.clearCartLabel,
      selfCheckoutClearCartLabel: selfCheckoutClearCartLabel ?? this.selfCheckoutClearCartLabel,
      bookingNoun: bookingNoun ?? this.bookingNoun,
      holdOrderLabel: holdOrderLabel ?? this.holdOrderLabel,
      heldOrdersLabel: heldOrdersLabel ?? this.heldOrdersLabel,
      splitPaymentLabel: splitPaymentLabel ?? this.splitPaymentLabel,
      chargeLabel: chargeLabel ?? this.chargeLabel,
      selfCheckoutChargeLabel: selfCheckoutChargeLabel ?? this.selfCheckoutChargeLabel,
      mobileDockLabel: mobileDockLabel ?? this.mobileDockLabel,
      selfCheckoutMobileDockLabel: selfCheckoutMobileDockLabel ?? this.selfCheckoutMobileDockLabel,
      emptyCartTitle: emptyCartTitle ?? this.emptyCartTitle,
      emptyCartMessage: emptyCartMessage ?? this.emptyCartMessage,
      resellerEmptyCartMessage: resellerEmptyCartMessage ?? this.resellerEmptyCartMessage,
      selfCheckoutEmptyCartTitle: selfCheckoutEmptyCartTitle ?? this.selfCheckoutEmptyCartTitle,
      selfCheckoutEmptyCartMessage:
          selfCheckoutEmptyCartMessage ?? this.selfCheckoutEmptyCartMessage,
      catalogTabLabel: catalogTabLabel ?? this.catalogTabLabel,
      keypadTabLabel: keypadTabLabel ?? this.keypadTabLabel,
      searchHint: searchHint ?? this.searchHint,
      selfCheckoutSearchHint: selfCheckoutSearchHint ?? this.selfCheckoutSearchHint,
      couponLabel: couponLabel ?? this.couponLabel,
      scannerLabel: scannerLabel ?? this.scannerLabel,
      allCategoriesLabel: allCategoriesLabel ?? this.allCategoriesLabel,
      subtotalLabel: subtotalLabel ?? this.subtotalLabel,
      totalLabel: totalLabel ?? this.totalLabel,
      paymentModalTitle: paymentModalTitle ?? this.paymentModalTitle,
      selfCheckoutWelcomeSubtitle: selfCheckoutWelcomeSubtitle ?? this.selfCheckoutWelcomeSubtitle,
    );
  }

  @override
  PosCopy lerp(covariant ThemeExtension<PosCopy>? other, double t) {
    if (other is! PosCopy) {
      return this;
    }
    return t < 0.5 ? this : other;
  }
}

extension PosCopyContext on BuildContext {
  PosCopy get posCopy => Theme.of(this).extension<PosCopy>() ?? PosCopy.defaults;
}

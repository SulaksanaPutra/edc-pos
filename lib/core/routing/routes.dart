abstract final class Routes {
  static const String boot = '/boot';
  static const String register = '/register';
  static const String payment = '/payment';
  static const String receipt = '/receipt';
  static const String supervisor = '/supervisor';
  static const String resellerSales = '/reseller/sales';
  static const String chaos = '/chaos';
  static const String checkoutSplit = '/checkout/split';
  static const String checkoutCash = '/checkout/cash';
  static const String checkoutEdc = '/checkout/edc';
  static const String checkoutQris = '/checkout/qris';
  static const String checkoutVirtualAccount = '/checkout/va';

  static const Set<String> coreRoutes = <String>{
    boot,
    register,
    payment,
    receipt,
    supervisor,
    resellerSales,
  };

  static const Set<String> openRoutes = <String>{boot, register, payment, receipt, chaos};

  static const Set<String> stagingRoutes = <String>{
    boot,
    register,
    payment,
    receipt,
    supervisor,
    resellerSales,
    chaos,
  };
}

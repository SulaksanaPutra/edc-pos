final class Routes {
  const Routes._();

  static const String boot = '/boot';
  static const String register = '/register';
  static const String payment = '/payment';
  static const String receipt = '/receipt';
  static const String supervisor = '/supervisor';
  static const String chaos = '/chaos';

  static const Set<String> coreRoutes = <String>{boot, register, payment, receipt, supervisor};

  static const Set<String> openRoutes = <String>{boot, register, payment, receipt, chaos};

  static const Set<String> stagingRoutes = <String>{
    boot,
    register,
    payment,
    receipt,
    supervisor,
    chaos,
  };
}

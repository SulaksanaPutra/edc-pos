import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/capabilities/contracts/cart_items_capability.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/layout/pos_top_status_bar.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/application/register_mode_policy.dart';
import 'package:pos/features/register/application/register_workspace_mode.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/bottom_cart_dock.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';
import 'package:pos/features/register/presentation/widgets/catalog_workspace.dart';
import 'package:pos/features/register/presentation/widgets/register_workspace_tab_item.dart';
import 'package:pos/features/register/presentation/widgets/self_checkout_welcome_bar.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.storeName,
    required this.registerLabel,
    required this.cashierShortName,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.orderNumber = '',
    this.exceptionCount = 0,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.systemStatusLabel,
    this.systemStatusTone = StatusTone.neutral,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = StatusTone.neutral,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = StatusTone.neutral,
    this.accessMode = AccessMode.cashierAdmin,
    this.onRequestAssistance,
    this.onStaffLogin,
    this.onSessionTap,
    this.onLanguageTap,
    this.onCartCleared,
    this.onTitleTap,
    this.onExceptionTap,
    this.onOfflineQueueTap,
    this.onSystemStatusTap,
    this.onEdcStatusTap,
    this.onPrinterStatusTap,
    this.onScanBarcode,
    this.onHoldOrder,
    this.onOpenHeldOrders,
    this.onOpenCouponModal,
    this.onTaxInfoPressed,
    this.keypadChild,
    this.headerActionWidgets = const <Widget>[],
    this.extraWorkspaceTabs,
    this.cartHeaderActionWidgets,
    this.cartAddonWidgets,
    this.cartFooterActionWidgets,
    this.allowSplitPayment,
    this.catalogCard,
    this.cartItems,
  });

  final String storeName;
  final String registerLabel;
  final String cashierShortName;
  final String orderNumber;
  final int exceptionCount;
  final bool isOffline;
  final int offlineQueuedCount;
  final String? systemStatusLabel;
  final StatusTone systemStatusTone;
  final String edcStatusLabel;
  final StatusTone edcStatusTone;
  final String printerStatusLabel;
  final StatusTone printerStatusTone;
  final AccessMode accessMode;
  final VoidCallback? onRequestAssistance;
  final VoidCallback? onStaffLogin;
  final VoidCallback? onSessionTap;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onCartCleared;
  final VoidCallback? onTitleTap;
  final VoidCallback? onExceptionTap;
  final VoidCallback? onOfflineQueueTap;
  final VoidCallback? onSystemStatusTap;
  final VoidCallback? onEdcStatusTap;
  final VoidCallback? onPrinterStatusTap;
  final VoidCallback? onScanBarcode;
  final VoidCallback? onHoldOrder;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback? onOpenCouponModal;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;
  final Widget? keypadChild;
  final List<Widget> headerActionWidgets;
  final List<RegisterWorkspaceTabItem>? extraWorkspaceTabs;
  final List<Widget>? cartHeaderActionWidgets;
  final List<Widget>? cartAddonWidgets;
  final List<Widget>? cartFooterActionWidgets;
  final bool? allowSplitPayment;
  final CatalogCardCapability? catalogCard;
  final CartItemsCapability? cartItems;

  @override
  State<RegisterScreen> createState() => _PosRegisterScreenState();
}

class _PosRegisterScreenState extends State<RegisterScreen> {
  final ValueNotifier<RegisterWorkspaceMode> _modeNotifier = ValueNotifier<RegisterWorkspaceMode>(
    RegisterWorkspaceMode.catalog,
  );

  @override
  void dispose() {
    _modeNotifier.dispose();
    super.dispose();
  }

  RegisterModePolicy _effectivePolicy(BuildContext context) {
    final base = RegisterModePolicy.fromAccessMode(widget.accessMode, copy: context.posCopy);
    return RegisterModePolicy(
      showOrderNumber: base.showOrderNumber,
      canHoldOrders: base.canHoldOrders,
      canSplitPayment: base.canSplitPayment && (widget.allowSplitPayment ?? true),
      canUseCustomKeypad: base.canUseCustomKeypad,
      canViewTaxBreakdown: base.canViewTaxBreakdown,
      canCloseWithNothingDue: base.canCloseWithNothingDue,
      cartTitle: base.cartTitle,
      clearCartLabel: base.clearCartLabel,
      primaryCheckoutLabel: base.primaryCheckoutLabel,
      mobileDockLabel: base.mobileDockLabel,
      emptyCartTitle: base.emptyCartTitle,
      emptyCartMessage: base.emptyCartMessage,
      searchHint: base.searchHint,
    );
  }

  Future<void> _openMobileCartSheet(BuildContext context) async {
    final cartBloc = context.read<CartBloc>();
    final policy = _effectivePolicy(context);
    await PosModalSheet.show<void>(
      context: context,
      padding: EdgeInsets.zero,
      child: _MobileCartSheet(
        child: BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: CartPanel(
            policy: policy,
            orderNumber: widget.orderNumber,
            cartHeaderActionWidgets: widget.cartHeaderActionWidgets,
            cartAddonWidgets: widget.cartAddonWidgets,
            cartFooterActionWidgets: widget.cartFooterActionWidgets,
            allowSplitPayment: widget.allowSplitPayment,
            cartItems: widget.cartItems,
            onOpenHeldOrders: widget.onOpenHeldOrders,
            onOpenCouponModal: widget.onOpenCouponModal,
            onTaxInfoPressed: widget.onTaxInfoPressed,
            onHoldOrder: widget.onHoldOrder,
            onCartCleared: widget.onCartCleared,
            onSplitPayment: widget.onSplitPayment,
            onCharge: widget.onCharge,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartBloc = context.read<CartBloc>();
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
    final policy = _effectivePolicy(context);

    final topBar = widget.accessMode.isSelfCheckout
        ? SelfCheckoutWelcomeBar(
            storeName: widget.storeName,
            onRequestAssistance: widget.onRequestAssistance,
            onStaffLogin: widget.onStaffLogin ?? widget.onSessionTap,
            onLanguageTap: widget.onLanguageTap,
          )
        : PosTopStatusBar.activeRegister(
            storeName: widget.storeName,
            registerLabel: widget.registerLabel,
            cashierShortName: widget.cashierShortName,
            sessionLine: widget.accessMode.isReseller
                ? context.strings.common.resellerLine(widget.registerLabel, widget.cashierShortName)
                : null,
            exceptionCount: widget.exceptionCount,
            isOffline: widget.isOffline,
            offlineQueuedCount: widget.offlineQueuedCount,
            systemStatusLabel: widget.systemStatusLabel,
            systemStatusTone: widget.systemStatusTone,
            edcStatusLabel: widget.edcStatusLabel,
            edcStatusTone: widget.edcStatusTone,
            printerStatusLabel: widget.printerStatusLabel,
            printerStatusTone: widget.printerStatusTone,
            onSessionTap: widget.onSessionTap,
            onTitleTap: widget.onTitleTap,
            onExceptionTap: widget.onExceptionTap,
            onOfflineQueueTap: widget.onOfflineQueueTap,
            onSystemStatusTap: widget.onSystemStatusTap,
            onEdcStatusTap: widget.onEdcStatusTap,
            onPrinterStatusTap: widget.onPrinterStatusTap,
            onLanguageTap: widget.onLanguageTap,
          );

    return PosResponsiveScaffold(
      resizeToAvoidBottomInset: !isTablet,
      topBar: topBar,
      primaryPane: BlocBuilder<CartBloc, CartState>(
        builder: (context, cartState) {
          final cartQuantities = <String, int>{
            for (final line in cartState.items) line.sku: line.quantity,
          };
          return ValueListenableBuilder<RegisterWorkspaceMode>(
            valueListenable: _modeNotifier,
            builder: (context, mode, _) => CatalogWorkspace(
              mode: policy.canUseCustomKeypad ? mode : RegisterWorkspaceMode.catalog,
              onModeChanged: (next) => _modeNotifier.value = next,
              onProductSelected: (item) => cartBloc.add(CartItemAdded(item)),
              onScanBarcode: widget.onScanBarcode,
              headerActionWidgets: widget.headerActionWidgets,
              extraWorkspaceTabs: widget.extraWorkspaceTabs,
              canUseCustomKeypad: policy.canUseCustomKeypad,
              searchHint: policy.searchHint,
              cartQuantitiesBySku: cartQuantities,
              keypadChild: widget.keypadChild,
              catalogCard: widget.catalogCard,
            ),
          );
        },
      ),
      secondaryPane: CartPanel(
        policy: policy,
        orderNumber: widget.orderNumber,
        cartHeaderActionWidgets: widget.cartHeaderActionWidgets,
        cartAddonWidgets: widget.cartAddonWidgets,
        cartFooterActionWidgets: widget.cartFooterActionWidgets,
        allowSplitPayment: widget.allowSplitPayment,
        cartItems: widget.cartItems,
        onOpenHeldOrders: widget.onOpenHeldOrders,
        onOpenCouponModal: widget.onOpenCouponModal,
        onTaxInfoPressed: widget.onTaxInfoPressed,
        onHoldOrder: widget.onHoldOrder,
        onCartCleared: widget.onCartCleared,
        onSplitPayment: widget.onSplitPayment,
        onCharge: widget.onCharge,
      ),
      bottomDock: BottomCartDock(
        buttonLabel: policy.mobileDockLabel,
        onReviewCart: () => _openMobileCartSheet(context),
      ),
    );
  }
}

class _MobileCartSheet extends StatefulWidget {
  const _MobileCartSheet({required this.child});

  final Widget child;

  @override
  State<_MobileCartSheet> createState() => _MobileCartSheetState();
}

class _MobileCartSheetState extends State<_MobileCartSheet> {
  static const double _heightFactor = 0.78;

  bool _isClosing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isClosing || !PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width)) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route == null) {
      return;
    }
    _isClosing = true;
    final navigator = Navigator.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) {
        navigator.removeRoute(route);
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: MediaQuery.sizeOf(context).height * _heightFactor, child: widget.child);
}

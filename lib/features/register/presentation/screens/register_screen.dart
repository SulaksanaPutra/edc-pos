import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/layout/pos_top_status_bar.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.storeName,
    required this.registerLabel,
    required this.cashierShortName,
    required this.onHoldOrder,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.orderNumber = '',
    this.exceptionCount = 0,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.systemStatusLabel = 'System Ready',
    this.systemStatusTone = StatusTone.neutral,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = StatusTone.neutral,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = StatusTone.neutral,
    this.accessMode = AccessMode.cashierAdmin,
    this.onRequestAssistance,
    this.onStaffLogin,
    this.onSessionTap,
    this.onTitleTap,
    this.onExceptionTap,
    this.onOfflineQueueTap,
    this.onSystemStatusTap,
    this.onEdcStatusTap,
    this.onPrinterStatusTap,
    this.onScanBarcode,
    this.onOpenBookingLookup,
    this.onOpenHeldOrders,
    this.onOpenCouponModal,
    this.onTaxInfoPressed,
    this.keypadChild,
    this.headerActionWidgets = const <Widget>[],
    this.cartHeaderActionWidgets,
    this.cartAddonWidgets,
    this.showCouponBar = true,
    this.allowSplitPayment,
    this.allowCustomKeypad = true,
    this.allowHoldOrders = true,
  });

  final String storeName;
  final String registerLabel;
  final String cashierShortName;
  final String orderNumber;
  final int exceptionCount;
  final bool isOffline;
  final int offlineQueuedCount;
  final String systemStatusLabel;
  final StatusTone systemStatusTone;
  final String edcStatusLabel;
  final StatusTone edcStatusTone;
  final String printerStatusLabel;
  final StatusTone printerStatusTone;
  final AccessMode accessMode;
  final VoidCallback? onRequestAssistance;
  final VoidCallback? onStaffLogin;
  final VoidCallback? onSessionTap;
  final VoidCallback? onTitleTap;
  final VoidCallback? onExceptionTap;
  final VoidCallback? onOfflineQueueTap;
  final VoidCallback? onSystemStatusTap;
  final VoidCallback? onEdcStatusTap;
  final VoidCallback? onPrinterStatusTap;
  final VoidCallback? onScanBarcode;
  final VoidCallback? onOpenBookingLookup;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback? onOpenCouponModal;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;
  final Widget? keypadChild;
  final List<Widget> headerActionWidgets;
  final List<Widget>? cartHeaderActionWidgets;
  final List<Widget>? cartAddonWidgets;
  final bool showCouponBar;
  final bool? allowSplitPayment;
  final bool allowCustomKeypad;
  final bool allowHoldOrders;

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
      canHoldOrders: base.canHoldOrders && widget.allowHoldOrders,
      canSplitPayment: widget.allowSplitPayment ?? base.canSplitPayment,
      canUseCustomKeypad: base.canUseCustomKeypad && widget.allowCustomKeypad,
      canViewTaxBreakdown: base.canViewTaxBreakdown,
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
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: CartPanel(
            policy: policy,
            orderNumber: widget.orderNumber,
            cartHeaderActionWidgets: widget.cartHeaderActionWidgets,
            cartAddonWidgets: widget.cartAddonWidgets,
            showCouponBar: widget.showCouponBar,
            allowSplitPayment: widget.allowSplitPayment,
            onOpenHeldOrders: widget.onOpenHeldOrders,
            onOpenCouponModal: widget.onOpenCouponModal,
            onTaxInfoPressed: widget.onTaxInfoPressed,
            onHoldOrder: widget.onHoldOrder,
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
        ? _SelfCheckoutWelcomeBar(
            storeName: widget.storeName,
            onRequestAssistance: widget.onRequestAssistance,
            onStaffLogin: widget.onStaffLogin ?? widget.onSessionTap,
          )
        : PosTopStatusBar.activeRegister(
            storeName: widget.storeName,
            registerLabel: widget.registerLabel,
            cashierShortName: widget.cashierShortName,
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
              onOpenBookingLookup: widget.onOpenBookingLookup,
              headerActionWidgets: widget.headerActionWidgets,
              canUseCustomKeypad: policy.canUseCustomKeypad,
              searchHint: policy.searchHint,
              cartQuantitiesBySku: cartQuantities,
              keypadChild: widget.keypadChild,
            ),
          );
        },
      ),
      secondaryPane: CartPanel(
        policy: policy,
        orderNumber: widget.orderNumber,
        cartHeaderActionWidgets: widget.cartHeaderActionWidgets,
        cartAddonWidgets: widget.cartAddonWidgets,
        showCouponBar: widget.showCouponBar,
        allowSplitPayment: widget.allowSplitPayment,
        onOpenHeldOrders: widget.onOpenHeldOrders,
        onOpenCouponModal: widget.onOpenCouponModal,
        onTaxInfoPressed: widget.onTaxInfoPressed,
        onHoldOrder: widget.onHoldOrder,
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

class _SelfCheckoutWelcomeBar extends StatelessWidget {
  const _SelfCheckoutWelcomeBar({
    required this.storeName,
    this.onRequestAssistance,
    this.onStaffLogin,
  });

  final String storeName;
  final VoidCallback? onRequestAssistance;
  final VoidCallback? onStaffLogin;

  @override
  Widget build(BuildContext context) {
    final resolvedStore = storeName.trim().isEmpty ? 'POS' : storeName.trim();
    return Container(
      key: const ValueKey<String>('self-checkout-welcome-bar'),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.sm),
      decoration: const BoxDecoration(
        color: PosColors.surfaceContainer,
        border: Border(bottom: BorderSide(color: PosColors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: PosPressable(
              key: const ValueKey<String>('self-checkout-staff-longpress'),
              onLongPress: onStaffLogin,
              enableScale: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Welcome to $resolvedStore',
                    style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    context.posCopy.selfCheckoutWelcomeSubtitle,
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (onRequestAssistance != null)
            PosSecondaryButton(
              key: const ValueKey<String>('self-checkout-need-help-btn'),
              label: 'Need Help',
              leadingIcon: LucideIcons.headset,
              onPressed: onRequestAssistance,
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/responsive_scaffold.dart';
import 'package:pos/core/ui/layout/top_status_bar.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/pos_register/application/register_workspace_mode.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/cart_panel.dart';
import 'package:pos/features/pos_register/presentation/widgets/pos_bottom_cart_dock.dart';
import 'package:pos/features/pos_register/presentation/widgets/pos_catalog_workspace.dart';

class PosRegisterScreen extends StatefulWidget {
  const PosRegisterScreen({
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

  @override
  State<PosRegisterScreen> createState() => _PosRegisterScreenState();
}

class _PosRegisterScreenState extends State<PosRegisterScreen> {
  final ValueNotifier<RegisterWorkspaceMode> _modeNotifier = ValueNotifier<RegisterWorkspaceMode>(
    RegisterWorkspaceMode.catalog,
  );

  @override
  void dispose() {
    _modeNotifier.dispose();
    super.dispose();
  }

  Future<void> _openMobileCartSheet(BuildContext context) async {
    final cartBloc = context.read<CartBloc>();
    await ModalSheet.show<void>(
      context: context,
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: CartPanel(
            accessMode: widget.accessMode,
            orderNumber: widget.orderNumber,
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
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    final isSelfCheckout = widget.accessMode.isSelfCheckout;

    final topBar = isSelfCheckout
        ? _SelfCheckoutWelcomeBar(
            storeName: widget.storeName,
            onOpenBookingLookup: widget.onOpenBookingLookup,
            onRequestAssistance: widget.onRequestAssistance,
            onStaffLogin: widget.onStaffLogin ?? widget.onSessionTap,
          )
        : TopStatusBar.activeRegister(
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

    return ResponsiveScaffold(
      resizeToAvoidBottomInset: !isTablet,
      topBar: topBar,
      primaryPane: BlocBuilder<CartBloc, CartState>(
        builder: (context, cartState) {
          final cartQuantities = <String, int>{
            for (final line in cartState.items) line.sku: line.quantity,
          };
          return ValueListenableBuilder<RegisterWorkspaceMode>(
            valueListenable: _modeNotifier,
            builder: (context, mode, _) => PosCatalogWorkspace(
              mode: isSelfCheckout ? RegisterWorkspaceMode.catalog : mode,
              onModeChanged: (next) => _modeNotifier.value = next,
              onProductSelected: (item) => cartBloc.add(CartItemAdded(item)),
              onScanBarcode: widget.onScanBarcode,
              onOpenBookingLookup: widget.onOpenBookingLookup,
              isSelfCheckout: isSelfCheckout,
              cartQuantitiesBySku: cartQuantities,
              keypadChild: widget.keypadChild,
            ),
          );
        },
      ),
      secondaryPane: CartPanel(
        accessMode: widget.accessMode,
        orderNumber: widget.orderNumber,
        onOpenHeldOrders: widget.onOpenHeldOrders,
        onOpenCouponModal: widget.onOpenCouponModal,
        onTaxInfoPressed: widget.onTaxInfoPressed,
        onHoldOrder: widget.onHoldOrder,
        onSplitPayment: widget.onSplitPayment,
        onCharge: widget.onCharge,
      ),
      bottomDock: PosBottomCartDock(
        isSelfCheckout: isSelfCheckout,
        onReviewCart: () => _openMobileCartSheet(context),
      ),
    );
  }
}

class _SelfCheckoutWelcomeBar extends StatelessWidget {
  const _SelfCheckoutWelcomeBar({
    required this.storeName,
    this.onOpenBookingLookup,
    this.onRequestAssistance,
    this.onStaffLogin,
  });

  final String storeName;
  final VoidCallback? onOpenBookingLookup;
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
            child: GestureDetector(
              key: const ValueKey<String>('self-checkout-staff-longpress'),
              onLongPress: onStaffLogin,
              behavior: HitTestBehavior.opaque,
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
                    'Scan or tap your first item to begin',
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (onOpenBookingLookup != null) ...<Widget>[
            SecondaryButton(
              key: const ValueKey<String>('self-checkout-booking-btn'),
              label: 'Booked Order',
              leadingIcon: LucideIcons.qrCode,
              onPressed: onOpenBookingLookup,
            ),
            const SizedBox(width: Spacing.sm),
          ],
          if (onRequestAssistance != null)
            SecondaryButton(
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

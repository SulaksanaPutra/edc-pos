import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_responsive_scaffold.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/domain/enums/access_mode.dart';
import 'package:aegistill_mpos/features/pos_register/application/register_workspace_mode.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_cart_panel.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/pos_bottom_cart_dock.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/pos_catalog_workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 02A POS Register & Live Order Cart workspace (`#44`).
class PosRegisterScreen extends StatefulWidget {
  const PosRegisterScreen({
    required this.storeName,
    required this.registerLabel,
    required this.cashierShortName,
    required this.onHoldOrder,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.orderNumber = '#ORD-0001',
    this.exceptionCount = 0,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.systemStatusLabel = 'System Ready',
    this.systemStatusTone = AegisStatusTone.neutral,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = AegisStatusTone.neutral,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = AegisStatusTone.neutral,
    this.inventoryTrackingEnabled = false,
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
    this.onOpenHeldOrders,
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
  final AegisStatusTone systemStatusTone;
  final String edcStatusLabel;
  final AegisStatusTone edcStatusTone;
  final String printerStatusLabel;
  final AegisStatusTone printerStatusTone;
  final bool inventoryTrackingEnabled;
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
  final VoidCallback? onOpenHeldOrders;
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AegisColors.surfaceContainer,
      shape: const RoundedRectangleBorder(borderRadius: AegisRadii.sheetRadius),
      builder: (sheetContext) {
        final keyboardInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        final height = MediaQuery.sizeOf(sheetContext).height * 0.9;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: height,
              child: BlocProvider<CartBloc>.value(
                value: cartBloc,
                child: AegisCartPanel(
                  accessMode: widget.accessMode,
                  orderNumber: widget.orderNumber,
                  onOpenHeldOrders: widget.onOpenHeldOrders,
                  onTaxInfoPressed: widget.onTaxInfoPressed,
                  onHoldOrder: widget.onHoldOrder,
                  onSplitPayment: widget.onSplitPayment,
                  onCharge: widget.onCharge,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartBloc = context.read<CartBloc>();
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    final isSelfCheckout = widget.accessMode.isSelfCheckout;

    final topBar = isSelfCheckout
        ? _SelfCheckoutWelcomeBar(
            storeName: widget.storeName,
            onRequestAssistance: widget.onRequestAssistance,
            onStaffLogin: widget.onStaffLogin ?? widget.onSessionTap,
          )
        : AegisTopStatusBar.activeRegister(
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

    return AegisResponsiveScaffold(
      resizeToAvoidBottomInset: !isTablet,
      topBar: topBar,
      primaryPane: ValueListenableBuilder<RegisterWorkspaceMode>(
        valueListenable: _modeNotifier,
        builder: (context, mode, _) => PosCatalogWorkspace(
          mode: isSelfCheckout ? RegisterWorkspaceMode.catalog : mode,
          onModeChanged: (next) => _modeNotifier.value = next,
          onProductSelected: (item) => cartBloc.add(CartItemAdded(item)),
          onScanBarcode: widget.onScanBarcode,
          inventoryTrackingEnabled: widget.inventoryTrackingEnabled,
          isSelfCheckout: isSelfCheckout,
          keypadChild: widget.keypadChild,
        ),
      ),
      secondaryPane: AegisCartPanel(
        accessMode: widget.accessMode,
        orderNumber: widget.orderNumber,
        onOpenHeldOrders: widget.onOpenHeldOrders,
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
    this.onRequestAssistance,
    this.onStaffLogin,
  });

  final String storeName;
  final VoidCallback? onRequestAssistance;
  final VoidCallback? onStaffLogin;

  @override
  Widget build(BuildContext context) {
    final resolvedStore = storeName.trim().isEmpty ? 'AegisTill' : storeName.trim();
    return Container(
      key: const ValueKey<String>('self-checkout-welcome-bar'),
      padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.lg, vertical: AegisSpacing.sm),
      decoration: const BoxDecoration(
        color: AegisColors.surfaceContainer,
        border: Border(bottom: BorderSide(color: AegisColors.outlineVariant)),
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
                    'Welcome to $resolvedStore · Self-Checkout',
                    style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Scan or tap your first item to begin',
                    style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AegisSpacing.sm),
          if (onRequestAssistance != null)
            AegisSecondaryButton(
              key: const ValueKey<String>('self-checkout-need-help-btn'),
              label: 'Need Help',
              leadingIcon: Icons.support_agent_rounded,
              onPressed: onRequestAssistance,
            ),
          if (onStaffLogin != null) ...<Widget>[
            const SizedBox(width: AegisSpacing.xs),
            TextButton.icon(
              key: const ValueKey<String>('self-checkout-staff-login-btn'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AegisColors.onSurfaceVariant,
              ),
              onPressed: onStaffLogin,
              icon: const Icon(Icons.lock_outline_rounded, size: 18),
              label: const Text('Staff Login'),
            ),
          ],
        ],
      ),
    );
  }
}

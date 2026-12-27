import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_responsive_scaffold.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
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
    this.systemStatusTone = AegisStatusTone.ready,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = AegisStatusTone.ready,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = AegisStatusTone.ready,
    this.inventoryTrackingEnabled = false,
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

    return AegisResponsiveScaffold(
      resizeToAvoidBottomInset: !isTablet,
      topBar: AegisTopStatusBar.activeRegister(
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
      ),
      primaryPane: ValueListenableBuilder<RegisterWorkspaceMode>(
        valueListenable: _modeNotifier,
        builder: (context, mode, _) => PosCatalogWorkspace(
          mode: mode,
          onModeChanged: (next) => _modeNotifier.value = next,
          onProductSelected: (item) => cartBloc.add(CartItemAdded(item)),
          onScanBarcode: widget.onScanBarcode,
          inventoryTrackingEnabled: widget.inventoryTrackingEnabled,
          keypadChild: widget.keypadChild,
        ),
      ),
      secondaryPane: AegisCartPanel(
        orderNumber: widget.orderNumber,
        onOpenHeldOrders: widget.onOpenHeldOrders,
        onTaxInfoPressed: widget.onTaxInfoPressed,
        onHoldOrder: widget.onHoldOrder,
        onSplitPayment: widget.onSplitPayment,
        onCharge: widget.onCharge,
      ),
      bottomDock: PosBottomCartDock(onReviewCart: () => _openMobileCartSheet(context)),
    );
  }
}

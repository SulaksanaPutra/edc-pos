import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 02G rapid continuous multi-SKU scanner modal (`#51`).
class SkuScannerModal extends StatefulWidget {
  const SkuScannerModal({super.key, this.onDone, this.scannerPreview});

  final VoidCallback? onDone;
  final Widget? scannerPreview;

  static Future<void> show({
    required BuildContext context,
    required CatalogBloc catalogBloc,
    required CartBloc cartBloc,
    Widget? scannerPreview,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: AegisColors.scrim,
      builder: (dialogContext) => BlocProvider<CatalogBloc>.value(
        value: catalogBloc,
        child: BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: Center(
            child: SkuScannerModal(
              scannerPreview: scannerPreview,
              onDone: () => Navigator.of(dialogContext).maybePop(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<SkuScannerModal> createState() => _SkuScannerModalState();
}

class _SkuScannerModalState extends State<SkuScannerModal> {
  final TextEditingController _skuController = TextEditingController();
  final ValueNotifier<int> _sessionAddedCount = ValueNotifier<int>(0);
  final ValueNotifier<CatalogItem?> _lastAddedItem = ValueNotifier<CatalogItem?>(null);
  final ValueNotifier<String?> _notFoundSku = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _skuController.dispose();
    _sessionAddedCount.dispose();
    _lastAddedItem.dispose();
    _notFoundSku.dispose();
    super.dispose();
  }

  void _submitSku(String rawSku) {
    final normalized = rawSku.trim();
    if (normalized.isEmpty) {
      return;
    }
    final catalogBloc = context.read<CatalogBloc>();
    final cartBloc = context.read<CartBloc>();
    catalogBloc.add(CatalogBarcodeScanned(normalized));

    final upper = normalized.toUpperCase();
    CatalogItem? match;
    for (final item in catalogBloc.state.allItems) {
      if (item.sku.toUpperCase() == upper) {
        match = item;
        break;
      }
    }

    if (match != null) {
      cartBloc.add(CartItemAdded(match));
      _lastAddedItem.value = match;
      _notFoundSku.value = null;
      _sessionAddedCount.value = _sessionAddedCount.value + 1;
    } else {
      _lastAddedItem.value = null;
      _notFoundSku.value = normalized;
    }
    _skuController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AegisModalSheet(
      maxWidth: 480,
      title: 'Scan Product Barcode',
      onClose: widget.onDone,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AegisInsetContainer(
              hasBorder: true,
              child:
                  widget.scannerPreview ??
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AegisSpacing.sm),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AegisIconBadge(
                          icon: Icons.qr_code_scanner_rounded,
                          size: AegisIconBadgeSize.xl,
                          shape: AegisIconBadgeShape.circle,
                        ),
                        SizedBox(height: AegisSpacing.sm),
                        Text(
                          'Continuous 1D/2D SKU Scanner Ready',
                          style: AegisTypography.titleMd,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: AegisSpacing.xs),
                        Text(
                          'Scan multiple items back-to-back without closing.',
                          style: AegisTypography.bodyMd,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
            ),
            const SizedBox(height: AegisSpacing.md),
            ValueListenableBuilder<CatalogItem?>(
              valueListenable: _lastAddedItem,
              builder: (context, matched, _) {
                if (matched == null) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: AegisSpacing.sm),
                  child: AegisCalloutBanner(
                    key: const ValueKey<String>('sku-scan-match-banner'),
                    tone: AegisCalloutTone.success,
                    title: '${matched.name} · +1 Added',
                    message: 'SKU: ${matched.sku}',
                    trailing: AegisCurrencyText(
                      amountMinor: matched.unitPriceMinor,
                      style: AegisTypography.titleMd.copyWith(
                        color: AegisColors.onSuccessContainer,
                      ),
                    ),
                    isLiveRegion: true,
                  ),
                );
              },
            ),
            ValueListenableBuilder<String?>(
              valueListenable: _notFoundSku,
              builder: (context, missingSku, _) {
                if (missingSku == null) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: AegisSpacing.sm),
                  child: AegisCalloutBanner(
                    key: const ValueKey<String>('sku-scan-unknown-banner'),
                    tone: AegisCalloutTone.warning,
                    title: 'SKU not found: $missingSku',
                    message: 'Check the barcode or enter a valid catalog SKU.',
                    isLiveRegion: true,
                  ),
                );
              },
            ),
            BlocListener<CatalogBloc, CatalogState>(
              listenWhen: (previous, current) =>
                  previous.lastScannedItem != current.lastScannedItem ||
                  previous.scanNotFoundSku != current.scanNotFoundSku,
              listener: (context, state) {
                final item = state.lastScannedItem;
                if (item != null && _lastAddedItem.value?.id != item.id) {
                  _lastAddedItem.value = item;
                  _notFoundSku.value = null;
                } else if (state.scanNotFoundSku != null) {
                  _notFoundSku.value = state.scanNotFoundSku;
                }
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('sku-manual-input'),
                      controller: _skuController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: _submitSku,
                      decoration: const InputDecoration(
                        labelText: 'Manual SKU',
                        hintText: 'e.g., BEV-001',
                      ),
                    ),
                  ),
                  const SizedBox(width: AegisSpacing.sm),
                  SizedBox(
                    width: 96,
                    child: AegisPrimaryButton(
                      key: const ValueKey<String>('sku-manual-add-btn'),
                      label: 'Add',
                      enableTapGuard: false,
                      onPressed: () => _submitSku(_skuController.text),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AegisSpacing.md),
            ValueListenableBuilder<int>(
              valueListenable: _sessionAddedCount,
              builder: (context, addedCount, _) {
                return AegisSecondaryButton(
                  key: const ValueKey<String>('sku-done-scanning-btn'),
                  label: addedCount > 0 ? 'Done Scanning ($addedCount added)' : 'Done Scanning',
                  onPressed: widget.onDone ?? () => Navigator.of(context).maybePop(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

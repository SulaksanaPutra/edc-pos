import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_state.dart';

class SkuScannerModal extends StatefulWidget {
  const SkuScannerModal({
    super.key,
    this.onDone,
    this.useMockViewfinder = false,
    this.simulatedScanStream,
  });

  final VoidCallback? onDone;
  final bool useMockViewfinder;
  final Stream<String>? simulatedScanStream;

  static Future<void> show({
    required BuildContext context,
    required CatalogBloc catalogBloc,
    required CartBloc cartBloc,
    bool useMockViewfinder = false,
    Stream<String>? simulatedScanStream,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: [
          BlocProvider<CatalogBloc>.value(value: catalogBloc),
          BlocProvider<CartBloc>.value(value: cartBloc),
        ],
        child: Center(
          child: SkuScannerModal(
            useMockViewfinder: useMockViewfinder,
            simulatedScanStream: simulatedScanStream,
            onDone: () => Navigator.of(dialogContext).maybePop(),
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
  MobileScannerController? _scannerController;
  StreamSubscription<String>? _simulatedSubscription;
  final Stopwatch _captureDebounceWatch = Stopwatch()..start();
  String? _lastCameraPayload;
  int _lastCameraCaptureMs = -1200;

  @override
  void initState() {
    super.initState();
    if (!widget.useMockViewfinder) {
      _scannerController = MobileScannerController();
    }
    _simulatedSubscription = widget.simulatedScanStream?.listen(_submitSku);
  }

  @override
  void didUpdateWidget(covariant SkuScannerModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.simulatedScanStream != widget.simulatedScanStream) {
      unawaited(_simulatedSubscription?.cancel());
      _simulatedSubscription = widget.simulatedScanStream?.listen(_submitSku);
    }
  }

  @override
  void dispose() {
    unawaited(_simulatedSubscription?.cancel());
    if (_scannerController case final MobileScannerController controller) {
      unawaited(controller.dispose());
    }
    _skuController.dispose();
    _sessionAddedCount.dispose();
    _lastAddedItem.dispose();
    _notFoundSku.dispose();
    super.dispose();
  }

  void _handleBarcodeCapture(BarcodeCapture capture) {
    final nowMs = _captureDebounceWatch.elapsedMilliseconds;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue == null || rawValue.isEmpty) continue;
      if (rawValue == _lastCameraPayload && nowMs - _lastCameraCaptureMs < 1200) return;
      _lastCameraPayload = rawValue;
      _lastCameraCaptureMs = nowMs;
      _submitSku(rawValue);
      return;
    }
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
    return PosModalSheet(
      maxWidth: 480,
      title: context.strings.register.scanProductTitle,
      onClose: widget.onDone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PosInsetContainer(
            hasBorder: true,
            child: _scannerController != null
                ? ClipRRect(
                    borderRadius: Radii.controlRadius,
                    child: SizedBox(
                      height: 168,
                      child: MobileScanner(
                        key: const ValueKey<String>('sku-live-mobile-scanner'),
                        controller: _scannerController,
                        onDetect: _handleBarcodeCapture,
                        errorBuilder: (context, error) => ScannerErrorFallback(
                          key: const ValueKey<String>('sku-scanner-error-fallback'),
                          error: error,
                          fallbackHint: context.strings.register.skuFallback,
                        ),
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const PosIconBadge(
                          icon: LucideIcons.scanQrCode,
                          size: IconBadgeSize.xl,
                          shape: IconBadgeShape.circle,
                          animate: true,
                          loop: true,
                        ),
                        const SizedBox(height: Spacing.sm),
                        Text(
                          context.strings.register.scannerReady,
                          style: PosTypography.titleMd,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: Spacing.xs),
                        Text(
                          context.strings.register.scannerHint,
                          style: PosTypography.bodyMd,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: Spacing.md),
          ValueListenableBuilder<CatalogItem?>(
            valueListenable: _lastAddedItem,
            builder: (context, matched, _) {
              if (matched == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: PosCalloutBanner(
                  key: const ValueKey<String>('sku-scan-match-banner'),
                  tone: CalloutTone.success,
                  title: context.strings.register.addedOne(matched.name),
                  message: context.strings.register.skuLine(matched.sku),
                  trailing: PosCurrencyText(
                    amountMinor: matched.unitPriceMinor.minor,
                    style: PosTypography.titleMd.copyWith(color: PosColors.onSuccessContainer),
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
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: PosCalloutBanner(
                  key: const ValueKey<String>('sku-scan-unknown-banner'),
                  tone: CalloutTone.warning,
                  title: context.strings.register.skuNotFound(missingSku),
                  message: context.strings.register.skuNotFoundHint,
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
                  child: PosTextField(
                    key: const ValueKey<String>('sku-manual-input'),
                    controller: _skuController,
                    labelText: context.strings.register.manualSku,
                    hintText: context.strings.register.skuHint,
                    textInputAction: TextInputAction.done,
                    onSubmitted: _submitSku,
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                SizedBox(
                  width: 96,
                  child: PosPrimaryButton(
                    key: const ValueKey<String>('sku-manual-add-btn'),
                    label: context.strings.common.add,
                    enableTapGuard: false,
                    onPressed: () => _submitSku(_skuController.text),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          ValueListenableBuilder<int>(
            valueListenable: _sessionAddedCount,
            builder: (context, addedCount, _) {
              return PosSecondaryButton(
                key: const ValueKey<String>('sku-done-scanning-btn'),
                label: addedCount > 0
                    ? context.strings.register.doneScanningCount(addedCount)
                    : context.strings.scanner.doneScanning,
                onPressed: widget.onDone ?? () => Navigator.of(context).maybePop(),
              );
            },
          ),
        ],
      ),
    );
  }
}

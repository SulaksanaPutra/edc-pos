import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Parameterized scan modes for [BarcodeAndQrScannerModal] (`02G` base engine).
enum ScannerMode { operatorBadgeScan, supervisorOverrideQr, skuScan, receiptLookupScan }

/// Captured payload emitted by [BarcodeAndQrScannerModal].
@immutable
final class ScannerResult {
  const ScannerResult({required this.mode, required this.rawPayload, this.resolvedOperator});

  final ScannerMode mode;
  final String rawPayload;
  final Operator? resolvedOperator;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ScannerResult &&
        other.mode == mode &&
        other.rawPayload == rawPayload &&
        other.resolvedOperator == resolvedOperator;
  }

  @override
  int get hashCode => Object.hash(mode, rawPayload, resolvedOperator);
}

/// Shared reusable `02G` barcode and QR scanner modal wrapped in a `480dp`
/// [AegisModalSheet] on tablet (`>= 900dp`) and a bottom sheet on handheld
/// (`< 900dp`) per `docs/ui-contract.md` Sections 3.2 and 4.2.
class BarcodeAndQrScannerModal extends StatefulWidget {
  const BarcodeAndQrScannerModal({
    required this.mode,
    super.key,
    this.operators = const <Operator>[],
    this.onScanResult,
    this.onOperatorResolved,
    this.onOverridePayloadCaptured,
    this.onRawCodeSubmitted,
    this.useMockViewfinder = false,
    this.mockScanPayload,
    this.simulatedScanStream,
    this.isBlocking = false,
    this.onClose,
    this.onDone,
  });

  final ScannerMode mode;
  final List<Operator> operators;
  final ValueChanged<ScannerResult>? onScanResult;
  final ValueChanged<Operator>? onOperatorResolved;
  final ValueChanged<String>? onOverridePayloadCaptured;
  final ValueChanged<String>? onRawCodeSubmitted;
  final bool useMockViewfinder;
  final String? mockScanPayload;
  final Stream<String>? simulatedScanStream;
  final bool isBlocking;
  final VoidCallback? onClose;
  final VoidCallback? onDone;

  /// Presents [BarcodeAndQrScannerModal] as a centered `480dp` dialog on tablet
  /// (`>= 900dp`) or as a modal bottom sheet on handheld (`< 900dp`).
  static Future<ScannerResult?> show({
    required BuildContext context,
    required ScannerMode mode,
    List<Operator> operators = const <Operator>[],
    ValueChanged<ScannerResult>? onScanResult,
    ValueChanged<Operator>? onOperatorResolved,
    ValueChanged<String>? onOverridePayloadCaptured,
    ValueChanged<String>? onRawCodeSubmitted,
    bool useMockViewfinder = false,
    String? mockScanPayload,
    Stream<String>? simulatedScanStream,
    bool isBlocking = false,
    VoidCallback? onClose,
    VoidCallback? onDone,
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    Widget buildModal(BuildContext _) => BarcodeAndQrScannerModal(
      mode: mode,
      operators: operators,
      onScanResult: onScanResult,
      onOperatorResolved: onOperatorResolved,
      onOverridePayloadCaptured: onOverridePayloadCaptured,
      onRawCodeSubmitted: onRawCodeSubmitted,
      useMockViewfinder: useMockViewfinder,
      mockScanPayload: mockScanPayload,
      simulatedScanStream: simulatedScanStream,
      isBlocking: isBlocking,
      onClose: onClose,
      onDone: onDone,
    );

    if (isTablet) {
      return showDialog<ScannerResult>(
        context: context,
        barrierDismissible: !isBlocking,
        barrierColor: AegisColors.scrim,
        builder: buildModal,
      );
    }

    return showModalBottomSheet<ScannerResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isBlocking,
      enableDrag: !isBlocking,
      backgroundColor: Colors.transparent,
      barrierColor: AegisColors.scrim,
      elevation: 0,
      builder: buildModal,
    );
  }

  /// Resolves a scanned or manually entered staff badge payload into an active
  /// [Operator] from [operators].
  static Operator? resolveOperatorBadge(String rawPayload, List<Operator> operators) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final lower = trimmed.toLowerCase();
    var normalized = lower;
    const prefixes = <String>['aegistill:badge:', 'badge:', 'op:'];
    for (final prefix in prefixes) {
      if (lower.startsWith(prefix)) {
        normalized = lower.substring(prefix.length).trim();
        break;
      }
    }
    if (normalized.isEmpty) {
      return null;
    }

    for (final operator in operators) {
      if (operator.isActive && operator.id.toLowerCase() == normalized) {
        return operator;
      }
    }
    return null;
  }

  /// Normalizes a scanned or pasted signed supervisor override payload.
  static String? normalizeOverridePayload(String rawPayload) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  @override
  State<BarcodeAndQrScannerModal> createState() => _BarcodeAndQrScannerModalState();
}

class _BarcodeAndQrScannerModalState extends State<BarcodeAndQrScannerModal> {
  final TextEditingController _manualController = TextEditingController();
  MobileScannerController? _scannerController;
  StreamSubscription<String>? _simulatedSubscription;

  bool _torchEnabled = false;
  ScannerResult? _lastResult;
  _ScanFeedback? _feedback;

  @override
  void initState() {
    super.initState();
    if (!widget.useMockViewfinder) {
      _scannerController = MobileScannerController();
    }
    _attachSimulatedStream(widget.simulatedScanStream);
  }

  @override
  void didUpdateWidget(covariant BarcodeAndQrScannerModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.simulatedScanStream != widget.simulatedScanStream) {
      unawaited(_simulatedSubscription?.cancel());
      _simulatedSubscription = null;
      _attachSimulatedStream(widget.simulatedScanStream);
    }
  }

  void _attachSimulatedStream(Stream<String>? stream) {
    if (stream == null) {
      return;
    }
    _simulatedSubscription = stream.listen(_handlePayload);
  }

  @override
  void dispose() {
    unawaited(_simulatedSubscription?.cancel());
    final controller = _scannerController;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    _manualController.dispose();
    super.dispose();
  }

  String get _modalTitle => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => 'Scan Staff Badge',
    ScannerMode.supervisorOverrideQr => 'Scan Supervisor Override QR',
    ScannerMode.skuScan => 'Scan Item Barcode',
    ScannerMode.receiptLookupScan => 'Scan Receipt QR',
  };

  String get _guideLabel => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => 'Align staff badge QR inside frame',
    ScannerMode.supervisorOverrideQr => 'Align signed override QR inside frame',
    ScannerMode.skuScan => 'Align 1D barcode or SKU QR inside frame',
    ScannerMode.receiptLookupScan => 'Align receipt QR inside frame',
  };

  String get _manualHint => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => 'Enter operator badge ID',
    ScannerMode.supervisorOverrideQr => 'Paste signed override token payload',
    ScannerMode.skuScan => 'Enter SKU or barcode manually',
    ScannerMode.receiptLookupScan => 'Enter Order ID or RRN',
  };

  String get _submitLabel => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => 'Apply',
    ScannerMode.supervisorOverrideQr => 'Apply',
    ScannerMode.skuScan => 'Add',
    ScannerMode.receiptLookupScan => 'Find',
  };

  String get _cameraErrorFallbackHint => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => 'Enter the badge ID manually below.',
    ScannerMode.supervisorOverrideQr => 'Paste the override token manually below.',
    ScannerMode.skuScan => 'Enter the SKU or barcode manually below.',
    ScannerMode.receiptLookupScan => 'Enter the Order ID or RRN manually below.',
  };

  void _toggleTorch() {
    setState(() {
      _torchEnabled = !_torchEnabled;
    });
    final controller = _scannerController;
    if (controller != null) {
      unawaited(controller.toggleTorch());
    }
  }

  void _handleBarcodeCapture(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue != null && rawValue.trim().isNotEmpty) {
        _handlePayload(rawValue);
        return;
      }
    }
  }

  void _submitManualInput() {
    final text = _manualController.text;
    _handlePayload(text);
  }

  void _handlePayload(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _feedback = const _ScanFeedback(
          tone: AegisCalloutTone.warning,
          title: 'Code required',
          message: 'Scan a code or enter a value manually before submitting.',
        );
      });
      return;
    }

    switch (widget.mode) {
      case ScannerMode.operatorBadgeScan:
        _handleOperatorBadge(trimmed);
      case ScannerMode.supervisorOverrideQr:
        _handleOverridePayload(trimmed);
      case ScannerMode.skuScan:
        _handleRawPayload(trimmed, title: 'Code captured');
      case ScannerMode.receiptLookupScan:
        _handleRawPayload(trimmed, title: 'Receipt code captured');
    }
  }

  void _handleOperatorBadge(String rawPayload) {
    final operator = BarcodeAndQrScannerModal.resolveOperatorBadge(rawPayload, widget.operators);
    if (operator == null) {
      setState(() {
        _feedback = _ScanFeedback(
          tone: AegisCalloutTone.warning,
          title: 'Badge not recognized',
          message: 'No active operator matches "$rawPayload".',
        );
      });
      return;
    }

    final result = ScannerResult(
      mode: widget.mode,
      rawPayload: rawPayload,
      resolvedOperator: operator,
    );
    setState(() {
      _lastResult = result;
      _feedback = _ScanFeedback(
        tone: AegisCalloutTone.success,
        title: operator.displayName,
        message: '${operator.role.wireValue} · ${operator.id}',
      );
    });
    _manualController.clear();
    widget.onOperatorResolved?.call(operator);
    widget.onScanResult?.call(result);
  }

  void _handleOverridePayload(String rawPayload) {
    final normalized = BarcodeAndQrScannerModal.normalizeOverridePayload(rawPayload);
    if (normalized == null) {
      setState(() {
        _feedback = const _ScanFeedback(
          tone: AegisCalloutTone.warning,
          title: 'Override payload required',
          message: 'Scan or paste a signed supervisor override QR payload.',
        );
      });
      return;
    }

    final result = ScannerResult(mode: widget.mode, rawPayload: normalized);
    final preview = normalized.length > 48 ? '${normalized.substring(0, 48)}...' : normalized;
    setState(() {
      _lastResult = result;
      _feedback = _ScanFeedback(
        tone: AegisCalloutTone.success,
        title: 'Override payload captured',
        message: preview,
      );
    });
    _manualController.clear();
    widget.onOverridePayloadCaptured?.call(normalized);
    widget.onScanResult?.call(result);
  }

  void _handleRawPayload(String rawPayload, {required String title}) {
    final result = ScannerResult(mode: widget.mode, rawPayload: rawPayload);
    setState(() {
      _lastResult = result;
      _feedback = _ScanFeedback(tone: AegisCalloutTone.success, title: title, message: rawPayload);
    });
    _manualController.clear();
    widget.onRawCodeSubmitted?.call(rawPayload);
    widget.onScanResult?.call(result);
  }

  void _handleClose() {
    final callback = widget.onClose;
    if (callback != null) {
      callback();
      return;
    }
    unawaited(Navigator.of(context).maybePop());
  }

  void _handleDone() {
    final callback = widget.onDone;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).pop(_lastResult);
  }

  @override
  Widget build(BuildContext context) {
    final feedback = _feedback;

    return AegisModalSheet(
      isBlocking: widget.isBlocking,
      showCloseButton: false,
      maxWidth: AegisModalSheet.minDialogWidth,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const Divider(height: 1, color: AegisColors.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(AegisSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildViewfinder(),
                if (feedback != null) ...<Widget>[
                  const SizedBox(height: AegisSpacing.md),
                  AegisCalloutBanner(
                    tone: feedback.tone,
                    title: feedback.title,
                    message: feedback.message,
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: AegisSpacing.md),
                _buildManualInputRow(),
                const SizedBox(height: AegisSpacing.lg),
                AegisPrimaryButton(label: 'Done Scanning', onPressed: _handleDone),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AegisSpacing.xl,
        AegisSpacing.md,
        AegisSpacing.sm,
        AegisSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _modalTitle,
              style: AegisTypography.titleMd,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Semantics(
            toggled: _torchEnabled,
            label: 'Toggle flashlight',
            button: true,
            child: IconButton(
              onPressed: _toggleTorch,
              tooltip: 'Toggle flashlight',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(
                backgroundColor: _torchEnabled
                    ? AegisColors.primaryContainer
                    : AegisColors.surfaceSubtle,
                foregroundColor: _torchEnabled ? AegisColors.primary : AegisColors.onSurface,
              ),
              icon: Icon(
                _torchEnabled ? Icons.flashlight_on_rounded : Icons.flashlight_off_outlined,
                size: 20,
              ),
            ),
          ),
          if (!widget.isBlocking) ...<Widget>[
            const SizedBox(width: AegisSpacing.xs),
            IconButton(
              onPressed: _handleClose,
              tooltip: 'Close scanner',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.close, color: AegisColors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildViewfinder() {
    final mockPayload = widget.mockScanPayload;
    final controller = _scannerController;

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: ClipRRect(
        borderRadius: AegisRadii.controlRadius,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: AegisColors.onSurface),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (!widget.useMockViewfinder && controller != null)
                MobileScanner(
                  controller: controller,
                  onDetect: _handleBarcodeCapture,
                  errorBuilder: (context, error) => AegisScannerErrorFallback(
                    error: error,
                    fallbackHint: _cameraErrorFallbackHint,
                  ),
                )
              else
                const ColoredBox(color: AegisColors.onSurface),
              if (widget.useMockViewfinder || controller == null)
                _buildReticleOverlay()
              else
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: controller,
                  builder: (context, scannerState, _) {
                    if (scannerState.error != null) {
                      return const SizedBox.shrink();
                    }
                    return _buildReticleOverlay();
                  },
                ),
              if (widget.useMockViewfinder && mockPayload != null)
                Positioned(
                  right: AegisSpacing.sm,
                  bottom: AegisSpacing.sm,
                  child: Semantics(
                    button: true,
                    label: 'Simulate scan',
                    child: Material(
                      color: AegisColors.primaryContainer,
                      shape: const RoundedRectangleBorder(borderRadius: AegisRadii.pillRadius),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _handlePayload(mockPayload),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AegisSpacing.md,
                              vertical: AegisSpacing.sm,
                            ),
                            child: Center(
                              child: Text(
                                'Simulate Scan',
                                style: AegisTypography.labelSm.copyWith(
                                  color: AegisColors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReticleOverlay() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 220,
              height: 108,
              child: CustomPaint(
                painter: const _ReticlePainter(color: AegisColors.primary),
                child: Center(
                  child: widget.useMockViewfinder
                      ? const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 36,
                          color: AegisColors.surfaceSubtle,
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: AegisSpacing.md),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AegisColors.scrim,
                borderRadius: AegisRadii.pillRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.md,
                  vertical: AegisSpacing.xs,
                ),
                child: Text(
                  _guideLabel,
                  textAlign: TextAlign.center,
                  style: AegisTypography.labelSm.copyWith(color: AegisColors.onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManualInputRow() {
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _manualController,
            textInputAction: TextInputAction.done,
            scrollPadding: const EdgeInsets.only(bottom: 96),
            onSubmitted: (_) => _submitManualInput(),
            style: AegisTypography.monoSm,
            decoration: InputDecoration(
              hintText: _manualHint,
              hintStyle: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
              filled: true,
              fillColor: AegisColors.surfaceSubtle,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AegisSpacing.md,
                vertical: AegisSpacing.md,
              ),
              constraints: const BoxConstraints(minHeight: 48),
              enabledBorder: const OutlineInputBorder(
                borderRadius: AegisRadii.controlRadius,
                borderSide: BorderSide(color: AegisColors.outlineVariant),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: AegisRadii.controlRadius,
                borderSide: BorderSide(color: AegisColors.primary, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(width: AegisSpacing.sm),
        AegisSecondaryButton(label: _submitLabel, onPressed: _submitManualInput),
      ],
    );
  }
}

/// Clean fallback UI displayed inside a scanner viewfinder when
/// [MobileScanner] fails to initialize or lacks camera permission.
///
/// Intentionally hides raw plugin exception strings from cashiers.
class AegisScannerErrorFallback extends StatelessWidget {
  const AegisScannerErrorFallback({
    required this.error,
    this.fallbackHint = 'Enter the code manually below.',
    super.key,
  });

  final MobileScannerException error;
  final String fallbackHint;

  @override
  Widget build(BuildContext context) {
    final isPermissionDenied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    final title = isPermissionDenied ? 'Camera Permission Needed' : 'Camera Unavailable';
    final message = isPermissionDenied
        ? 'Allow camera access in settings. $fallbackHint'
        : fallbackHint;

    return ColoredBox(
      color: AegisColors.onSurface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AegisSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                isPermissionDenied
                    ? Icons.no_photography_outlined
                    : Icons.videocam_off_outlined,
                size: 32,
                color: AegisColors.surfaceSubtle,
              ),
              const SizedBox(height: AegisSpacing.sm),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AegisTypography.titleMd.copyWith(color: AegisColors.onPrimary),
              ),
              const SizedBox(height: AegisSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AegisTypography.labelMd.copyWith(color: AegisColors.surfaceSubtle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@immutable
final class _ScanFeedback {
  const _ScanFeedback({required this.tone, required this.title, required this.message});

  final AegisCalloutTone tone;
  final String title;
  final String message;
}

final class _ReticlePainter extends CustomPainter {
  const _ReticlePainter({required this.color});

  final Color color;
  static const double _cornerLength = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawLine(Offset.zero, const Offset(_cornerLength, 0), paint)
      ..drawLine(Offset.zero, const Offset(0, _cornerLength), paint)
      ..drawLine(Offset(size.width, 0), Offset(size.width - _cornerLength, 0), paint)
      ..drawLine(Offset(size.width, 0), Offset(size.width, _cornerLength), paint)
      ..drawLine(Offset(0, size.height), Offset(_cornerLength, size.height), paint)
      ..drawLine(Offset(0, size.height), Offset(0, size.height - _cornerLength), paint)
      ..drawLine(
        Offset(size.width, size.height),
        Offset(size.width - _cornerLength, size.height),
        paint,
      )
      ..drawLine(
        Offset(size.width, size.height),
        Offset(size.width, size.height - _cornerLength),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

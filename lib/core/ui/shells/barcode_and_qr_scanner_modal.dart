import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/entities/operator.dart';

enum ScannerMode { operatorBadgeScan, supervisorOverrideQr, skuScan, receiptLookupScan }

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
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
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
      return showGeneralDialog<ScannerResult>(
        context: context,
        barrierLabel: 'Close',
        barrierColor: PosColors.scrim,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => buildModal(dialogContext),
        transitionBuilder: (_, animation, _, dialogChild) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Motion.surfaceEnterCurve,
            reverseCurve: Motion.surfaceExitCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
              child: dialogChild,
            ),
          );
        },
      );
    }

    return showModalBottomSheet<ScannerResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: PosColors.scrim,
      elevation: 0,
      sheetAnimationStyle: const AnimationStyle(
        duration: Motion.surfaceEnter,
        reverseDuration: Motion.surfaceExit,
        curve: Motion.surfaceEnterCurve,
        reverseCurve: Motion.surfaceExitCurve,
      ),
      builder: buildModal,
    );
  }

  static Operator? resolveOperatorBadge(String rawPayload, List<Operator> operators) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final lower = trimmed.toLowerCase();
    var normalized = lower;
    const prefixes = <String>['pos:badge:', 'badge:', 'op:'];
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

  String get _manualLabel => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => 'Operator badge ID',
    ScannerMode.supervisorOverrideQr => 'Override token payload',
    ScannerMode.skuScan => 'SKU or barcode',
    ScannerMode.receiptLookupScan => 'Order ID or RRN',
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
          tone: CalloutTone.warning,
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
          tone: CalloutTone.warning,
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
        tone: CalloutTone.success,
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
          tone: CalloutTone.warning,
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
        tone: CalloutTone.success,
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
      _feedback = _ScanFeedback(tone: CalloutTone.success, title: title, message: rawPayload);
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

    return ModalSheet(
      isBlocking: widget.isBlocking,
      showCloseButton: false,
      maxWidth: ModalSheet.minDialogWidth,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const Divider(height: 1, color: PosColors.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(Spacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildViewfinder(),
                if (feedback != null) ...<Widget>[
                  const SizedBox(height: Spacing.md),
                  CalloutBanner(
                    tone: feedback.tone,
                    title: feedback.title,
                    message: feedback.message,
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: Spacing.md),
                _buildManualInputRow(),
                const SizedBox(height: Spacing.lg),
                PrimaryButton(label: 'Done Scanning', onPressed: _handleDone),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.xl, Spacing.md, Spacing.sm, Spacing.md),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _modalTitle,
              style: PosTypography.titleMd,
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
                    ? PosColors.primaryContainer
                    : PosColors.surfaceSubtle,
                foregroundColor: _torchEnabled ? PosColors.primary : PosColors.onSurface,
              ),
              icon: Icon(
                _torchEnabled ? LucideIcons.flashlight : LucideIcons.flashlightOff,
                size: PosIconSize.lg,
              ),
            ),
          ),
          if (!widget.isBlocking) ...<Widget>[
            const SizedBox(width: Spacing.xs),
            IconButton(
              onPressed: _handleClose,
              tooltip: 'Close scanner',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(LucideIcons.x, color: PosColors.onSurfaceVariant),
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
        borderRadius: Radii.controlRadius,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: PosColors.onSurface),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (!widget.useMockViewfinder && controller != null)
                MobileScanner(
                  controller: controller,
                  onDetect: _handleBarcodeCapture,
                  errorBuilder: (context, error) =>
                      ScannerErrorFallback(error: error, fallbackHint: _cameraErrorFallbackHint),
                )
              else
                const ColoredBox(color: PosColors.onSurface),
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
                  right: Spacing.sm,
                  bottom: Spacing.sm,
                  child: Semantics(
                    button: true,
                    label: 'Simulate scan',
                    child: Material(
                      color: PosColors.primaryContainer,
                      shape: const RoundedRectangleBorder(borderRadius: Radii.pillRadius),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _handlePayload(mockPayload),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Spacing.md,
                              vertical: Spacing.sm,
                            ),
                            child: Center(
                              child: Text(
                                'Simulate Scan',
                                style: PosTypography.labelSm.copyWith(
                                  color: PosColors.onPrimaryContainer,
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
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 220,
              height: 108,
              child: CustomPaint(
                painter: const _ReticlePainter(color: PosColors.primary),
                child: Center(
                  child: widget.useMockViewfinder
                      ? const PosAnimatedIcon(
                          LucideIcons.scanQrCode,
                          size: PosIconSize.xxl,
                          color: PosColors.surfaceSubtle,
                          loop: true,
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: Spacing.md),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: PosColors.scrim,
                borderRadius: Radii.pillRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
                child: Text(
                  _guideLabel,
                  textAlign: TextAlign.center,
                  style: PosTypography.labelSm.copyWith(color: PosColors.onPrimary),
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
          child: PosTextField(
            controller: _manualController,
            labelText: _manualLabel,
            isMonospace: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submitManualInput(),
          ),
        ),
        const SizedBox(width: Spacing.sm),
        SecondaryButton(label: _submitLabel, onPressed: _submitManualInput),
      ],
    );
  }
}

class ScannerErrorFallback extends StatelessWidget {
  const ScannerErrorFallback({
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
      color: PosColors.onSurface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PosAnimatedIcon(
                isPermissionDenied ? LucideIcons.cameraOff : LucideIcons.videoOff,
                size: PosIconSize.xxl,
                color: PosColors.surfaceSubtle,
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                title,
                textAlign: TextAlign.center,
                style: PosTypography.titleMd.copyWith(color: PosColors.onPrimary),
              ),
              const SizedBox(height: Spacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: PosTypography.labelMd.copyWith(color: PosColors.surfaceSubtle),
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

  final CalloutTone tone;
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

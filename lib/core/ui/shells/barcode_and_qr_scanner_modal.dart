import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/copy/strings/scanner_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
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
    return PosModalSheet.present<ScannerResult>(
      context: context,
      isBlocking: isBlocking,
      builder: (sheetContext) => BarcodeAndQrScannerModal(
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
      ),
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
    ScannerMode.operatorBadgeScan => context.strings.scanner.badgeTitle,
    ScannerMode.supervisorOverrideQr => context.strings.scanner.overrideTitle,
    ScannerMode.skuScan => context.strings.scanner.skuTitle,
    ScannerMode.receiptLookupScan => context.strings.scanner.receiptTitle,
  };

  String get _guideLabel => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => context.strings.scanner.badgeGuide,
    ScannerMode.supervisorOverrideQr => context.strings.scanner.overrideGuide,
    ScannerMode.skuScan => context.strings.scanner.skuGuide,
    ScannerMode.receiptLookupScan => context.strings.scanner.receiptGuide,
  };

  String get _manualLabel => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => context.strings.scanner.badgeField,
    ScannerMode.supervisorOverrideQr => context.strings.scanner.overrideField,
    ScannerMode.skuScan => context.strings.scanner.skuField,
    ScannerMode.receiptLookupScan => context.strings.scanner.receiptField,
  };

  String get _submitLabel => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => context.strings.common.apply,
    ScannerMode.supervisorOverrideQr => context.strings.common.apply,
    ScannerMode.skuScan => context.strings.common.add,
    ScannerMode.receiptLookupScan => context.strings.common.find,
  };

  String get _cameraErrorFallbackHint => switch (widget.mode) {
    ScannerMode.operatorBadgeScan => context.strings.scanner.badgeFallback,
    ScannerMode.supervisorOverrideQr => context.strings.scanner.overrideFallback,
    ScannerMode.skuScan => context.strings.scanner.skuFallback,
    ScannerMode.receiptLookupScan => context.strings.scanner.receiptFallback,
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
        _feedback = _ScanFeedback(
          tone: CalloutTone.warning,
          title: (strings) => strings.codeRequiredTitle,
          message: (strings) => strings.codeRequiredMessage,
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
        _handleRawPayload(trimmed, title: (strings) => strings.codeCaptured);
      case ScannerMode.receiptLookupScan:
        _handleRawPayload(trimmed, title: (strings) => strings.receiptCaptured);
    }
  }

  void _handleOperatorBadge(String rawPayload) {
    final operator = BarcodeAndQrScannerModal.resolveOperatorBadge(rawPayload, widget.operators);
    if (operator == null) {
      setState(() {
        _feedback = _ScanFeedback(
          tone: CalloutTone.warning,
          title: (strings) => strings.badgeUnknownTitle,
          message: (strings) => strings.badgeUnknownMessage(rawPayload),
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
        title: (_) => operator.displayName,
        message: (_) => '${operator.role.wireValue} · ${operator.id}',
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
        _feedback = _ScanFeedback(
          tone: CalloutTone.warning,
          title: (strings) => strings.overrideRequiredTitle,
          message: (strings) => strings.overrideRequiredMessage,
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
        title: (strings) => strings.overrideCaptured,
        message: (_) => preview,
      );
    });
    _manualController.clear();
    widget.onOverridePayloadCaptured?.call(normalized);
    widget.onScanResult?.call(result);
  }

  void _handleRawPayload(
    String rawPayload, {
    required String Function(ScannerStrings strings) title,
  }) {
    final result = ScannerResult(mode: widget.mode, rawPayload: rawPayload);
    setState(() {
      _lastResult = result;
      _feedback = _ScanFeedback(
        tone: CalloutTone.success,
        title: title,
        message: (_) => rawPayload,
      );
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

    return PosModalSheet(
      isBlocking: widget.isBlocking,
      showCloseButton: false,
      maxWidth: PosModalSheet.minDialogWidth,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ScannerHeader(
            title: _modalTitle,
            torchEnabled: _torchEnabled,
            isBlocking: widget.isBlocking,
            onToggleTorch: _toggleTorch,
            onClose: _handleClose,
          ),
          const Divider(height: 1, color: PosColors.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(Spacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _ScannerViewfinder(
                  controller: _scannerController,
                  useMockViewfinder: widget.useMockViewfinder,
                  mockScanPayload: widget.mockScanPayload,
                  fallbackHint: _cameraErrorFallbackHint,
                  guideLabel: _guideLabel,
                  onDetect: _handleBarcodeCapture,
                  onPayload: _handlePayload,
                ),
                if (feedback != null) ...<Widget>[
                  const SizedBox(height: Spacing.md),
                  PosCalloutBanner(
                    tone: feedback.tone,
                    title: feedback.title(context.strings.scanner),
                    message: feedback.message(context.strings.scanner),
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: Spacing.md),
                _ManualInputRow(
                  controller: _manualController,
                  label: _manualLabel,
                  submitLabel: _submitLabel,
                  onSubmit: _submitManualInput,
                ),
                const SizedBox(height: Spacing.lg),
                PosPrimaryButton(
                  label: context.strings.scanner.doneScanning,
                  onPressed: _handleDone,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerHeader extends StatelessWidget {
  const _ScannerHeader({
    required this.title,
    required this.torchEnabled,
    required this.isBlocking,
    required this.onToggleTorch,
    required this.onClose,
  });

  final String title;
  final bool torchEnabled;
  final bool isBlocking;
  final VoidCallback onToggleTorch;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.xl, Spacing.md, Spacing.sm, Spacing.md),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: PosTypography.titleMd,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Semantics(
            toggled: torchEnabled,
            label: context.strings.scanner.toggleFlashlight,
            button: true,
            child: IconButton(
              onPressed: onToggleTorch,
              tooltip: context.strings.scanner.toggleFlashlight,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(
                backgroundColor: torchEnabled
                    ? PosColors.primaryContainer
                    : PosColors.surfaceSubtle,
                foregroundColor: torchEnabled ? PosColors.primary : PosColors.onSurface,
              ),
              icon: Icon(
                torchEnabled ? LucideIcons.flashlight : LucideIcons.flashlightOff,
                size: PosIconSize.lg,
              ),
            ),
          ),
          if (!isBlocking) ...<Widget>[
            const SizedBox(width: Spacing.xs),
            IconButton(
              onPressed: onClose,
              tooltip: context.strings.scanner.closeScanner,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(LucideIcons.x, color: PosColors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScannerViewfinder extends StatelessWidget {
  const _ScannerViewfinder({
    required this.controller,
    required this.useMockViewfinder,
    required this.mockScanPayload,
    required this.fallbackHint,
    required this.guideLabel,
    required this.onDetect,
    required this.onPayload,
  });

  final MobileScannerController? controller;
  final bool useMockViewfinder;
  final String? mockScanPayload;
  final String fallbackHint;
  final String guideLabel;
  final void Function(BarcodeCapture capture) onDetect;
  final ValueChanged<String> onPayload;

  @override
  Widget build(BuildContext context) {
    final mockPayload = mockScanPayload;
    final controller = this.controller;

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: ClipRRect(
        borderRadius: Radii.controlRadius,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: PosColors.onSurface),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (!useMockViewfinder && controller != null)
                MobileScanner(
                  controller: controller,
                  onDetect: onDetect,
                  errorBuilder: (context, error) =>
                      ScannerErrorFallback(error: error, fallbackHint: fallbackHint),
                )
              else
                const ColoredBox(color: PosColors.onSurface),
              if (useMockViewfinder || controller == null)
                _ReticleOverlay(useMockViewfinder: useMockViewfinder, guideLabel: guideLabel)
              else
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: controller,
                  builder: (context, scannerState, _) {
                    if (scannerState.error != null) {
                      return const SizedBox.shrink();
                    }
                    return _ReticleOverlay(
                      useMockViewfinder: useMockViewfinder,
                      guideLabel: guideLabel,
                    );
                  },
                ),
              if (useMockViewfinder && mockPayload != null)
                Positioned(
                  right: Spacing.sm,
                  bottom: Spacing.sm,
                  child: Semantics(
                    button: true,
                    label: context.strings.scanner.simulateScanLabel,
                    child: Material(
                      color: PosColors.primaryContainer,
                      shape: const RoundedRectangleBorder(borderRadius: Radii.pillRadius),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onPayload(mockPayload),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Spacing.md,
                              vertical: Spacing.sm,
                            ),
                            child: Center(
                              child: Text(
                                context.strings.scanner.simulateScan,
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
}

class _ReticleOverlay extends StatelessWidget {
  const _ReticleOverlay({required this.useMockViewfinder, required this.guideLabel});

  final bool useMockViewfinder;
  final String guideLabel;

  @override
  Widget build(BuildContext context) {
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
                  child: useMockViewfinder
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
                  guideLabel,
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
}

class _ManualInputRow extends StatelessWidget {
  const _ManualInputRow({
    required this.controller,
    required this.label,
    required this.submitLabel,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String label;
  final String submitLabel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: PosTextField(
            controller: controller,
            labelText: label,
            isMonospace: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
          ),
        ),
        const SizedBox(width: Spacing.sm),
        PosSecondaryButton(label: submitLabel, onPressed: onSubmit),
      ],
    );
  }
}

class ScannerErrorFallback extends StatelessWidget {
  const ScannerErrorFallback({required this.error, this.fallbackHint, super.key});

  final MobileScannerException error;
  final String? fallbackHint;

  @override
  Widget build(BuildContext context) {
    final hint = fallbackHint ?? context.strings.scanner.codeFallback;
    final isPermissionDenied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    final title = isPermissionDenied
        ? context.strings.scanner.permissionTitle
        : context.strings.scanner.unavailableTitle;
    final message = isPermissionDenied ? context.strings.scanner.permissionMessage(hint) : hint;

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
  final String Function(ScannerStrings strings) title;
  final String Function(ScannerStrings strings) message;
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

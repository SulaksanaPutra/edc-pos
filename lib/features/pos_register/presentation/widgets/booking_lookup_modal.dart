import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
import 'package:pos/domain/entities/venue_booking.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_cubit.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/booking_lookup_result_panel.dart';
import 'package:pos/ports/booking_port.dart';

class BookingLookupModal extends StatefulWidget {
  const BookingLookupModal({
    required this.onProceedToPayment,
    super.key,
    this.onCheckInCompleted,
    this.onClose,
    this.useMockViewfinder = false,
    this.simulatedScanStream,
  });

  final ValueChanged<VenueBooking> onProceedToPayment;
  final ValueChanged<VenueBooking>? onCheckInCompleted;
  final VoidCallback? onClose;
  final bool useMockViewfinder;
  final Stream<String>? simulatedScanStream;

  static Future<void> show({
    required BuildContext context,
    required BookingPort bookingPort,
    required ValueChanged<VenueBooking> onProceedToPayment,
    ValueChanged<VenueBooking>? onCheckInCompleted,
    bool useMockViewfinder = false,
    Stream<String>? simulatedScanStream,
  }) {
    return ModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => BlocProvider<BookingLookupCubit>(
        create: (_) => BookingLookupCubit(bookingPort: bookingPort),
        child: Center(
          child: BookingLookupModal(
            useMockViewfinder: useMockViewfinder,
            simulatedScanStream: simulatedScanStream,
            onProceedToPayment: (booking) {
              Navigator.of(dialogContext).pop();
              onProceedToPayment(booking);
            },
            onCheckInCompleted: onCheckInCompleted,
            onClose: () => Navigator.of(dialogContext).maybePop(),
          ),
        ),
      ),
    );
  }

  @override
  State<BookingLookupModal> createState() => _BookingLookupModalState();
}

class _BookingLookupModalState extends State<BookingLookupModal> {
  final TextEditingController _codeController = TextEditingController();
  MobileScannerController? _scannerController;
  StreamSubscription<String>? _simulatedSubscription;
  final Stopwatch _captureDebounceWatch = Stopwatch()..start();
  String? _lastCameraPayload;
  int _lastCameraCaptureMs = -1500;

  @override
  void initState() {
    super.initState();
    if (!widget.useMockViewfinder) {
      _scannerController = MobileScannerController();
    }
    _simulatedSubscription = widget.simulatedScanStream?.listen(_submitCode);
  }

  @override
  void didUpdateWidget(covariant BookingLookupModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.simulatedScanStream != widget.simulatedScanStream) {
      unawaited(_simulatedSubscription?.cancel());
      _simulatedSubscription = widget.simulatedScanStream?.listen(_submitCode);
    }
  }

  @override
  void dispose() {
    unawaited(_simulatedSubscription?.cancel());
    if (_scannerController case final MobileScannerController controller) {
      unawaited(controller.dispose());
    }
    _codeController.dispose();
    super.dispose();
  }

  void _handleBarcodeCapture(BarcodeCapture capture) {
    final nowMs = _captureDebounceWatch.elapsedMilliseconds;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue == null || rawValue.isEmpty) {
        continue;
      }
      if (rawValue == _lastCameraPayload && nowMs - _lastCameraCaptureMs < 1500) {
        return;
      }
      _lastCameraPayload = rawValue;
      _lastCameraCaptureMs = nowMs;
      _submitCode(rawValue);
      return;
    }
  }

  void _submitCode(String rawCode) {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _codeController.text = trimmed;
    unawaited(context.read<BookingLookupCubit>().lookupCode(trimmed));
  }

  void _resetSearch() {
    _codeController.clear();
    context.read<BookingLookupCubit>().reset();
  }

  @override
  Widget build(BuildContext context) {
    return ModalSheet(
      maxWidth: 500,
      title: 'Booking & Guest Pass',
      onClose: widget.onClose,
      child: BlocConsumer<BookingLookupCubit, BookingLookupState>(
        listenWhen: (previous, current) =>
            previous.phase != current.phase && current.phase == BookingLookupPhase.checkedIn,
        listener: (context, state) {
          final booking = state.booking;
          if (booking != null) {
            widget.onCheckInCompleted?.call(booking);
          }
        },
        builder: (context, state) {
          final booking = state.booking;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (booking == null) ...<Widget>[
                InsetContainer(
                  hasBorder: true,
                  child: _scannerController != null
                      ? ClipRRect(
                          borderRadius: Radii.controlRadius,
                          child: SizedBox(
                            height: 168,
                            child: MobileScanner(
                              key: const ValueKey<String>('booking-live-mobile-scanner'),
                              controller: _scannerController,
                              onDetect: _handleBarcodeCapture,
                              errorBuilder: (context, error) => ScannerErrorFallback(
                                key: const ValueKey<String>('booking-scanner-error-fallback'),
                                error: error,
                                fallbackHint: 'Enter your booking code below.',
                              ),
                            ),
                          ),
                        )
                      : const Padding(
                          padding: EdgeInsets.symmetric(vertical: Spacing.sm),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconBadge(
                                icon: LucideIcons.qrCode,
                                size: IconBadgeSize.xl,
                                shape: IconBadgeShape.circle,
                                animate: true,
                                loop: true,
                              ),
                              SizedBox(height: Spacing.sm),
                              Text(
                                'Ready to Scan Booking QR',
                                style: PosTypography.titleMd,
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: Spacing.xs),
                              Text(
                                'Hold your table booking or guest list QR in front of the camera.',
                                style: PosTypography.bodyMd,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: Spacing.md),
              ],
              if (state.errorMessage case final String message) ...<Widget>[
                CalloutBanner(
                  key: const ValueKey<String>('booking-lookup-error-banner'),
                  tone: CalloutTone.warning,
                  title: 'Booking Lookup Failed',
                  message: message,
                  isLiveRegion: true,
                ),
                const SizedBox(height: Spacing.md),
              ],
              if (booking != null)
                BookingLookupResultPanel(
                  booking: booking,
                  state: state,
                  onProceedToPayment: () => widget.onProceedToPayment(booking),
                  onConfirmFreeCheckIn: () =>
                      unawaited(context.read<BookingLookupCubit>().confirmFreeCheckIn()),
                  onScanAnother: _resetSearch,
                  onDone: widget.onClose ?? () => Navigator.of(context).maybePop(),
                )
              else ...<Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: PosTextField(
                        key: const ValueKey<String>('booking-code-input'),
                        controller: _codeController,
                        labelText: 'Booking Code',
                        hintText: 'e.g., VIP-101 or GL-888',
                        textInputAction: TextInputAction.done,
                        onSubmitted: _submitCode,
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    SizedBox(
                      width: 112,
                      child: PrimaryButton(
                        key: const ValueKey<String>('booking-find-btn'),
                        label: 'Find',
                        isLoading: state.phase == BookingLookupPhase.loading,
                        enableTapGuard: false,
                        onPressed: state.isBusy ? null : () => _submitCode(_codeController.text),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                SecondaryButton(
                  key: const ValueKey<String>('booking-close-btn'),
                  label: 'Cancel',
                  onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

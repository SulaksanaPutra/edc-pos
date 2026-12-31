import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/register/presentation/bloc/booking_lookup_bloc.dart';
import 'package:pos/features/register/presentation/widgets/booking_lookup_result_panel.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BookingLookupModal extends StatefulWidget {
  const BookingLookupModal({
    required this.onProceedToPayment,
    super.key,
    this.onCheckInCompleted,
    this.onClose,
  });

  final ValueChanged<Booking> onProceedToPayment;
  final ValueChanged<Booking>? onCheckInCompleted;
  final VoidCallback? onClose;

  static Future<void> show({
    required BuildContext context,
    required BookingPort bookingPort,
    required ValueChanged<Booking> onProceedToPayment,
    required String terminalId,
    ValueChanged<Booking>? onCheckInCompleted,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => BlocProvider<BookingLookupBloc>(
        create: (_) =>
            BookingLookupBloc(bookingPort: bookingPort, terminalId: terminalId)
              ..add(const BookingLookupSessionStarted()),
        child: Center(
          child: BookingLookupModal(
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

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submitCode(String rawCode) {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _codeController.text = trimmed;
    context.read<BookingLookupBloc>().add(BookingLookupCodeSubmitted(trimmed));
  }

  void _resetSearch() {
    _codeController.clear();
    context.read<BookingLookupBloc>().add(const BookingLookupResetRequested());
  }

  @override
  Widget build(BuildContext context) {
    return PosModalSheet(
      maxWidth: 500,
      title: context.strings.register.bookingPass,
      onClose: widget.onClose,
      child: BlocConsumer<BookingLookupBloc, BookingLookupState>(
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
          final session = state.session;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (booking == null) ...<Widget>[
                PosInsetContainer(
                  key: const ValueKey<String>('booking-pos-qr-card'),
                  hasBorder: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      PosSmoothStepSwitcher(
                        animateSize: false,
                        slide: false,
                        crossfade: true,
                        child: session != null && !state.isCreatingSession
                            ? DecoratedBox(
                                key: const ValueKey<String>('booking-qr-ready'),
                                decoration: const BoxDecoration(
                                  color: PosColors.surface,
                                  borderRadius: Radii.cardRadius,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(Spacing.sm),
                                  child: QrImageView(
                                    key: const ValueKey<String>('booking-session-qr-code'),
                                    data: session.qrPayload,
                                    size: 164,
                                    backgroundColor: PosColors.surface,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: PosColors.onSurface,
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape: QrDataModuleShape.square,
                                      color: PosColors.onSurface,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox(
                                key: ValueKey<String>('booking-qr-loading'),
                                height: 164,
                                child: Center(child: CircularProgressIndicator()),
                              ),
                      ),
                      const SizedBox(height: Spacing.sm),
                      Text(
                        context.strings.register.bookingScanHint,
                        style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.md),
              ],
              if (state.errorMessage case final Notice notice) ...<Widget>[
                PosCalloutBanner(
                  key: const ValueKey<String>('booking-lookup-error-banner'),
                  tone: CalloutTone.warning,
                  title: context.strings.register.bookingLookupFailed,
                  message: context.strings.notices.text(notice),
                  isLiveRegion: true,
                ),
                const SizedBox(height: Spacing.md),
              ],
              if (booking != null)
                BookingLookupResultPanel(
                  booking: booking,
                  state: state,
                  onProceedToPayment: () => widget.onProceedToPayment(booking),
                  onConfirmFreeCheckIn: () => context.read<BookingLookupBloc>().add(
                    const BookingLookupFreeCheckInConfirmed(),
                  ),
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
                        labelText: context.strings.register.orEnterBooking,
                        hintText: context.strings.register.bookingHint,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _submitCode,
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    SizedBox(
                      width: 112,
                      child: PosPrimaryButton(
                        key: const ValueKey<String>('booking-find-btn'),
                        label: context.strings.common.find,
                        isLoading: state.phase == BookingLookupPhase.loading,
                        enableTapGuard: false,
                        onPressed: state.isBusy ? null : () => _submitCode(_codeController.text),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: PosSecondaryButton(
                        key: const ValueKey<String>('booking-refresh-qr-btn'),
                        label: context.strings.register.refreshQr,
                        leadingIcon: LucideIcons.refreshCw,
                        onPressed: state.isCreatingSession
                            ? null
                            : () => context.read<BookingLookupBloc>().add(
                                const BookingLookupSessionStarted(),
                              ),
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: PosSecondaryButton(
                        key: const ValueKey<String>('booking-close-btn'),
                        label: context.strings.common.cancel,
                        onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

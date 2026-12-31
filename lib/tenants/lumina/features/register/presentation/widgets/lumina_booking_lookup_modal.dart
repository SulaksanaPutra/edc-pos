import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/register_cart_gateway.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/register/presentation/widgets/replace_booking_modal.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';
import 'package:pos/tenants/lumina/features/register/presentation/bloc/lumina_booking_lookup_bloc.dart';
import 'package:pos/tenants/lumina/ports/lumina_booking_port.dart';

class LuminaBookingLookupModal extends StatelessWidget {
  const LuminaBookingLookupModal({required this.cartGateway, super.key});

  final RegisterCartGateway cartGateway;

  static Future<void> show({
    required BuildContext context,
    required RegisterCartGateway cartGateway,
    required LuminaBookingPort bookingPort,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (_) => BlocProvider<LuminaBookingLookupBloc>(
        create: (_) =>
            LuminaBookingLookupBloc(bookingPort: bookingPort)
              ..add(const LuminaBookingLookupLoaded()),
        child: LuminaBookingLookupModal(cartGateway: cartGateway),
      ),
    );
  }

  Future<void> _addToTicket(BuildContext context, LuminaBooking booking) async {
    final next = booking.toBooking();
    final isConfirmed = await ReplaceBookingModal.confirmIfNeeded(
      context: context,
      current: cartGateway.current.activeBooking,
      next: next,
    );
    if (!context.mounted) {
      return;
    }
    if (!isConfirmed) {
      Navigator.of(context).pop();
      return;
    }
    cartGateway.applyBookingCheckIn(next);
    Navigator.of(context).pop();
    PosToast.show(
      context,
      message: context.strings.bookingList.added(booking.serviceName, booking.clientName),
    );
  }

  void _completeFreeCheckIn(BuildContext context, LuminaBooking booking) {
    Navigator.of(context).pop();
    PosToast.show(
      context,
      message: context.strings.bookingList.checkedIn(booking.clientName, booking.serviceName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = context.posCopy;
    final palette = context.posColors;

    return PosModalSheet(
      maxWidth: 540,
      title: context.strings.bookingList.todaysBookings(copy.bookingNoun),
      child: BlocConsumer<LuminaBookingLookupBloc, LuminaBookingLookupState>(
        listenWhen: (previous, current) =>
            previous.phase != current.phase &&
            current.phase == LuminaBookingLookupPhase.checkedIn &&
            current.checkedInBooking != null,
        listener: (context, state) {
          final booking = state.checkedInBooking;
          if (booking != null) {
            _completeFreeCheckIn(context, booking);
          }
        },
        builder: (context, state) {
          final bloc = context.read<LuminaBookingLookupBloc>();
          final stylists = state.stylists;
          final bookings = state.filteredBookings;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (state.errorMessage case final message?) ...<Widget>[
                PosCalloutBanner(
                  key: const ValueKey<String>('lumina-booking-error-banner'),
                  tone: CalloutTone.warning,
                  title: context.strings.bookingList.loadFailed(copy.bookingNoun),
                  message: context.strings.notices.text(message),
                  isLiveRegion: true,
                ),
                const SizedBox(height: Spacing.md),
              ],
              PosSmoothStepSwitcher(
                child: switch ((bookings.isEmpty, state.phase)) {
                  (true, LuminaBookingLookupPhase.loading) => const Padding(
                    key: ValueKey<String>('lumina-booking-loading'),
                    padding: EdgeInsets.symmetric(vertical: Spacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  (true, _) => Column(
                    key: const ValueKey<String>('lumina-booking-empty'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      PosEmptyState(
                        icon: LucideIcons.calendarHeart,
                        title: context.strings.bookingList.noneScheduled(copy.bookingNoun),
                        message: context.strings.bookingList.emptyMessage(copy.bookingNoun),
                      ),
                      const SizedBox(height: Spacing.md),
                      PosSecondaryButton(
                        key: const ValueKey<String>('lumina-booking-retry-btn'),
                        label: context.strings.bookingList.refresh,
                        leadingIcon: LucideIcons.refreshCw,
                        onPressed: () => bloc.add(const LuminaBookingLookupLoaded()),
                      ),
                    ],
                  ),
                  (false, _) => Column(
                    key: const ValueKey<String>('lumina-booking-list'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (stylists.isNotEmpty) ...<Widget>[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              PosFilterChip(
                                key: const ValueKey<String>('salon-stylist-chip-all'),
                                label: context.strings.bookingList.allStylists,
                                size: PosFilterChipSize.compact,
                                selected: state.selectedStylist == null,
                                onSelected: (_) =>
                                    bloc.add(const LuminaBookingLookupStylistSelected(null)),
                              ),
                              const SizedBox(width: Spacing.xs),
                              for (final stylist in stylists) ...<Widget>[
                                PosFilterChip(
                                  key: ValueKey<String>('salon-stylist-chip-$stylist'),
                                  label: stylist,
                                  size: PosFilterChipSize.compact,
                                  selected: state.selectedStylist == stylist,
                                  onSelected: (_) =>
                                      bloc.add(LuminaBookingLookupStylistSelected(stylist)),
                                ),
                                const SizedBox(width: Spacing.xs),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: Spacing.md),
                      ],
                      for (final item in bookings) ...<Widget>[
                        PosSurfaceCard(
                          key: ValueKey<String>('salon-appt-${item.code}'),
                          onTap: state.isBusy || !item.canCheckIn
                              ? null
                              : item.hasBalanceDue
                              ? () => unawaited(_addToTicket(context, item))
                              : () => bloc.add(LuminaBookingLookupFreeCheckInConfirmed(item)),
                          semanticLabel: !item.canCheckIn
                              ? '${item.clientName}, ${item.serviceName}, ${context.strings.bookingList.statusName(item.statusLabel)}'
                              : item.hasBalanceDue
                              ? context.strings.bookingList.addToTicket(
                                  item.serviceName,
                                  item.clientName,
                                )
                              : context.strings.bookingList.checkIn(
                                  item.clientName,
                                  item.serviceName,
                                ),
                          child: Row(
                            children: <Widget>[
                              const PosIconBadge(
                                icon: LucideIcons.sparkles,
                                size: IconBadgeSize.lg,
                              ),
                              const SizedBox(width: Spacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '${item.clientName} · ${item.timeSlot}',
                                      style: PosTypography.titleMd.copyWith(
                                        color: palette.onSurface,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: Spacing.xxs),
                                    Text(
                                      context.strings.bookingList.serviceWith(
                                        item.serviceName,
                                        item.stylistName,
                                        item.code,
                                      ),
                                      style: PosTypography.bodyMd.copyWith(
                                        color: palette.onSurfaceVariant,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: Spacing.md),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    context.strings.bookingList.statusName(item.statusLabel),
                                    style: PosTypography.labelSm.copyWith(
                                      color: item.statusLabel == 'Arrived'
                                          ? palette.onSuccessContainer
                                          : palette.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: Spacing.xxs),
                                  PosCurrencyText(
                                    amountMinor: item.price.minor,
                                    style: PosTypography.titleMd.copyWith(color: palette.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Spacing.sm),
                      ],
                    ],
                  ),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

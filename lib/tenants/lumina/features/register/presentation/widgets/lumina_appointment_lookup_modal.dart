import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/register_cart_gateway.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';

class LuminaAppointmentLookupModal extends StatefulWidget {
  const LuminaAppointmentLookupModal({required this.cartGateway, super.key});

  final RegisterCartGateway cartGateway;

  static Future<void> show({
    required BuildContext context,
    required RegisterCartGateway cartGateway,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (_) => LuminaAppointmentLookupModal(cartGateway: cartGateway),
    );
  }

  @override
  State<LuminaAppointmentLookupModal> createState() => _LuminaAppointmentLookupModalState();
}

final class _LuminaAppointmentItem {
  const _LuminaAppointmentItem({
    required this.code,
    required this.clientName,
    required this.stylistName,
    required this.serviceName,
    required this.timeSlot,
    required this.priceMinor,
    required this.statusLabel,
  });

  final String code;
  final String clientName;
  final String stylistName;
  final String serviceName;
  final String timeSlot;
  final int priceMinor;
  final String statusLabel;
}

class _LuminaAppointmentLookupModalState extends State<LuminaAppointmentLookupModal> {
  static const List<String> _stylists = <String>['All Stylists', 'Nadia', 'Rina', 'Sari'];

  static const List<_LuminaAppointmentItem> _appointments = <_LuminaAppointmentItem>[
    _LuminaAppointmentItem(
      code: 'APT-104',
      clientName: 'Maya Kartika',
      stylistName: 'Nadia',
      serviceName: 'Balayage Color',
      timeSlot: '10:30 AM',
      priceMinor: 65000000,
      statusLabel: 'Arrived',
    ),
    _LuminaAppointmentItem(
      code: 'APT-108',
      clientName: 'Dewi Lestari',
      stylistName: 'Rina',
      serviceName: 'Japanese Head Spa',
      timeSlot: '11:00 AM',
      priceMinor: 35000000,
      statusLabel: 'Confirmed',
    ),
    _LuminaAppointmentItem(
      code: 'APT-112',
      clientName: 'Clara Tan',
      stylistName: 'Sari',
      serviceName: 'Gel Manicure',
      timeSlot: '11:45 AM',
      priceMinor: 22000000,
      statusLabel: 'Confirmed',
    ),
  ];

  String _selectedStylist = 'All Stylists';

  List<_LuminaAppointmentItem> get _filteredAppointments {
    if (_selectedStylist == 'All Stylists') {
      return _appointments;
    }
    return _appointments
        .where((item) => item.stylistName == _selectedStylist)
        .toList(growable: false);
  }

  void _checkIn(_LuminaAppointmentItem item) {
    widget.cartGateway.addCustomItem(
      name: '${item.serviceName} (${item.stylistName})',
      unitPriceMinor: item.priceMinor,
    );
    Navigator.of(context).pop();
    PosToast.show(
      context,
      message: 'Checked in ${item.clientName} for ${item.serviceName}',
      tone: PosToastTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = context.posCopy;
    final palette = context.posColors;
    final appointments = _filteredAppointments;

    return PosModalSheet(
      maxWidth: 540,
      title: 'Today’s ${copy.bookingNoun}s',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Custom Salon & Spa plugin replacing default booking lookup',
            style: PosTypography.bodyMd.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: Spacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final stylist in _stylists) ...<Widget>[
                  PosFilterChip(
                    key: ValueKey<String>('salon-stylist-chip-$stylist'),
                    label: stylist,
                    size: PosFilterChipSize.compact,
                    selected: _selectedStylist == stylist,
                    onSelected: (_) => setState(() => _selectedStylist = stylist),
                  ),
                  const SizedBox(width: Spacing.xs),
                ],
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          for (final item in appointments) ...<Widget>[
            PosSurfaceCard(
              key: ValueKey<String>('salon-appt-${item.code}'),
              onTap: () => _checkIn(item),
              semanticLabel: 'Check in ${item.clientName} for ${item.serviceName}',
              child: Row(
                children: <Widget>[
                  const PosIconBadge(
                    icon: LucideIcons.sparkles,
                    tone: IconBadgeTone.primarySoft,
                    size: IconBadgeSize.lg,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${item.clientName} · ${item.timeSlot}',
                          style: PosTypography.titleMd.copyWith(color: palette.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: Spacing.xxs),
                        Text(
                          '${item.serviceName} with ${item.stylistName} (${item.code})',
                          style: PosTypography.bodyMd.copyWith(color: palette.onSurfaceVariant),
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
                        item.statusLabel,
                        style: PosTypography.labelSm.copyWith(
                          color: item.statusLabel == 'Arrived'
                              ? palette.onSuccessContainer
                              : palette.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: Spacing.xxs),
                      PosCurrencyText(
                        amountMinor: item.priceMinor,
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
    );
  }
}

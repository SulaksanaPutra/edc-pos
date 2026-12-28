import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/empty_state.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';

class TransactionHistoryView extends StatelessWidget {
  const TransactionHistoryView({
    required this.entries,
    required this.searchQuery,
    required this.selectedStatus,
    required this.onSearchChanged,
    required this.onStatusSelected,
    required this.onSelectEntry,
    required this.onOpenReceiptQrScan,
    super.key,
  });

  static const List<String> statuses = <String>[
    'All',
    'Unsettled',
    'Settled',
    'Partially Refunded',
    'Voided',
  ];

  final List<TransactionHistoryEntry> entries;
  final String searchQuery;
  final String selectedStatus;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onStatusSelected;
  final ValueChanged<TransactionHistoryEntry> onSelectEntry;
  final VoidCallback onOpenReceiptQrScan;

  String _subtitleFor(TransactionHistoryEntry entry) {
    final parts = <String>[];
    final cleanRrn = entry.rrn.trim();
    if (cleanRrn.isNotEmpty && cleanRrn != '-') {
      parts.add(cleanRrn.toUpperCase().startsWith('RRN') ? cleanRrn : 'RRN $cleanRrn');
    }
    final cleanPan = entry.maskedPan.trim();
    if (cleanPan.isNotEmpty && cleanPan != '-') {
      parts.add(cleanPan);
    }
    parts.add(entry.statusLabel);
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final filtered = entries
        .where((entry) => entry.matches(query: searchQuery, statusFilter: selectedStatus))
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: PosTextField(
                        key: const ValueKey<String>('history-search-field'),
                        initialValue: searchQuery,
                        labelText: 'Search Order ID, ref, or card last 4',
                        onChanged: onSearchChanged,
                        scrollPadding: const EdgeInsets.only(bottom: 120),
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    SecondaryButton(
                      key: const ValueKey<String>('history-qr-scan-btn'),
                      label: 'Scan QR',
                      leadingIcon: LucideIcons.scanQrCode,
                      onPressed: onOpenReceiptQrScan,
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
                Wrap(
                  spacing: Spacing.xs,
                  runSpacing: Spacing.xs,
                  children: <Widget>[
                    for (final status in statuses)
                      PosFilterChip(
                        key: ValueKey<String>('history-status-$status'),
                        label: status,
                        selected: status == selectedStatus,
                        size: PosFilterChipSize.compact,
                        onSelected: (_) => onStatusSelected(status),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyState(
                    icon: LucideIcons.searchX,
                    title: 'No matching transactions',
                    message: 'Try a different order number, search term, or status filter.',
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const SizedBox(height: Spacing.xs),
                    itemBuilder: (context, index) {
                      final entry = filtered[index];
                      return SurfaceCard(
                        child: InkWell(
                          key: ValueKey<String>('history-row-${entry.orderId}'),
                          borderRadius: Radii.controlRadius,
                          onTap: () => onSelectEntry(entry),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: Spacing.md,
                              runSpacing: Spacing.xs,
                              children: <Widget>[
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Order #${entry.orderId} · ${entry.railLabel}',
                                      style: PosTypography.titleMd.copyWith(
                                        color: PosColors.onSurface,
                                      ),
                                    ),
                                    Text(
                                      _subtitleFor(entry),
                                      style: PosTypography.bodyMd.copyWith(
                                        color: PosColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                CurrencyText(
                                  amountMinor: entry.amountMinor,
                                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

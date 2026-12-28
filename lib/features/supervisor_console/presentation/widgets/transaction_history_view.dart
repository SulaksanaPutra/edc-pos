import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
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

    return SingleChildScrollView(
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
                      child: TextFormField(
                        key: const ValueKey<String>('history-search-field'),
                        initialValue: searchQuery,
                        onChanged: onSearchChanged,
                        scrollPadding: const EdgeInsets.only(bottom: 120),
                        decoration: const InputDecoration(
                          labelText: 'Search Order ID, ref, or card last 4',
                          border: OutlineInputBorder(borderRadius: Radii.controlRadius),
                        ),
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('history-qr-scan-btn'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(112, 48),
                        shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
                        foregroundColor: PosColors.onSurface,
                      ),
                      onPressed: onOpenReceiptQrScan,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: const Text('Scan QR'),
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
          if (filtered.isEmpty)
            InsetContainer(
              hasBorder: true,
              child: Text(
                'No matching transactions found.',
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
              ),
            )
          else
            for (final entry in filtered) ...<Widget>[
              SurfaceCard(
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
                              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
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
              ),
              const SizedBox(height: Spacing.xs),
            ],
        ],
      ),
    );
  }
}

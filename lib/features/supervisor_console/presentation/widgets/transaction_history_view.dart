import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:flutter/material.dart';

/// Supervisor Console Tab 2: Transaction History & Filter Table (`#74`).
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
      padding: const EdgeInsets.all(AegisSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AegisSurfaceCard(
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
                          border: OutlineInputBorder(borderRadius: AegisRadii.controlRadius),
                        ),
                      ),
                    ),
                    const SizedBox(width: AegisSpacing.sm),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('history-qr-scan-btn'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(112, 48),
                        shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                        foregroundColor: AegisColors.onSurface,
                      ),
                      onPressed: onOpenReceiptQrScan,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: const Text('Scan QR'),
                    ),
                  ],
                ),
                const SizedBox(height: AegisSpacing.sm),
                Wrap(
                  spacing: AegisSpacing.xs,
                  runSpacing: AegisSpacing.xs,
                  children: <Widget>[
                    for (final status in statuses)
                      AegisFilterChip(
                        key: ValueKey<String>('history-status-$status'),
                        label: status,
                        selected: status == selectedStatus,
                        size: AegisFilterChipSize.compact,
                        onSelected: (_) => onStatusSelected(status),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
          if (filtered.isEmpty)
            AegisInsetContainer(
              hasBorder: true,
              child: Text(
                'No matching transactions found.',
                style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
              ),
            )
          else
            for (final entry in filtered) ...<Widget>[
              AegisSurfaceCard(
                child: InkWell(
                  key: ValueKey<String>('history-row-${entry.orderId}'),
                  borderRadius: AegisRadii.controlRadius,
                  onTap: () => onSelectEntry(entry),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AegisSpacing.xs),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AegisSpacing.md,
                      runSpacing: AegisSpacing.xs,
                      children: <Widget>[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Order #${entry.orderId} · ${entry.railLabel}',
                              style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                            ),
                            Text(
                              _subtitleFor(entry),
                              style: AegisTypography.bodyMd.copyWith(
                                color: AegisColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        AegisCurrencyText(
                          amountMinor: entry.amountMinor,
                          style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AegisSpacing.xs),
            ],
        ],
      ),
    );
  }
}

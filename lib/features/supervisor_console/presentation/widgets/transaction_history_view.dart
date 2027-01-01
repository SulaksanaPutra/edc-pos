import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_search_field.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_status_labels.dart';

class TransactionHistoryView extends StatefulWidget {
  const TransactionHistoryView({
    required this.entries,
    required this.searchQuery,
    required this.selectedStatus,
    required this.onSearchChanged,
    required this.onStatusSelected,
    required this.onSelectEntry,
    required this.onOpenReceiptQrScan,
    this.settledMatches = const <TransactionHistoryEntry>[],
    super.key,
  });

  static const double _maxContentWidth = 820;

  static const List<TransactionStatus?> statuses = <TransactionStatus?>[
    null,
    ...TransactionStatus.values,
  ];

  final List<TransactionHistoryEntry> entries;
  final List<TransactionHistoryEntry> settledMatches;
  final String searchQuery;
  final TransactionStatus? selectedStatus;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<TransactionStatus?> onStatusSelected;
  final ValueChanged<TransactionHistoryEntry> onSelectEntry;
  final VoidCallback onOpenReceiptQrScan;

  @override
  State<TransactionHistoryView> createState() => _TransactionHistoryViewState();
}

class _TransactionHistoryViewState extends State<TransactionHistoryView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.searchQuery;
  }

  @override
  void didUpdateWidget(covariant TransactionHistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.searchQuery,
        selection: TextSelection.collapsed(offset: widget.searchQuery.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
    parts.add(context.strings.supervisor.transactionStatus(entry.status));
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.entries
        .where(
          (entry) => entry.matches(query: widget.searchQuery, statusFilter: widget.selectedStatus),
        )
        .followedBy(
          widget.settledMatches.where(
            (match) =>
                (widget.selectedStatus == null || match.status == widget.selectedStatus) &&
                !widget.entries.any((entry) => entry.orderId == match.orderId),
          ),
        )
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.all(Spacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: TransactionHistoryView._maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PosSearchField(
                key: const ValueKey<String>('history-search-field'),
                controller: _searchController,
                hintText: context.strings.supervisor.searchHint,
                onChanged: widget.onSearchChanged,
                onScanTap: widget.onOpenReceiptQrScan,
                scanButtonKey: const ValueKey<String>('history-qr-scan-btn'),
                scanSemanticLabel: context.strings.supervisor.scanReceiptQr,
              ),
              SizedBox(height: Spacing.sm),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                children: <Widget>[
                  for (final status in TransactionHistoryView.statuses)
                    PosFilterChip(
                      key: ValueKey<String>('history-status-${status?.keyLabel ?? 'All'}'),
                      label: context.strings.supervisor.transactionStatus(status),
                      selected: status == widget.selectedStatus,
                      onSelected: (_) => widget.onStatusSelected(status),
                    ),
                ],
              ),
              SizedBox(height: Spacing.lg),
              Expanded(
                child: filtered.isEmpty
                    ? PosEmptyState(
                        icon: LucideIcons.searchX,
                        title: context.strings.supervisor.noMatches,
                        message: context.strings.supervisor.noMatchesMessage,
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) => SizedBox(height: Spacing.sm),
                        itemBuilder: (context, index) {
                          final entry = filtered[index];
                          return PosSurfaceCard(
                            key: ValueKey<String>('history-row-${entry.orderId}'),
                            padding: EdgeInsets.symmetric(
                              horizontal: Spacing.lg,
                              vertical: Spacing.md,
                            ),
                            onTap: () => widget.onSelectEntry(entry),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '${context.strings.common.orderNumber(entry.orderId)} · ${context.strings.common.paymentMethod(entry.paymentMethod)}',
                                        style: PosTypography.titleMd.copyWith(
                                          color: PosColors.onSurface,
                                        ),
                                      ),
                                      SizedBox(height: Spacing.xxs),
                                      Text(
                                        _subtitleFor(entry),
                                        style: PosTypography.monoSm.copyWith(
                                          color: PosColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: Spacing.md),
                                PosCurrencyText(
                                  amountMinor: entry.amountMinor,
                                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

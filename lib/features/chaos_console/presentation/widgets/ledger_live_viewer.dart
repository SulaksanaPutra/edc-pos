import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/features/chaos_console/application/live_ledger_row.dart';

class LedgerLiveViewer extends StatelessWidget {
  const LedgerLiveViewer({
    required this.ledgerHeadSequence,
    required this.rows,
    required this.onBackToRegister,
    super.key,
  });

  final int ledgerHeadSequence;
  final List<LiveLedgerRow> rows;
  final VoidCallback onBackToRegister;

  @override
  Widget build(BuildContext context) {
    final totalDebit = rows.fold<int>(0, (sum, row) => sum + row.debitMinor);
    final totalCredit = rows.fold<int>(0, (sum, row) => sum + row.creditMinor);
    final deltaMinor = totalDebit - totalCredit;
    final balanced = deltaMinor == 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: <Widget>[
              OutlinedButton.icon(
                key: const ValueKey<String>('ledger-back-register-btn'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 48),
                  shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
                  foregroundColor: PosColors.onSurface,
                ),
                onPressed: onBackToRegister,
                icon: const Icon(LucideIcons.arrowLeft, size: PosIconSize.md),
                label: const Text('Register'),
              ),
              Text(
                'Latest Entry #$ledgerHeadSequence',
                style: PosTypography.monoSm.copyWith(color: PosColors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          SurfaceCard(
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.md,
                      vertical: Spacing.lg,
                    ),
                    child: Text(
                      'No ledger entries yet. Complete a transaction to see entries here.',
                      key: const ValueKey<String>('ledger-empty-state-text'),
                      textAlign: TextAlign.center,
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const <DataColumn>[
                        DataColumn(label: Text('Seq')),
                        DataColumn(label: Text('Account')),
                        DataColumn(label: Text('Debit')),
                        DataColumn(label: Text('Credit')),
                        DataColumn(label: Text('SHA-256')),
                      ],
                      rows: <DataRow>[
                        for (final row in rows)
                          DataRow(
                            cells: <DataCell>[
                              DataCell(Text('#${row.sequence}')),
                              DataCell(Text('${row.accountCode}-${row.accountName}')),
                              DataCell(CurrencyText(amountMinor: row.debitMinor)),
                              DataCell(CurrencyText(amountMinor: row.creditMinor)),
                              DataCell(Text(row.entryHashPrefix)),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: Spacing.md),
          CalloutBanner(
            key: const ValueKey<String>('ledger-conservation-banner'),
            tone: balanced ? CalloutTone.success : CalloutTone.warning,
            title: balanced ? 'Ledger Balanced' : 'Ledger Out of Balance',
            message: balanced
                ? 'Total debits equal total credits (difference: Rp 0).'
                : 'Debits and credits differ by ${IdrFormatter.format(deltaMinor.abs())}.',
          ),
        ],
      ),
    );
  }
}

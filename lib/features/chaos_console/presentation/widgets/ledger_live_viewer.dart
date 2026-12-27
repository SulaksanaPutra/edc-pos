import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:aegistill_mpos/features/chaos_console/application/live_ledger_row.dart';
import 'package:flutter/material.dart';

/// Light-Mode Screen 06B Double-Entry Ledger Live Viewer (`#86`, TOK-08).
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
      padding: const EdgeInsets.all(AegisSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AegisSpacing.sm,
            runSpacing: AegisSpacing.sm,
            children: <Widget>[
              OutlinedButton.icon(
                key: const ValueKey<String>('ledger-back-register-btn'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 48),
                  shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                  foregroundColor: AegisColors.onSurface,
                ),
                onPressed: onBackToRegister,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Register'),
              ),
              Text(
                'Latest Entry #$ledgerHeadSequence',
                style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: AegisSpacing.md),
          AegisSurfaceCard(
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AegisSpacing.md,
                      vertical: AegisSpacing.lg,
                    ),
                    child: Text(
                      'No ledger entries yet. Complete a transaction to see entries here.',
                      key: const ValueKey<String>('ledger-empty-state-text'),
                      textAlign: TextAlign.center,
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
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
                              DataCell(AegisCurrencyText(amountMinor: row.debitMinor)),
                              DataCell(AegisCurrencyText(amountMinor: row.creditMinor)),
                              DataCell(Text(row.entryHashPrefix)),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: AegisSpacing.md),
          AegisCalloutBanner(
            key: const ValueKey<String>('ledger-conservation-banner'),
            tone: balanced ? AegisCalloutTone.success : AegisCalloutTone.warning,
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

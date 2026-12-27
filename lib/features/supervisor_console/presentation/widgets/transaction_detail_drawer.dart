import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:flutter/material.dart';

/// Screen 05C Transaction Detail & Void/Refund Slide-Over Drawer (`#77`).
class TransactionDetailDrawer extends StatelessWidget {
  const TransactionDetailDrawer({
    required this.orderId,
    required this.statusLabel,
    required this.operatorId,
    required this.timestampLabel,
    required this.railLabel,
    required this.maskedPan,
    required this.rrn,
    required this.authCode,
    required this.tid,
    required this.originalMinor,
    required this.refundedMinor,
    required this.availableMinor,
    required this.batchOpen,
    required this.ledgerLines,
    required this.onTriggerReversal,
    this.operatorName,
    super.key,
  });

  final String orderId;
  final String statusLabel;
  final String operatorId;
  final String? operatorName;
  final String timestampLabel;
  final String railLabel;
  final String maskedPan;
  final String rrn;
  final String authCode;
  final String tid;
  final int originalMinor;
  final int refundedMinor;
  final int availableMinor;
  final bool batchOpen;
  final List<CoaLedgerLine> ledgerLines;
  final VoidCallback onTriggerReversal;

  String get _displayOperator {
    final explicitName = operatorName?.trim();
    if (explicitName != null && explicitName.isNotEmpty) {
      return explicitName;
    }
    final trimmedId = operatorId.trim();
    if (trimmedId.isEmpty) {
      return 'Unknown Operator';
    }
    if (trimmedId.startsWith('op-')) {
      return trimmedId
          .replaceFirst(RegExp(r'^op-'), '')
          .replaceAll(RegExp(r'-\d+$'), '')
          .replaceAll('-', ' ')
          .split(' ')
          .where((part) => part.isNotEmpty)
          .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
          .join(' ');
    }
    return trimmedId;
  }

  bool _hasValue(String value) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty && trimmed != '-';
  }

  @override
  Widget build(BuildContext context) {
    final totalDebit = ledgerLines.fold<int>(0, (sum, line) => sum + line.debitMinor);
    final totalCredit = ledgerLines.fold<int>(0, (sum, line) => sum + line.creditMinor);
    final balanced = totalDebit == totalCredit;
    final detailRows = <(String, String)>[
      if (_hasValue(railLabel)) ('Method', railLabel),
      if (_hasValue(maskedPan)) ('Card', maskedPan),
      if (_hasValue(rrn)) ('Reference', rrn),
      if (_hasValue(authCode)) ('Auth Code', authCode),
      if (_hasValue(tid)) ('Terminal', tid),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AegisSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AegisSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Order #$orderId · $statusLabel',
                      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    AegisCurrencyText(
                      amountMinor: originalMinor,
                      style: AegisTypography.displayLg.copyWith(color: AegisColors.onSurface),
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    Text(
                      '$_displayOperator · $timestampLabel',
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (detailRows.isNotEmpty) ...<Widget>[
                const SizedBox(height: AegisSpacing.sm),
                AegisInsetContainer(
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Payment Details',
                        style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                      ),
                      const SizedBox(height: AegisSpacing.sm),
                      for (var i = 0; i < detailRows.length; i++) ...<Widget>[
                        _DetailRow(label: detailRows[i].$1, value: detailRows[i].$2),
                        if (i < detailRows.length - 1) const SizedBox(height: AegisSpacing.xs),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AegisSpacing.sm),
              AegisInsetContainer(
                hasBorder: true,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _RefundMetric(label: 'Original', amountMinor: originalMinor),
                    ),
                    Expanded(
                      child: _RefundMetric(label: 'Refunded', amountMinor: refundedMinor),
                    ),
                    Expanded(
                      child: _RefundMetric(label: 'Available', amountMinor: availableMinor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AegisSpacing.sm),
              AegisSurfaceCard(
                child: ExpansionTile(
                  key: const ValueKey<String>('drawer-coa-disclosure'),
                  title: Text(
                    balanced ? 'Ledger Balanced' : 'Ledger Out of Balance',
                    style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                  ),
                  children: <Widget>[
                    for (final line in ledgerLines)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AegisSpacing.sm,
                          vertical: AegisSpacing.xs,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '${line.accountCode} ${line.accountName}',
                                style: AegisTypography.bodyMd.copyWith(
                                  color: AegisColors.onSurface,
                                ),
                              ),
                            ),
                            AegisCurrencyText(
                              amountMinor: line.debitMinor > 0 ? line.debitMinor : line.creditMinor,
                              style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AegisSpacing.md),
              AegisPrimaryButton(
                key: const ValueKey<String>('drawer-reversal-cta'),
                label: batchOpen ? 'Void Transaction' : 'Issue Refund',
                onPressed: availableMinor > 0 ? onTriggerReversal : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: AegisSpacing.sm),
        Flexible(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
          ),
        ),
      ],
    );
  }
}

class _RefundMetric extends StatelessWidget {
  const _RefundMetric({required this.label, required this.amountMinor});

  final String label;
  final int amountMinor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AegisTypography.labelSm.copyWith(color: AegisColors.onSurfaceVariant)),
        const SizedBox(height: AegisSpacing.xs),
        AegisCurrencyText(
          amountMinor: amountMinor,
          style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
        ),
      ],
    );
  }
}

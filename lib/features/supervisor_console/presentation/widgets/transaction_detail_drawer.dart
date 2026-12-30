import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/supervisor_console/application/coa_ledger_line.dart';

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
    this.isEmbeddedInDrawer = false,
    super.key,
  });

  final String orderId;
  final String statusLabel;
  final String operatorId;
  final String? operatorName;
  final bool isEmbeddedInDrawer;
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
          .replaceFirst(RegExp('^op-'), '')
          .replaceAll(RegExp(r'-\d+$'), '')
          .replaceAll('-', ' ')
          .split(' ')
          .where((part) => part.isNotEmpty)
          .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
          .join(' ');
    }
    return trimmedId;
  }

  StatusTone get _statusTone {
    final normalized = statusLabel.toLowerCase();
    if (normalized == 'settled') {
      return StatusTone.ready;
    }
    if (normalized.contains('refund') || normalized == 'unsettled') {
      return StatusTone.warning;
    }
    return StatusTone.neutral;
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
    final hasRefundActivity = refundedMinor > 0;

    final detailRows = <(String, String, bool)>[
      if (_hasValue(_displayOperator)) ('Cashier', _displayOperator, false),
      if (_hasValue(timestampLabel)) ('Time', timestampLabel, true),
      if (_hasValue(railLabel)) ('Method', railLabel, false),
      if (_hasValue(maskedPan)) ('Card', maskedPan, true),
      if (_hasValue(rrn)) ('Reference', rrn, true),
      if (_hasValue(authCode)) ('Auth Code', authCode, true),
      if (_hasValue(tid)) ('Terminal', tid, true),
    ];

    final summaryHeader = Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Order $orderId',
            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
          ),
        ),
        const SizedBox(width: Spacing.sm),
        PosStatusPill(label: statusLabel, tone: _statusTone, showDot: false),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isEmbeddedInDrawer)
          summaryHeader
        else
          PosSurfaceCard(padding: const EdgeInsets.all(Spacing.xl), child: summaryHeader),
        if (hasRefundActivity) ...<Widget>[
          const SizedBox(height: Spacing.md),
          PosInsetContainer(
            tone: InsetContainerTone.warning,
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _RefundMetric(
                    label: 'Refunded',
                    amountMinor: refundedMinor,
                    foregroundColor: PosColors.onWarningContainer,
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: _RefundMetric(
                    label: 'Available',
                    amountMinor: availableMinor,
                    foregroundColor: PosColors.onWarningContainer,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Spacing.lg),
        PosInsetContainer(
          hasBorder: true,
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Amount',
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  ),
                  const SizedBox(width: Spacing.md),
                  PosCurrencyText(
                    amountMinor: originalMinor,
                    style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
                  ),
                ],
              ),
              for (var i = 0; i < detailRows.length; i++) ...<Widget>[
                const Divider(color: PosColors.outlineVariant, height: Spacing.lg),
                _DetailRow(
                  label: detailRows[i].$1,
                  value: detailRows[i].$2,
                  isMonospace: detailRows[i].$3,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Spacing.md),
        PosSurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.xs),
          child: ExpansionTile(
            key: const ValueKey<String>('drawer-coa-disclosure'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: Spacing.md),
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              balanced ? 'Ledger Balanced' : 'Ledger Out of Balance',
              style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
            ),
            children: <Widget>[
              for (final line in ledgerLines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${line.accountCode} ${line.accountName}',
                          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: Spacing.sm),
                      PosCurrencyText(
                        amountMinor: line.debitMinor > 0 ? line.debitMinor : line.creditMinor,
                        style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Spacing.lg),
        PosPrimaryButton(
          key: const ValueKey<String>('drawer-reversal-cta'),
          label: batchOpen ? 'Void Transaction' : 'Issue Refund',
          onPressed: availableMinor > 0 ? onTriggerReversal : null,
        ),
      ],
    );

    if (isEmbeddedInDrawer) {
      return content;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(padding: const EdgeInsets.all(Spacing.xl), child: content),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, required this.isMonospace});

  final String label;
  final String value;
  final bool isMonospace;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant)),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: PosTypography.bodyMd.copyWith(
              color: PosColors.onSurface,
              fontWeight: FontWeight.w500,
              fontFeatures: isMonospace ? PosTypography.tabularFeatures : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _RefundMetric extends StatelessWidget {
  const _RefundMetric({
    required this.label,
    required this.amountMinor,
    required this.foregroundColor,
    this.alignEnd = false,
  });

  final String label;
  final int amountMinor;
  final Color foregroundColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: PosTypography.labelSm.copyWith(color: foregroundColor)),
        const SizedBox(height: Spacing.xxs),
        PosCurrencyText(
          amountMinor: amountMinor,
          style: PosTypography.labelLg.copyWith(color: foregroundColor),
        ),
      ],
    );
  }
}

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:flutter/material.dart';

/// Immutable display row for [AegisDoubleEntryLedgerTable].
@immutable
final class AegisLedgerEntryRow {
  const AegisLedgerEntryRow({
    required this.sequence,
    required this.debitAccount,
    required this.creditAccount,
    required this.amountMinor,
    required this.status,
    required this.cryptographicHash,
  });

  /// Monotonic journal sequence number.
  final int sequence;

  /// Canonical debit account code (for example `1020-MERCHANT_CLEARING`).
  final String debitAccount;

  /// Canonical credit account code (for example `4010-GROSS_SALES`).
  final String creditAccount;

  /// Integer IDR minor-unit posting amount.
  final int amountMinor;

  /// Posting status label (for example `COMMITTED`, `REVERSED`).
  final String status;

  /// SHA-256 chain hash rendered without clipping.
  final String cryptographicHash;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AegisLedgerEntryRow &&
            other.sequence == sequence &&
            other.debitAccount == debitAccount &&
            other.creditAccount == creditAccount &&
            other.amountMinor == amountMinor &&
            other.status == status &&
            other.cryptographicHash == cryptographicHash;
  }

  @override
  int get hashCode =>
      Object.hash(sequence, debitAccount, creditAccount, amountMinor, status, cryptographicHash);
}

/// Pure UI double-entry ledger audit table obeying TOK-04, TOK-08, and FIN-01.
///
/// Always wrapped in `SingleChildScrollView(scrollDirection: Axis.horizontal)`
/// with explicit minimum column widths so canonical 8-account CoA codes and
/// full SHA-256 hashes never clip at `1180x820` or `390x844`.
class AegisDoubleEntryLedgerTable extends StatelessWidget {
  const AegisDoubleEntryLedgerTable({
    required this.entries,
    super.key,
    this.netDeltaMinor = 0,
    this.emptyMessage = 'No ledger entries recorded yet.',
    this.balancedLabel = 'Balanced',
    this.unbalancedLabel = 'Unbalanced Ledger Alert',
    this.scrollController,
  });

  /// Ordered journal rows rendered inside the horizontally scrollable grid.
  final List<AegisLedgerEntryRow> entries;

  /// Computed DR minus CR delta in integer IDR minor units (`0` when balanced).
  final int netDeltaMinor;

  /// Message shown when [entries] is empty.
  final String emptyMessage;

  /// Footer status label shown when [netDeltaMinor] is `0`.
  final String balancedLabel;

  /// Footer alert label shown when [netDeltaMinor] is non-zero.
  final String unbalancedLabel;

  /// Optional controller for programmatic horizontal scrolling.
  final ScrollController? scrollController;

  static const double seqColumnWidth = 56;
  static const double accountColumnWidth = 340;
  static const double valueColumnWidth = 148;
  static const double statusColumnWidth = 128;
  static const double hashColumnWidth = 540;
  static const double _cellPadding = AegisSpacing.md;
  static const double _combinedTableWidth =
      seqColumnWidth +
      accountColumnWidth +
      valueColumnWidth +
      statusColumnWidth +
      hashColumnWidth +
      (_cellPadding * 10);

  @override
  Widget build(BuildContext context) {
    final isBalanced = netDeltaMinor == 0;
    final footerBg = isBalanced ? AegisColors.successContainer : AegisColors.errorContainer;
    final footerBorder = isBalanced ? AegisColors.success : AegisColors.error;
    final footerFg = isBalanced ? AegisColors.onSuccessContainer : AegisColors.onErrorContainer;
    final footerIcon = isBalanced ? Icons.verified_outlined : Icons.error_outline_rounded;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AegisColors.surfaceContainer,
        borderRadius: AegisRadii.cardRadius,
        border: Border.all(color: AegisColors.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: AegisRadii.cardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SingleChildScrollView(
              key: const ValueKey<String>('aegis-ledger-horizontal-scroll'),
              controller: scrollController,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _combinedTableWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const _LedgerHeaderRow(),
                    if (entries.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(AegisSpacing.xl),
                        child: Text(
                          emptyMessage,
                          style: AegisTypography.monoSm.copyWith(
                            color: AegisColors.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < entries.length; i++)
                        _LedgerDataRow(entry: entries[i], showDivider: i < entries.length - 1),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              key: const ValueKey<String>('aegis-ledger-balance-footer'),
              decoration: BoxDecoration(
                color: footerBg,
                border: Border(top: BorderSide(color: footerBorder)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.lg,
                  vertical: AegisSpacing.md,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(footerIcon, size: 18, color: footerFg),
                    const SizedBox(width: AegisSpacing.sm),
                    Expanded(
                      child: Text(
                        isBalanced ? balancedLabel : unbalancedLabel,
                        style: AegisTypography.labelMd.copyWith(
                          color: footerFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AegisSpacing.md),
                    AegisCurrencyText(
                      amountMinor: netDeltaMinor,
                      showPlusSign: !isBalanced,
                      color: footerFg,
                      style: AegisTypography.monoSm.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: AegisSpacing.xs),
                    Text('Net Delta', style: AegisTypography.labelSm.copyWith(color: footerFg)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerHeaderRow extends StatelessWidget {
  const _LedgerHeaderRow();

  @override
  Widget build(BuildContext context) {
    final headerStyle = AegisTypography.labelSm.copyWith(color: AegisColors.onSurfaceVariant);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AegisColors.surfaceSubtle,
        border: Border(bottom: BorderSide(color: AegisColors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.seqColumnWidth,
            child: Text('Seq', style: headerStyle),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.accountColumnWidth,
            child: Text('Account (DR -> CR)', style: headerStyle),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.valueColumnWidth,
            child: Text('Amount (IDR)', style: headerStyle, textAlign: TextAlign.end),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.statusColumnWidth,
            child: Text('Status', style: headerStyle),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.hashColumnWidth,
            child: Text('Cryptographic Hash', style: headerStyle),
          ),
        ],
      ),
    );
  }
}

class _LedgerDataRow extends StatelessWidget {
  const _LedgerDataRow({required this.entry, required this.showDivider});

  final AegisLedgerEntryRow entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final border = showDivider
        ? const Border(bottom: BorderSide(color: AegisColors.outlineVariant))
        : null;

    return DecoratedBox(
      decoration: BoxDecoration(border: border),
      child: Row(
        children: <Widget>[
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.seqColumnWidth,
            child: Text(entry.sequence.toString(), style: AegisTypography.monoSm, softWrap: false),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.accountColumnWidth,
            child: Text(
              '${entry.debitAccount} -> ${entry.creditAccount}',
              style: AegisTypography.monoSm,
              softWrap: false,
            ),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.valueColumnWidth,
            child: AegisCurrencyText(
              amountMinor: entry.amountMinor,
              style: AegisTypography.monoSm,
              textAlign: TextAlign.end,
              softWrap: false,
            ),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.statusColumnWidth,
            child: Text(
              entry.status,
              style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurfaceVariant),
              softWrap: false,
            ),
          ),
          _LedgerCell(
            width: AegisDoubleEntryLedgerTable.hashColumnWidth,
            child: Text(
              entry.cryptographicHash,
              style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurfaceVariant),
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _LedgerCell extends StatelessWidget {
  const _LedgerCell({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width + (AegisSpacing.md * 2),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.md, vertical: AegisSpacing.md),
        child: child,
      ),
    );
  }
}

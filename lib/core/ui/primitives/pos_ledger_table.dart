import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';

@immutable
final class LedgerEntryRow {
  const LedgerEntryRow({
    required this.sequence,
    required this.debitAccount,
    required this.creditAccount,
    required this.amountMinor,
    required this.status,
    required this.cryptographicHash,
  });

  final int sequence;

  final String debitAccount;

  final String creditAccount;

  final int amountMinor;

  final String status;

  final String cryptographicHash;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LedgerEntryRow &&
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

class PosDoubleEntryLedgerTable extends StatelessWidget {
  const PosDoubleEntryLedgerTable({
    required this.entries,
    super.key,
    this.netDeltaMinor = 0,
    this.emptyMessage,
    this.balancedLabel,
    this.unbalancedLabel,
    this.scrollController,
  });

  final List<LedgerEntryRow> entries;

  final int netDeltaMinor;

  final String? emptyMessage;

  final String? balancedLabel;

  final String? unbalancedLabel;

  final ScrollController? scrollController;

  static const double seqColumnWidth = 56;
  static const double accountColumnWidth = 340;
  static const double valueColumnWidth = 148;
  static const double statusColumnWidth = 128;
  static const double hashColumnWidth = 540;
  static const double _cellPadding = Spacing.md;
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
    final footerBg = isBalanced ? PosColors.successContainer : PosColors.errorContainer;
    final footerBorder = isBalanced ? PosColors.success : PosColors.error;
    final footerFg = isBalanced ? PosColors.onSuccessContainer : PosColors.onErrorContainer;
    final footerIcon = isBalanced ? LucideIcons.badgeCheck : LucideIcons.circleAlert;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: PosColors.surfaceContainer,
        borderRadius: Radii.cardRadius,
        border: Border.all(color: PosColors.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: Radii.cardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SingleChildScrollView(
              key: const ValueKey<String>('pos-ledger-horizontal-scroll'),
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
                        padding: const EdgeInsets.all(Spacing.xl),
                        child: Text(
                          emptyMessage ?? context.strings.common.ledgerEmpty,
                          style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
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
              key: const ValueKey<String>('pos-ledger-balance-footer'),
              decoration: BoxDecoration(
                color: footerBg,
                border: Border(top: BorderSide(color: footerBorder)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
                child: Row(
                  children: <Widget>[
                    Icon(footerIcon, size: PosIconSize.md, color: footerFg),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: Text(
                        isBalanced
                            ? (balancedLabel ?? context.strings.common.ledgerBalanced)
                            : (unbalancedLabel ?? context.strings.common.ledgerUnbalanced),
                        style: PosTypography.labelMd.copyWith(
                          color: footerFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: Spacing.md),
                    PosCurrencyText(
                      amountMinor: netDeltaMinor,
                      showPlusSign: !isBalanced,
                      color: footerFg,
                      style: PosTypography.monoSm.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: Spacing.xs),
                    Text(
                      context.strings.common.ledgerNetDelta,
                      style: PosTypography.labelSm.copyWith(color: footerFg),
                    ),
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
    final headerStyle = PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: PosColors.surfaceSubtle,
        border: Border(bottom: BorderSide(color: PosColors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.seqColumnWidth,
            child: Text(context.strings.common.ledgerSeq, style: headerStyle),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.accountColumnWidth,
            child: Text(context.strings.common.ledgerAccount, style: headerStyle),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.valueColumnWidth,
            child: Text(
              context.strings.common.ledgerAmount,
              style: headerStyle,
              textAlign: TextAlign.end,
            ),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.statusColumnWidth,
            child: Text(context.strings.common.status, style: headerStyle),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.hashColumnWidth,
            child: Text(context.strings.common.ledgerHash, style: headerStyle),
          ),
        ],
      ),
    );
  }
}

class _LedgerDataRow extends StatelessWidget {
  const _LedgerDataRow({required this.entry, required this.showDivider});

  final LedgerEntryRow entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final border = showDivider
        ? const Border(bottom: BorderSide(color: PosColors.outlineVariant))
        : null;

    return DecoratedBox(
      decoration: BoxDecoration(border: border),
      child: Row(
        children: <Widget>[
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.seqColumnWidth,
            child: Text(entry.sequence.toString(), style: PosTypography.monoSm, softWrap: false),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.accountColumnWidth,
            child: Text(
              '${entry.debitAccount} -> ${entry.creditAccount}',
              style: PosTypography.monoSm,
              softWrap: false,
            ),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.valueColumnWidth,
            child: PosCurrencyText(
              amountMinor: entry.amountMinor,
              style: PosTypography.monoSm,
              textAlign: TextAlign.end,
              softWrap: false,
            ),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.statusColumnWidth,
            child: Text(
              entry.status,
              style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
              softWrap: false,
            ),
          ),
          _LedgerCell(
            width: PosDoubleEntryLedgerTable.hashColumnWidth,
            child: Text(
              entry.cryptographicHash,
              style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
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
      width: width + (Spacing.md * 2),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.md),
        child: child,
      ),
    );
  }
}

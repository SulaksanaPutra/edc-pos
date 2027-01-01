import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/copy/strings/supervisor_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';

class OperationalExceptionDesk extends StatelessWidget {
  const OperationalExceptionDesk({
    required this.items,
    required this.onRequestSupervisorAction,
    super.key,
  });

  static const double _maxContentWidth = 820;

  final List<ExceptionDeskItem> items;
  final ValueChanged<ExceptionDeskItem> onRequestSupervisorAction;

  String _displayTitle(SupervisorStrings strings, String rawType) {
    final normalized = rawType.toLowerCase().replaceAll('_', '');
    if (normalized == 'lateqris' || normalized == 'latewebhookcapture') {
      return strings.lateQris;
    }
    if (normalized == 'pendingautoreversal') {
      return strings.moneyReturnUnconfirmed;
    }
    if (normalized == 'stuckcompensation') {
      return strings.pendingSplitReversal;
    }
    if (normalized == 'offlinedeclined' ||
        normalized == 'offlinecapturedeclined' ||
        normalized == 'declinedofflinereplay') {
      return strings.offlineDeclined;
    }
    if (normalized == 'chargedaftercancel') {
      return strings.chargedAfterCancel;
    }
    if (normalized == 'eodmismatch') {
      return strings.dayTotalsMismatch;
    }
    if (normalized == 'unresolvedtimeout') {
      return strings.unresolvedTimeout;
    }
    return rawType
        .replaceAll('_', ' ')
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }

  String _displaySummary(SupervisorStrings strings, String rawSummary) {
    return rawSummary
        .replaceAll(
          RegExp('Split Leg 2 declined; Leg 1 reversal awaiting ack', caseSensitive: false),
          strings.splitDeclinedSummary,
        )
        .replaceAll(RegExp(r'\bwebhook\b', caseSensitive: false), strings.summaryPaymentNotice)
        .replaceAll(RegExp('post-expiry', caseSensitive: false), strings.summaryAfterExpiry)
        .replaceAll(
          RegExp('awaiting ack', caseSensitive: false),
          strings.summaryPendingConfirmation,
        )
        .replaceAll(RegExp(r'\bLeg 1\b', caseSensitive: false), strings.summaryFirstPayment)
        .replaceAll(RegExp(r'\bLeg 2\b', caseSensitive: false), strings.summarySecondPayment);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(Spacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (items.isEmpty) {
                return PosCalloutBanner(
                  tone: CalloutTone.success,
                  title: context.strings.supervisor.allResolved,
                  message: context.strings.supervisor.allResolvedMessage,
                );
              }

              final useTwoColumns = constraints.maxWidth >= 600;
              if (useTwoColumns) {
                final rows = <Widget>[];
                for (var i = 0; i < items.length; i += 2) {
                  final first = items[i];
                  final second = i + 1 < items.length ? items[i + 1] : null;
                  if (i > 0) {
                    rows.add(SizedBox(height: Spacing.md));
                  }
                  rows.add(
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            child: _ExceptionCard(
                              item: first,
                              title: _displayTitle(context.strings.supervisor, first.exceptionType),
                              summary: _displaySummary(context.strings.supervisor, first.summary),
                              onAction: () => onRequestSupervisorAction(first),
                              stretchActionToBottom: true,
                            ),
                          ),
                          SizedBox(width: Spacing.md),
                          Expanded(
                            child: second == null
                                ? const SizedBox.shrink()
                                : _ExceptionCard(
                                    item: second,
                                    title: _displayTitle(
                                      context.strings.supervisor,
                                      second.exceptionType,
                                    ),
                                    summary: _displaySummary(
                                      context.strings.supervisor,
                                      second.summary,
                                    ),
                                    onAction: () => onRequestSupervisorAction(second),
                                    stretchActionToBottom: true,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var i = 0; i < items.length; i++) ...<Widget>[
                    if (i > 0) SizedBox(height: Spacing.md),
                    _ExceptionCard(
                      item: items[i],
                      title: _displayTitle(context.strings.supervisor, items[i].exceptionType),
                      summary: _displaySummary(context.strings.supervisor, items[i].summary),
                      onAction: () => onRequestSupervisorAction(items[i]),
                      stretchActionToBottom: false,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ExceptionCard extends StatelessWidget {
  const _ExceptionCard({
    required this.item,
    required this.title,
    required this.summary,
    required this.onAction,
    required this.stretchActionToBottom,
  });

  final ExceptionDeskItem item;
  final String title;
  final String summary;
  final VoidCallback onAction;
  final bool stretchActionToBottom;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.supervisor;
    return PosSurfaceCard(
      key: ValueKey<String>('exception-card-${item.exceptionId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: PosTypography.titleMd.copyWith(color: PosColors.onSurface)),
                    SizedBox(height: Spacing.xxs),
                    Text(
                      context.strings.common.order(item.orderId),
                      style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              SizedBox(width: Spacing.md),
              PosCurrencyText(
                amountMinor: item.amountMinor,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              ),
            ],
          ),
          SizedBox(height: Spacing.sm),
          Text(summary, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
          if (item.exceptionType == 'lateQris' && item.targetOrderAlreadyPaid) ...<Widget>[
            SizedBox(height: Spacing.md),
            PosCalloutBanner(
              tone: CalloutTone.warning,
              title: strings.doublePaymentGuard,
              message: strings.doublePaymentMessage,
            ),
          ],
          if (stretchActionToBottom) const Spacer(),
          SizedBox(height: Spacing.lg),
          PosPrimaryButton(
            key: ValueKey<String>('exception-cta-${item.exceptionId}'),
            label: item.primaryActionLabel(strings),
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

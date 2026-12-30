import 'package:flutter/material.dart';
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

  String _displayTitle(String rawType) {
    final normalized = rawType.toLowerCase().replaceAll('_', '');
    if (normalized == 'lateqris' || normalized == 'latewebhookcapture') {
      return 'Late QRIS Capture';
    }
    if (normalized == 'stuckcompensation') {
      return 'Pending Split Reversal';
    }
    if (normalized == 'offlinedeclined' || normalized == 'offlinecapturedeclined') {
      return 'Offline Capture Declined';
    }
    if (normalized == 'unresolvedtimeout') {
      return 'Unresolved Timeout';
    }
    return rawType
        .replaceAll('_', ' ')
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }

  String _displaySummary(String rawSummary) {
    return rawSummary
        .replaceAll(
          RegExp('Split Leg 2 declined; Leg 1 reversal awaiting ack', caseSensitive: false),
          'Second payment declined; refund of first payment pending confirmation',
        )
        .replaceAll(RegExp(r'\bwebhook\b', caseSensitive: false), 'payment notice')
        .replaceAll(RegExp('post-expiry', caseSensitive: false), 'after expiry')
        .replaceAll(RegExp('awaiting ack', caseSensitive: false), 'pending confirmation')
        .replaceAll(RegExp(r'\bLeg 1\b', caseSensitive: false), 'first payment')
        .replaceAll(RegExp(r'\bLeg 2\b', caseSensitive: false), 'second payment');
  }

  Widget _buildExceptionCard(ExceptionDeskItem item, {required bool stretchActionToBottom}) {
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
                    Text(
                      _displayTitle(item.exceptionType),
                      style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                    ),
                    const SizedBox(height: Spacing.xxs),
                    Text(
                      'Order ${item.orderId}',
                      style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.md),
              PosCurrencyText(
                amountMinor: item.amountMinor,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: Spacing.sm),
          Text(
            _displaySummary(item.summary),
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          if (item.exceptionType == 'lateQris' && item.targetOrderAlreadyPaid) ...<Widget>[
            const SizedBox(height: Spacing.md),
            const PosCalloutBanner(
              tone: CalloutTone.warning,
              title: 'Double-Payment Guard Active',
              message: 'Order is already paid. Use Auto-Refund with Supervisor PIN.',
            ),
          ],
          if (stretchActionToBottom) const Spacer(),
          const SizedBox(height: Spacing.lg),
          PosPrimaryButton(
            key: ValueKey<String>('exception-cta-${item.exceptionId}'),
            label: item.primaryActionLabel,
            onPressed: () => onRequestSupervisorAction(item),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (items.isEmpty) {
                return const PosCalloutBanner(
                  tone: CalloutTone.success,
                  title: 'All Exceptions Resolved',
                  message: 'No open anomalies remain for this shift.',
                );
              }

              final useTwoColumns = constraints.maxWidth >= 600;
              if (useTwoColumns) {
                final rows = <Widget>[];
                for (var i = 0; i < items.length; i += 2) {
                  final first = items[i];
                  final second = i + 1 < items.length ? items[i + 1] : null;
                  if (i > 0) {
                    rows.add(const SizedBox(height: Spacing.md));
                  }
                  rows.add(
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(child: _buildExceptionCard(first, stretchActionToBottom: true)),
                          const SizedBox(width: Spacing.md),
                          Expanded(
                            child: second == null
                                ? const SizedBox.shrink()
                                : _buildExceptionCard(second, stretchActionToBottom: true),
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
                    if (i > 0) const SizedBox(height: Spacing.md),
                    _buildExceptionCard(items[i], stretchActionToBottom: false),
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

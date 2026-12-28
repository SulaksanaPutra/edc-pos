import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';

class OperationalExceptionDesk extends StatelessWidget {
  const OperationalExceptionDesk({
    required this.items,
    required this.onRequestSupervisorAction,
    super.key,
  });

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

  Widget _buildExceptionCard(ExceptionDeskItem item) {
    return SurfaceCard(
      key: ValueKey<String>('exception-card-${item.exceptionId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            children: <Widget>[
              Text(
                '${_displayTitle(item.exceptionType)} · #${item.orderId}',
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              ),
              CurrencyText(
                amountMinor: item.amountMinor,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            _displaySummary(item.summary),
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          if (item.exceptionType == 'lateQris' && item.targetOrderAlreadyPaid) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            const CalloutBanner(
              tone: CalloutTone.warning,
              title: 'Double-Payment Guard Active',
              message: 'Order is already paid. Use Auto-Refund with Supervisor PIN.',
            ),
          ],
          const SizedBox(height: Spacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: PrimaryButton(
              key: ValueKey<String>('exception-cta-${item.exceptionId}'),
              label: item.primaryActionLabel,
              onPressed: () => onRequestSupervisorAction(item),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = ResponsiveScaffold.isTabletWidth(constraints.maxWidth);
          final twoColWidth = (constraints.maxWidth - Spacing.md) / 2;

          if (items.isEmpty) {
            return const CalloutBanner(
              tone: CalloutTone.success,
              title: 'All Exceptions Resolved',
              message: 'No open anomalies remain for this shift.',
            );
          }

          if (isTablet) {
            return Wrap(
              spacing: Spacing.md,
              runSpacing: Spacing.md,
              children: <Widget>[
                for (final item in items)
                  SizedBox(width: twoColWidth, child: _buildExceptionCard(item)),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final item in items) ...<Widget>[
                _buildExceptionCard(item),
                const SizedBox(height: Spacing.sm),
              ],
            ],
          );
        },
      ),
    );
  }
}

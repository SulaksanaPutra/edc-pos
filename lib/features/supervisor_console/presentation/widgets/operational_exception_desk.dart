import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:flutter/material.dart';

/// Supervisor Console Tab 1: Operational Exception Desk (Screen 05A, `#73`).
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
    return AegisSurfaceCard(
      key: ValueKey<String>('exception-card-${item.exceptionId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AegisSpacing.sm,
            runSpacing: AegisSpacing.xs,
            children: <Widget>[
              Text(
                '${_displayTitle(item.exceptionType)} · #${item.orderId}',
                style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
              ),
              AegisCurrencyText(
                amountMinor: item.amountMinor,
                style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: AegisSpacing.xs),
          Text(
            _displaySummary(item.summary),
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
          ),
          if (item.exceptionType == 'lateQris' && item.targetOrderAlreadyPaid) ...<Widget>[
            const SizedBox(height: AegisSpacing.sm),
            const AegisCalloutBanner(
              tone: AegisCalloutTone.warning,
              title: 'Double-Payment Guard Active',
              message: 'Order is already paid. Use Auto-Refund with Supervisor PIN.',
            ),
          ],
          const SizedBox(height: AegisSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: AegisPrimaryButton(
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
      padding: const EdgeInsets.all(AegisSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= AegisSpacing.tabletBreakpoint - 64;
          final twoColWidth = (constraints.maxWidth - AegisSpacing.md) / 2;

          if (items.isEmpty) {
            return const AegisCalloutBanner(
              tone: AegisCalloutTone.success,
              title: 'All Exceptions Resolved',
              message: 'No open anomalies remain for this shift.',
            );
          }

          if (isTablet) {
            return Wrap(
              spacing: AegisSpacing.md,
              runSpacing: AegisSpacing.md,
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
                const SizedBox(height: AegisSpacing.sm),
              ],
            ],
          );
        },
      ),
    );
  }
}

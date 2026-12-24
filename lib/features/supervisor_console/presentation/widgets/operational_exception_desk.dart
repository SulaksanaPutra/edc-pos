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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AegisSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'PENDING OPERATIONAL EXCEPTIONS',
            style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
          ),
          const SizedBox(height: AegisSpacing.sm),
          if (items.isEmpty)
            const AegisCalloutBanner(
              tone: AegisCalloutTone.success,
              title: 'All Exceptions Resolved',
              message: 'No open operational anomalies remain for this shift.',
            )
          else
            for (final item in items) ...<Widget>[
              AegisSurfaceCard(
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
                          '${item.exceptionType} · Order #${item.orderId}',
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
                      item.summary,
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
                    ),
                    if (item.exceptionType == 'lateQris' &&
                        item.targetOrderAlreadyPaid) ...<Widget>[
                      const SizedBox(height: AegisSpacing.sm),
                      const AegisCalloutBanner(
                        tone: AegisCalloutTone.warning,
                        title: 'Double-Payment Guard Active',
                        message:
                            'Target order is already PAID or SETTLED. Attach is blocked; use Auto-Refund with Supervisor PIN.',
                      ),
                    ],
                    const SizedBox(height: AegisSpacing.sm),
                    AegisPrimaryButton(
                      key: ValueKey<String>('exception-cta-${item.exceptionId}'),
                      label: item.primaryActionLabel,
                      onPressed: () => onRequestSupervisorAction(item),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AegisSpacing.sm),
            ],
        ],
      ),
    );
  }
}

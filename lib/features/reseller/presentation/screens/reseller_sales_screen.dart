import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
import 'package:pos/domain/entities/reseller_sales_summary.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sales_state.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_sale_tile.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_today_card.dart';

class ResellerSalesScreen extends StatelessWidget {
  const ResellerSalesScreen({
    required this.state,
    required this.onRefresh,
    required this.onBackToRegister,
    super.key,
  });

  static const double _maxContentWidth = 720;

  final ResellerSalesState state;
  final VoidCallback onRefresh;
  final VoidCallback onBackToRegister;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final summary = state.summary;
    final errorNotice = state.errorNotice;
    final refresh = state.isLoading ? null : onRefresh;
    return PosResponsiveScaffold(
      topBar: Padding(
        padding: EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
        child: Row(
          children: <Widget>[
            PosTextButton(
              key: const ValueKey<String>('reseller-sales-back-btn'),
              label: strings.common.register,
              leadingIcon: LucideIcons.arrowLeft,
              foregroundColor: PosColors.onSurface,
              onPressed: onBackToRegister,
            ),
            const Spacer(),
            PosIconButton(
              key: const ValueKey<String>('reseller-sales-refresh-btn'),
              icon: LucideIcons.refreshCw,
              tooltip: strings.reseller.refreshSales,
              onPressed: refresh,
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: summary != null
              ? _SalesContent(summary: summary, errorNotice: errorNotice)
              : errorNotice != null
              ? PosEmptyState(
                  key: const ValueKey<String>('reseller-sales-unavailable'),
                  icon: LucideIcons.wifiOff,
                  title: strings.reseller.salesUnavailable,
                  message: strings.notices.text(errorNotice),
                  action: PosSecondaryButton(
                    key: const ValueKey<String>('reseller-sales-retry-btn'),
                    label: strings.common.tryAgain,
                    onPressed: refresh,
                  ),
                )
              : Semantics(
                  label: strings.reseller.loadingSales,
                  child: const CircularProgressIndicator(
                    key: ValueKey<String>('reseller-sales-loading'),
                  ),
                ),
        ),
      ),
    );
  }
}

class _SalesContent extends StatelessWidget {
  const _SalesContent({required this.summary, required this.errorNotice});

  final ResellerSalesSummary summary;
  final Notice? errorNotice;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final notice = errorNotice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (notice != null) ...<Widget>[
          PosCalloutBanner(
            key: const ValueKey<String>('reseller-sales-not-updated'),
            tone: CalloutTone.warning,
            title: strings.notices.text(notice),
            isLiveRegion: true,
          ),
          SizedBox(height: Spacing.md),
        ],
        ResellerTodayCard(summary: summary),
        SizedBox(height: Spacing.lg),
        Text(
          strings.reseller.recentSales,
          style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
        ),
        SizedBox(height: Spacing.sm),
        Expanded(
          child: PosSurfaceCard(
            key: const ValueKey<String>('reseller-recent-sales'),
            padding: EdgeInsets.zero,
            child: summary.sales.isEmpty
                ? PosEmptyState(
                    key: const ValueKey<String>('reseller-sales-empty'),
                    icon: LucideIcons.receiptText,
                    title: strings.reseller.noSales,
                    message: strings.reseller.noSalesHint,
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: summary.sales.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, thickness: 1, color: PosColors.outlineVariant),
                    itemBuilder: (_, index) => ResellerSaleTile(sale: summary.sales[index]),
                  ),
          ),
        ),
      ],
    );
  }
}

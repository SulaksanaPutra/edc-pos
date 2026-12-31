import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/common_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_segmented_control.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';

enum TopStatusBarVariant {
  preShift,
  activeRegister,
  paymentExecution,
  receiptPostAuth,
  supervisorConsole,
  chaosStagingGuard,
}

class PosTopStatusBar extends StatelessWidget {
  const PosTopStatusBar.preShift({
    required this.storeName,
    required this.branchCode,
    required this.terminalId,
    super.key,
    this.systemStatusLabel,
    this.systemStatusTone = StatusTone.neutral,
    this.onSystemStatusTap,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = StatusTone.neutral,
    this.onEdcStatusTap,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = StatusTone.neutral,
    this.onPrinterStatusTap,
    this.onLanguageTap,
  }) : variant = TopStatusBarVariant.preShift,
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <SegmentOption<String>>[],
       selectedTabValue = '',
       warningMessage = '',
       buildBadge = '',
       onSessionTap = null,
       onTitleTap = null,
       onExceptionTap = null,
       onOfflineQueueTap = null,
       onBack = null,
       onBackToRegister = null,
       onTabChanged = null;

  const PosTopStatusBar.activeRegister({
    required this.storeName,
    required this.registerLabel,
    required this.cashierShortName,
    super.key,
    this.exceptionCount = 0,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.systemStatusLabel,
    this.systemStatusTone = StatusTone.neutral,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = StatusTone.neutral,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = StatusTone.neutral,
    this.onSessionTap,
    this.onTitleTap,
    this.onExceptionTap,
    this.onOfflineQueueTap,
    this.onSystemStatusTap,
    this.onEdcStatusTap,
    this.onPrinterStatusTap,
    this.onLanguageTap,
  }) : variant = TopStatusBarVariant.activeRegister,
       branchCode = '',
       terminalId = '',
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <SegmentOption<String>>[],
       selectedTabValue = '',
       warningMessage = '',
       buildBadge = '',
       onBack = null,
       onBackToRegister = null,
       onTabChanged = null;

  const PosTopStatusBar.paymentExecution({
    required this.title,
    required this.currentStep,
    required this.totalSteps,
    super.key,
    this.isBackLocked = false,
    this.onBack,
  }) : variant = TopStatusBarVariant.paymentExecution,
       storeName = '',
       branchCode = '',
       terminalId = '',
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       systemStatusLabel = '',
       systemStatusTone = StatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = StatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = StatusTone.ready,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <SegmentOption<String>>[],
       selectedTabValue = '',
       warningMessage = '',
       buildBadge = '',
       onSessionTap = null,
       onTitleTap = null,
       onExceptionTap = null,
       onOfflineQueueTap = null,
       onSystemStatusTap = null,
       onEdcStatusTap = null,
       onPrinterStatusTap = null,
       onBackToRegister = null,
       onTabChanged = null,
       onLanguageTap = null;

  const PosTopStatusBar.receiptPostAuth({
    required this.terminalId,
    required this.cashierShortName,
    super.key,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.onOfflineQueueTap,
  }) : variant = TopStatusBarVariant.receiptPostAuth,
       storeName = '',
       branchCode = '',
       registerLabel = '',
       exceptionCount = 0,
       systemStatusLabel = '',
       systemStatusTone = StatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = StatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = StatusTone.ready,
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <SegmentOption<String>>[],
       selectedTabValue = '',
       warningMessage = '',
       buildBadge = '',
       onSessionTap = null,
       onTitleTap = null,
       onExceptionTap = null,
       onSystemStatusTap = null,
       onEdcStatusTap = null,
       onPrinterStatusTap = null,
       onBack = null,
       onBackToRegister = null,
       onTabChanged = null,
       onLanguageTap = null;

  const PosTopStatusBar.supervisorConsole({
    required this.title,
    required this.batchNumber,
    required this.isBatchOpen,
    required this.tabs,
    required this.selectedTabValue,
    required this.onBackToRegister,
    required this.onTabChanged,
    super.key,
  }) : variant = TopStatusBarVariant.supervisorConsole,
       storeName = '',
       branchCode = '',
       terminalId = '',
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       systemStatusLabel = '',
       systemStatusTone = StatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = StatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = StatusTone.ready,
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       warningMessage = '',
       buildBadge = '',
       onSessionTap = null,
       onTitleTap = null,
       onExceptionTap = null,
       onOfflineQueueTap = null,
       onSystemStatusTap = null,
       onEdcStatusTap = null,
       onPrinterStatusTap = null,
       onBack = null,
       onLanguageTap = null;

  const PosTopStatusBar.chaosStagingGuard({
    required this.onBackToRegister,
    super.key,
    this.warningMessage = 'STAGING: Fault Injection Active · Mock HAL',
    this.buildBadge = 'staging_mock · MOCK_HAL_V2',
  }) : variant = TopStatusBarVariant.chaosStagingGuard,
       storeName = '',
       branchCode = '',
       terminalId = '',
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       systemStatusLabel = '',
       systemStatusTone = StatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = StatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = StatusTone.ready,
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <SegmentOption<String>>[],
       selectedTabValue = '',
       onSessionTap = null,
       onTitleTap = null,
       onExceptionTap = null,
       onOfflineQueueTap = null,
       onSystemStatusTap = null,
       onEdcStatusTap = null,
       onPrinterStatusTap = null,
       onBack = null,
       onTabChanged = null,
       onLanguageTap = null;

  final TopStatusBarVariant variant;
  final String storeName;
  final String branchCode;
  final String terminalId;
  final String registerLabel;
  final String cashierShortName;
  final int exceptionCount;
  final bool isOffline;
  final int offlineQueuedCount;
  final String? systemStatusLabel;
  final StatusTone systemStatusTone;
  final String edcStatusLabel;
  final StatusTone edcStatusTone;
  final String printerStatusLabel;
  final StatusTone printerStatusTone;
  final String title;
  final int currentStep;
  final int totalSteps;
  final bool isBackLocked;
  final int batchNumber;
  final bool isBatchOpen;
  final List<SegmentOption<String>> tabs;
  final String selectedTabValue;
  final String warningMessage;
  final String buildBadge;

  final VoidCallback? onSessionTap;
  final VoidCallback? onTitleTap;
  final VoidCallback? onExceptionTap;
  final VoidCallback? onOfflineQueueTap;
  final VoidCallback? onSystemStatusTap;
  final VoidCallback? onEdcStatusTap;
  final VoidCallback? onPrinterStatusTap;
  final VoidCallback? onBack;
  final VoidCallback? onBackToRegister;
  final ValueChanged<String>? onTabChanged;
  final VoidCallback? onLanguageTap;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.common;
    final isChaos = variant == TopStatusBarVariant.chaosStagingGuard;
    final background = isChaos ? PosColors.warningContainer : PosColors.surfaceContainer;
    final borderColor = isChaos ? PosColors.warning : PosColors.outlineVariant;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = !PosResponsiveScaffold.isTabletWidth(constraints.maxWidth);
        final horizontalPadding = isCompact ? Spacing.pageMarginMobile : Spacing.pageMargin;

        final content = switch (variant) {
          TopStatusBarVariant.preShift => _buildPreShift(strings, isCompact: isCompact),
          TopStatusBarVariant.activeRegister => _buildActiveRegister(strings, isCompact: isCompact),
          TopStatusBarVariant.paymentExecution => _buildPaymentExecution(strings),
          TopStatusBarVariant.receiptPostAuth => _buildReceiptPostAuth(
            strings,
            isCompact: isCompact,
          ),
          TopStatusBarVariant.supervisorConsole => _buildSupervisorConsole(
            strings,
            isCompact: isCompact,
          ),
          TopStatusBarVariant.chaosStagingGuard => _buildChaosStagingGuard(
            strings,
            isCompact: isCompact,
          ),
        };

        return DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            border: Border(bottom: BorderSide(color: borderColor)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: Spacing.sm),
              child: content,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreShift(CommonStrings strings, {required bool isCompact}) {
    final identity = Semantics(
      label: storeName,
      container: true,
      excludeSemantics: true,
      child: Text(
        storeName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: PosTypography.titleMd,
      ),
    );

    final mergedTone = _highestHealthAlertTone() ?? systemStatusTone;
    final mergedTap = onSystemStatusTap ?? onEdcStatusTap ?? onPrinterStatusTap;
    final statusPill = PosStatusPill(
      label: systemStatusLabel ?? strings.systemReady,
      tone: mergedTone,
      showDot: false,
      showChevron: mergedTap != null,
      isLive: true,
      onTap: mergedTap,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(child: identity),
        const SizedBox(width: Spacing.md),
        statusPill,
        ..._languageAction(strings),
      ],
    );
  }

  List<Widget> _languageAction(CommonStrings strings) {
    if (onLanguageTap == null) {
      return const <Widget>[];
    }
    return <Widget>[
      const SizedBox(width: Spacing.xs),
      PosIconButton(
        key: const ValueKey<String>('change-language-button'),
        icon: LucideIcons.languages,
        color: PosColors.onSurfaceVariant,
        tooltip: strings.changeLanguage,
        onPressed: onLanguageTap,
      ),
    ];
  }

  StatusTone? _highestHealthAlertTone() {
    final tones = <StatusTone>[systemStatusTone, edcStatusTone, printerStatusTone];
    if (tones.contains(StatusTone.critical)) {
      return StatusTone.critical;
    }
    if (tones.contains(StatusTone.warning)) {
      return StatusTone.warning;
    }
    return null;
  }

  Widget _buildActiveRegister(CommonStrings strings, {required bool isCompact}) {
    final healthAlertTone = _highestHealthAlertTone();
    final cashierLine = strings.cashierLine(registerLabel, cashierShortName);
    final sessionLabel = switch (healthAlertTone) {
      StatusTone.critical => '$storeName · $cashierLine · ${strings.systemFault}',
      StatusTone.warning => '$storeName · $cashierLine · ${strings.systemAlert}',
      _ => '$storeName · $cashierLine',
    };
    final tapSession = onSessionTap;
    final tapTitle = onTitleTap;

    final identityContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PosTypography.titleMd,
              ),
            ),
            if (healthAlertTone != null) ...<Widget>[
              const SizedBox(width: Spacing.xs),
              SizedBox(
                key: const ValueKey<String>('session-health-alert-indicator'),
                width: 8,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: healthAlertTone == StatusTone.critical
                        ? PosColors.error
                        : PosColors.warning,
                    borderRadius: Radii.pillRadius,
                  ),
                ),
              ),
            ],
            if (tapSession != null) ...<Widget>[
              const SizedBox(width: Spacing.xs),
              const Icon(
                LucideIcons.chevronDown,
                size: PosIconSize.lg,
                color: PosColors.onSurfaceVariant,
              ),
            ],
          ],
        ),
        Text(
          cashierLine,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PosTypography.labelSm.copyWith(
            color: PosColors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );

    final Widget identityTrigger;
    if (tapSession != null) {
      identityTrigger = Semantics(
        label: sessionLabel,
        button: true,
        enabled: true,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: tapSession,
            borderRadius: Radii.smRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: Spacing.xs),
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: identityContent,
                ),
              ),
            ),
          ),
        ),
      );
    } else if (tapTitle != null) {
      identityTrigger = Semantics(
        label: sessionLabel,
        button: true,
        enabled: true,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: tapTitle,
            borderRadius: Radii.smRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: Spacing.xs),
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: identityContent,
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      identityTrigger = Semantics(
        label: sessionLabel,
        excludeSemantics: true,
        child: identityContent,
      );
    }

    final statusEntries = <_StatusMenuEntry>[
      if (exceptionCount > 0)
        _StatusMenuEntry(
          label: strings.exceptions(exceptionCount),
          tone: StatusTone.warning,
          onTap: onExceptionTap,
        ),
      if (isOffline || offlineQueuedCount > 0)
        _StatusMenuEntry(
          label: strings.offlineQueued(offlineQueuedCount),
          tone: StatusTone.neutral,
          onTap: onOfflineQueueTap,
        ),
    ];

    if (isCompact) {
      return Row(
        children: <Widget>[
          Expanded(child: identityTrigger),
          if (statusEntries.isNotEmpty) ...<Widget>[
            const SizedBox(width: Spacing.sm),
            _StatusDropdownButton(entries: statusEntries),
          ],
          ..._languageAction(strings),
        ],
      );
    }

    final statusPills = <Widget>[
      for (final entry in statusEntries)
        PosStatusPill(
          label: entry.label,
          tone: entry.tone,
          showDot: false,
          isLive: true,
          showChevron: entry.onTap != null,
          onTap: entry.onTap,
        ),
    ];

    final wrappedPills = Wrap(
      spacing: Spacing.sm,
      runSpacing: Spacing.xs,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: statusPills,
    );

    final hasActions = statusPills.isNotEmpty || onLanguageTap != null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(child: identityTrigger),
        if (hasActions) ...<Widget>[
          const SizedBox(width: Spacing.md),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (statusPills.isNotEmpty) Flexible(child: wrappedPills),
                ..._languageAction(strings),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentExecution(CommonStrings strings) {
    final backEnabled = !isBackLocked && onBack != null;

    return Row(
      children: <Widget>[
        _HeaderBackButton(
          label: strings.back,
          semanticLabel: backEnabled ? strings.back : strings.backLocked,
          isLocked: isBackLocked,
          onPressed: backEnabled ? onBack : null,
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PosTypography.titleMd,
          ),
        ),
        const SizedBox(width: Spacing.sm),
        PosCountBadge(
          label: strings.stepOf(currentStep, totalSteps),
          tone: CountBadgeTone.neutral,
          semanticLabel: strings.stepOf(currentStep, totalSteps),
        ),
      ],
    );
  }

  Widget _buildReceiptPostAuth(CommonStrings strings, {required bool isCompact}) {
    final identity = Text(
      strings.terminalCashierLine(terminalId, cashierShortName),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
    );

    final connectivityPill = isOffline || offlineQueuedCount > 0
        ? PosStatusPill(
            label: strings.offlineQueued(offlineQueuedCount),
            tone: StatusTone.offline,
            isLive: true,
            showChevron: onOfflineQueueTap != null,
            onTap: onOfflineQueueTap,
          )
        : PosStatusPill(
            label: strings.online,
            tone: StatusTone.ready,
            isLive: true,
            showChevron: onOfflineQueueTap != null,
            onTap: onOfflineQueueTap,
          );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          identity,
          const SizedBox(height: Spacing.xs),
          Align(alignment: Alignment.centerLeft, child: connectivityPill),
        ],
      );
    }

    return Row(
      children: <Widget>[
        Expanded(child: identity),
        const SizedBox(width: Spacing.md),
        connectivityPill,
      ],
    );
  }

  Widget _buildSupervisorConsole(CommonStrings strings, {required bool isCompact}) {
    final batchLabel = strings.batchLabel(batchNumber, isOpen: isBatchOpen);
    final batchMeta = Row(
      key: const ValueKey<String>('supervisor-batch-pill'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(
          height: Spacing.lg,
          child: VerticalDivider(width: Spacing.xs, thickness: 1, color: PosColors.outlineVariant),
        ),
        const SizedBox(width: Spacing.sm),
        Flexible(
          child: Text(
            batchLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
        ),
      ],
    );

    final backButton = _HeaderBackButton(
      key: const ValueKey<String>('supervisor-back-register-btn'),
      label: strings.register,
      semanticLabel: strings.backToRegister,
      onPressed: onBackToRegister,
    );

    final tabChanged = onTabChanged;
    final tabControl = tabChanged == null || tabs.isEmpty
        ? const SizedBox.shrink()
        : PosSegmentedControl<String>(
            options: tabs,
            selectedValue: selectedTabValue,
            onChanged: tabChanged,
            semanticLabel: strings.navigationTabs(title),
          );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              backButton,
              const SizedBox(width: Spacing.xs),
              Flexible(child: batchMeta),
            ],
          ),
          if (tabs.isNotEmpty) ...<Widget>[const SizedBox(height: Spacing.xs), tabControl],
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        const SizedBox(width: Spacing.xs),
        Expanded(child: batchMeta),
        if (tabs.isNotEmpty) ...<Widget>[
          const SizedBox(width: Spacing.md),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: tabControl),
        ],
      ],
    );
  }

  Widget _buildChaosStagingGuard(CommonStrings strings, {required bool isCompact}) {
    final backButton = _HeaderBackButton(
      label: strings.register,
      semanticLabel: strings.backToRegister,
      foregroundColor: PosColors.onWarningContainer,
      onPressed: onBackToRegister,
    );

    final warningText = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Icon(
          LucideIcons.flaskConical,
          size: PosIconSize.md,
          color: PosColors.onWarningContainer,
        ),
        const SizedBox(width: Spacing.xs),
        Flexible(
          child: Text(
            warningMessage,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PosTypography.labelMd.copyWith(
              color: PosColors.onWarningContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: PosColors.surfaceContainer,
        borderRadius: Radii.pillRadius,
        border: Border.all(color: PosColors.warning),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
        child: Text(
          buildBadge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PosTypography.monoSm.copyWith(color: PosColors.onWarningContainer),
        ),
      ),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              backButton,
              const SizedBox(width: Spacing.sm),
              Expanded(child: warningText),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          Align(alignment: Alignment.centerLeft, child: badge),
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        const SizedBox(width: Spacing.md),
        Expanded(child: warningText),
        const SizedBox(width: Spacing.md),
        badge,
      ],
    );
  }
}

@immutable
final class _StatusMenuEntry {
  const _StatusMenuEntry({required this.label, required this.tone, this.onTap});

  final String label;
  final StatusTone tone;
  final VoidCallback? onTap;
}

class _StatusDropdownButton extends StatelessWidget {
  const _StatusDropdownButton({required this.entries});

  final List<_StatusMenuEntry> entries;

  static int _severityRank(StatusTone tone) {
    return switch (tone) {
      StatusTone.critical => 4,
      StatusTone.warning => 3,
      StatusTone.offline => 2,
      StatusTone.info => 1,
      StatusTone.neutral || StatusTone.ready => 0,
    };
  }

  static (Color background, Color border, Color foreground) _colorsForTone(StatusTone tone) {
    return switch (tone) {
      StatusTone.ready => (
        PosColors.successContainer,
        PosColors.success,
        PosColors.onSuccessContainer,
      ),
      StatusTone.warning => (
        PosColors.warningContainer,
        PosColors.warning,
        PosColors.onWarningContainer,
      ),
      StatusTone.critical => (
        PosColors.errorContainer,
        PosColors.error,
        PosColors.onErrorContainer,
      ),
      StatusTone.offline => (PosColors.warningContainer, PosColors.outline, PosColors.onWarning),
      StatusTone.info => (
        PosColors.primaryContainer,
        PosColors.primary,
        PosColors.onPrimaryContainer,
      ),
      StatusTone.neutral => (
        PosColors.surfaceSubtle,
        PosColors.outlineVariant,
        PosColors.onSurface,
      ),
    };
  }

  _StatusMenuEntry _highestSeverityEntry() {
    var best = entries.first;
    var bestRank = _severityRank(best.tone);
    for (var i = 1; i < entries.length; i++) {
      final candidate = entries[i];
      final rank = _severityRank(candidate.tone);
      if (rank > bestRank) {
        best = candidate;
        bestRank = rank;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final highest = _highestSeverityEntry();
    final isAlert =
        highest.tone == StatusTone.critical ||
        highest.tone == StatusTone.warning ||
        highest.tone == StatusTone.offline;
    final strings = context.strings.common;
    final triggerLabel = entries.length == 1 || isAlert ? highest.label : strings.status;
    final (background, border, foreground) = _colorsForTone(highest.tone);
    final semanticLabel = entries.length == 1
        ? strings.openStatusMenu(highest.label)
        : strings.openStatusMenuCount(triggerLabel, entries.length);

    return Semantics(
      label: semanticLabel,
      button: true,
      enabled: true,
      excludeSemantics: true,
      child: PopupMenuButton<int>(
        key: const ValueKey<String>('status-bar-dropdown-trigger'),
        tooltip: '',
        color: PosColors.surfaceContainer,
        shape: const RoundedRectangleBorder(
          borderRadius: Radii.smRadius,
          side: BorderSide(color: PosColors.outlineVariant),
        ),
        onSelected: (index) {
          final callback = entries[index].onTap;
          if (callback != null) {
            callback();
          }
        },
        itemBuilder: (context) => <PopupMenuEntry<int>>[
          for (var i = 0; i < entries.length; i++)
            PopupMenuItem<int>(
              value: i,
              child: PosStatusPill(
                label: entries[i].label,
                tone: entries[i].tone,
                showDot: false,
                showChevron: entries[i].onTap != null,
              ),
            ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32, maxWidth: 168),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: Radii.pillRadius,
                  border: Border.all(color: border),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: Spacing.md,
                    right: Spacing.xs,
                    top: Spacing.xs,
                    bottom: Spacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          triggerLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PosTypography.labelSm.copyWith(color: foreground),
                        ),
                      ),
                      Icon(LucideIcons.chevronDown, size: PosIconSize.md, color: foreground),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({
    required this.label,
    required this.semanticLabel,
    super.key,
    this.isLocked = false,
    this.foregroundColor = PosColors.onSurface,
    this.onPressed,
  });

  final String label;
  final String semanticLabel;
  final bool isLocked;
  final Color foregroundColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final callback = onPressed;
    final enabled = !isLocked && callback != null;
    final effectiveColor = enabled ? foregroundColor : PosColors.onSurfaceVariant;

    return Semantics(
      label: semanticLabel,
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? callback : null,
          borderRadius: Radii.smRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isLocked ? LucideIcons.lock : LucideIcons.arrowLeft,
                    size: PosIconSize.md,
                    color: effectiveColor,
                  ),
                  const SizedBox(width: Spacing.xs),
                  Text(
                    label,
                    style: PosTypography.labelMd.copyWith(
                      color: effectiveColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

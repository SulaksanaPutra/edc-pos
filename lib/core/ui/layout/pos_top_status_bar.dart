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
       sessionLine = null,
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
    this.sessionLine,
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
       sessionLine = null,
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
       sessionLine = null,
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
       sessionLine = null,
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
       sessionLine = null,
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
  final String? sessionLine;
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
          TopStatusBarVariant.preShift => _PreShiftContent(
            bar: this,
            strings: strings,
            isCompact: isCompact,
          ),
          TopStatusBarVariant.activeRegister => _ActiveRegisterContent(
            bar: this,
            strings: strings,
            isCompact: isCompact,
          ),
          TopStatusBarVariant.paymentExecution => _PaymentExecutionContent(
            bar: this,
            strings: strings,
          ),
          TopStatusBarVariant.receiptPostAuth => _ReceiptPostAuthContent(
            bar: this,
            strings: strings,
            isCompact: isCompact,
          ),
          TopStatusBarVariant.supervisorConsole => _SupervisorConsoleContent(
            bar: this,
            strings: strings,
            isCompact: isCompact,
          ),
          TopStatusBarVariant.chaosStagingGuard => _ChaosStagingGuardContent(
            bar: this,
            strings: strings,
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
}

List<Widget> _languageAction(PosTopStatusBar bar, CommonStrings strings) {
  if (bar.onLanguageTap == null) {
    return const <Widget>[];
  }
  return <Widget>[
    SizedBox(width: Spacing.xs),
    PosIconButton(
      key: const ValueKey<String>('change-language-button'),
      icon: LucideIcons.languages,
      color: PosColors.onSurfaceVariant,
      tooltip: strings.changeLanguage,
      onPressed: bar.onLanguageTap,
    ),
  ];
}

StatusTone? _highestHealthAlertTone(PosTopStatusBar bar) {
  final tones = <StatusTone>[bar.systemStatusTone, bar.edcStatusTone, bar.printerStatusTone];
  if (tones.contains(StatusTone.critical)) {
    return StatusTone.critical;
  }
  if (tones.contains(StatusTone.warning)) {
    return StatusTone.warning;
  }
  return null;
}

class _PreShiftContent extends StatelessWidget {
  const _PreShiftContent({required this.bar, required this.strings, required this.isCompact});

  final PosTopStatusBar bar;
  final CommonStrings strings;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final identity = Semantics(
      label: bar.storeName,
      container: true,
      excludeSemantics: true,
      child: Text(
        bar.storeName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: PosTypography.titleMd,
      ),
    );

    final mergedTone = _highestHealthAlertTone(bar) ?? bar.systemStatusTone;
    final mergedTap = bar.onSystemStatusTap ?? bar.onEdcStatusTap ?? bar.onPrinterStatusTap;
    final statusPill = PosStatusPill(
      label: bar.systemStatusLabel ?? strings.systemReady,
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
        SizedBox(width: Spacing.md),
        statusPill,
        ..._languageAction(bar, strings),
      ],
    );
  }
}

class _ActiveRegisterContent extends StatelessWidget {
  const _ActiveRegisterContent({required this.bar, required this.strings, required this.isCompact});

  final PosTopStatusBar bar;
  final CommonStrings strings;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final healthAlertTone = _highestHealthAlertTone(bar);
    final cashierLine =
        bar.sessionLine ?? strings.cashierLine(bar.registerLabel, bar.cashierShortName);
    final sessionLabel = switch (healthAlertTone) {
      StatusTone.critical => '${bar.storeName} · $cashierLine · ${strings.systemFault}',
      StatusTone.warning => '${bar.storeName} · $cashierLine · ${strings.systemAlert}',
      _ => '${bar.storeName} · $cashierLine',
    };
    final tapSession = bar.onSessionTap;
    final tapTitle = bar.onTitleTap;

    final identityContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                bar.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PosTypography.titleMd,
              ),
            ),
            if (healthAlertTone != null) ...<Widget>[
              SizedBox(width: Spacing.xs),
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
              SizedBox(width: Spacing.xs),
              Icon(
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
                padding: EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: Spacing.xs),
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
                padding: EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: Spacing.xs),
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
      if (bar.exceptionCount > 0)
        _StatusMenuEntry(
          label: strings.exceptions(bar.exceptionCount),
          tone: StatusTone.warning,
          onTap: bar.onExceptionTap,
        ),
      if (bar.isOffline || bar.offlineQueuedCount > 0)
        _StatusMenuEntry(
          label: strings.offlineQueued(bar.offlineQueuedCount),
          tone: StatusTone.neutral,
          onTap: bar.onOfflineQueueTap,
        ),
    ];

    if (isCompact) {
      return Row(
        children: <Widget>[
          Expanded(child: identityTrigger),
          if (statusEntries.isNotEmpty) ...<Widget>[
            SizedBox(width: Spacing.sm),
            _StatusDropdownButton(entries: statusEntries),
          ],
          ..._languageAction(bar, strings),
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

    final hasActions = statusPills.isNotEmpty || bar.onLanguageTap != null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(child: identityTrigger),
        if (hasActions) ...<Widget>[
          SizedBox(width: Spacing.md),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (statusPills.isNotEmpty) Flexible(child: wrappedPills),
                ..._languageAction(bar, strings),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PaymentExecutionContent extends StatelessWidget {
  const _PaymentExecutionContent({required this.bar, required this.strings});

  final PosTopStatusBar bar;
  final CommonStrings strings;

  @override
  Widget build(BuildContext context) {
    final backEnabled = !bar.isBackLocked && bar.onBack != null;

    return Row(
      children: <Widget>[
        _HeaderBackButton(
          label: strings.back,
          semanticLabel: backEnabled ? strings.back : strings.backLocked,
          isLocked: bar.isBackLocked,
          onPressed: backEnabled ? bar.onBack : null,
        ),
        SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(
            bar.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PosTypography.titleMd,
          ),
        ),
        SizedBox(width: Spacing.sm),
        PosCountBadge(
          label: strings.stepOf(bar.currentStep, bar.totalSteps),
          tone: CountBadgeTone.neutral,
          semanticLabel: strings.stepOf(bar.currentStep, bar.totalSteps),
        ),
      ],
    );
  }
}

class _ReceiptPostAuthContent extends StatelessWidget {
  const _ReceiptPostAuthContent({
    required this.bar,
    required this.strings,
    required this.isCompact,
  });

  final PosTopStatusBar bar;
  final CommonStrings strings;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final identity = Text(
      strings.terminalCashierLine(bar.terminalId, bar.cashierShortName),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
    );

    final connectivityPill = bar.isOffline || bar.offlineQueuedCount > 0
        ? PosStatusPill(
            label: strings.offlineQueued(bar.offlineQueuedCount),
            tone: StatusTone.offline,
            isLive: true,
            showChevron: bar.onOfflineQueueTap != null,
            onTap: bar.onOfflineQueueTap,
          )
        : PosStatusPill(
            label: strings.online,
            tone: StatusTone.ready,
            isLive: true,
            showChevron: bar.onOfflineQueueTap != null,
            onTap: bar.onOfflineQueueTap,
          );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          identity,
          SizedBox(height: Spacing.xs),
          Align(alignment: Alignment.centerLeft, child: connectivityPill),
        ],
      );
    }

    return Row(
      children: <Widget>[
        Expanded(child: identity),
        SizedBox(width: Spacing.md),
        connectivityPill,
      ],
    );
  }
}

class _SupervisorConsoleContent extends StatelessWidget {
  const _SupervisorConsoleContent({
    required this.bar,
    required this.strings,
    required this.isCompact,
  });

  final PosTopStatusBar bar;
  final CommonStrings strings;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final batchLabel = strings.batchLabel(bar.batchNumber, isOpen: bar.isBatchOpen);
    final batchMeta = Row(
      key: const ValueKey<String>('supervisor-batch-pill'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: Spacing.lg,
          child: VerticalDivider(width: Spacing.xs, thickness: 1, color: PosColors.outlineVariant),
        ),
        SizedBox(width: Spacing.sm),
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
      onPressed: bar.onBackToRegister,
    );

    final tabChanged = bar.onTabChanged;
    final tabControl = tabChanged == null || bar.tabs.isEmpty
        ? const SizedBox.shrink()
        : PosSegmentedControl<String>(
            options: bar.tabs,
            selectedValue: bar.selectedTabValue,
            onChanged: tabChanged,
            semanticLabel: strings.navigationTabs(bar.title),
          );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              backButton,
              SizedBox(width: Spacing.xs),
              Flexible(child: batchMeta),
            ],
          ),
          if (bar.tabs.isNotEmpty) ...<Widget>[SizedBox(height: Spacing.xs), tabControl],
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        SizedBox(width: Spacing.xs),
        Expanded(child: batchMeta),
        if (bar.tabs.isNotEmpty) ...<Widget>[
          SizedBox(width: Spacing.md),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: tabControl),
        ],
      ],
    );
  }
}

class _ChaosStagingGuardContent extends StatelessWidget {
  const _ChaosStagingGuardContent({
    required this.bar,
    required this.strings,
    required this.isCompact,
  });

  final PosTopStatusBar bar;
  final CommonStrings strings;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final backButton = _HeaderBackButton(
      label: strings.register,
      semanticLabel: strings.backToRegister,
      foregroundColor: PosColors.onWarningContainer,
      onPressed: bar.onBackToRegister,
    );

    final warningText = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(LucideIcons.flaskConical, size: PosIconSize.md, color: PosColors.onWarningContainer),
        SizedBox(width: Spacing.xs),
        Flexible(
          child: Text(
            bar.warningMessage,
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
        padding: EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
        child: Text(
          bar.buildBadge,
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
              SizedBox(width: Spacing.sm),
              Expanded(child: warningText),
            ],
          ),
          SizedBox(height: Spacing.xs),
          Align(alignment: Alignment.centerLeft, child: badge),
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        SizedBox(width: Spacing.md),
        Expanded(child: warningText),
        SizedBox(width: Spacing.md),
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
        shape: RoundedRectangleBorder(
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
                  padding: EdgeInsets.only(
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
    this.foregroundColor,
    this.onPressed,
  });

  final String label;
  final String semanticLabel;
  final bool isLocked;
  final Color? foregroundColor;
  final VoidCallback? onPressed;

  Color get _foregroundColor => foregroundColor ?? PosColors.onSurface;

  @override
  Widget build(BuildContext context) {
    final callback = onPressed;
    final enabled = !isLocked && callback != null;
    final effectiveColor = enabled ? _foregroundColor : PosColors.onSurfaceVariant;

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
              padding: EdgeInsets.symmetric(horizontal: Spacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isLocked ? LucideIcons.lock : LucideIcons.arrowLeft,
                    size: PosIconSize.md,
                    color: effectiveColor,
                  ),
                  SizedBox(width: Spacing.xs),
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

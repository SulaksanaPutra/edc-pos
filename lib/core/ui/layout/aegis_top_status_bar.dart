import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:flutter/material.dart';

/// Spatial variants for [AegisTopStatusBar] per `docs/ui-contract.md`
/// Sections 2.2 and 3.1.
enum AegisTopStatusBarVariant {
  preShift,
  activeRegister,
  paymentExecution,
  receiptPostAuth,
  supervisorConsole,
  chaosStagingGuard,
}

/// Route-aware top status bar implementing the 5 production route variants
/// plus the staging-only light-mode `chaosStagingGuard` banner.
///
/// Every interactive slot accepts an explicit typed callback or renders in a
/// disabled/locked state with zero empty no-op callbacks (`SEC-06`).
class AegisTopStatusBar extends StatelessWidget {
  const AegisTopStatusBar.preShift({
    required this.storeName,
    required this.branchCode,
    required this.terminalId,
    super.key,
    this.systemStatusLabel = 'System Ready',
    this.systemStatusTone = AegisStatusTone.neutral,
    this.onSystemStatusTap,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = AegisStatusTone.neutral,
    this.onEdcStatusTap,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = AegisStatusTone.neutral,
    this.onPrinterStatusTap,
  }) : variant = AegisTopStatusBarVariant.preShift,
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
       tabs = const <AegisSegmentOption<String>>[],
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

  const AegisTopStatusBar.activeRegister({
    required this.storeName,
    required this.registerLabel,
    required this.cashierShortName,
    super.key,
    this.exceptionCount = 0,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.systemStatusLabel = 'System Ready',
    this.systemStatusTone = AegisStatusTone.neutral,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = AegisStatusTone.neutral,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = AegisStatusTone.neutral,
    this.onSessionTap,
    this.onTitleTap,
    this.onExceptionTap,
    this.onOfflineQueueTap,
    this.onSystemStatusTap,
    this.onEdcStatusTap,
    this.onPrinterStatusTap,
  }) : variant = AegisTopStatusBarVariant.activeRegister,
       branchCode = '',
       terminalId = '',
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <AegisSegmentOption<String>>[],
       selectedTabValue = '',
       warningMessage = '',
       buildBadge = '',
       onBack = null,
       onBackToRegister = null,
       onTabChanged = null;

  const AegisTopStatusBar.paymentExecution({
    required this.title,
    required this.currentStep,
    required this.totalSteps,
    super.key,
    this.isBackLocked = false,
    this.onBack,
  }) : variant = AegisTopStatusBarVariant.paymentExecution,
       storeName = '',
       branchCode = '',
       terminalId = '',
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       systemStatusLabel = '',
       systemStatusTone = AegisStatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = AegisStatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = AegisStatusTone.ready,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <AegisSegmentOption<String>>[],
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
       onTabChanged = null;

  const AegisTopStatusBar.receiptPostAuth({
    required this.terminalId,
    required this.cashierShortName,
    super.key,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.onOfflineQueueTap,
  }) : variant = AegisTopStatusBarVariant.receiptPostAuth,
       storeName = '',
       branchCode = '',
       registerLabel = '',
       exceptionCount = 0,
       systemStatusLabel = '',
       systemStatusTone = AegisStatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = AegisStatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = AegisStatusTone.ready,
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <AegisSegmentOption<String>>[],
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
       onTabChanged = null;

  const AegisTopStatusBar.supervisorConsole({
    required this.title,
    required this.batchNumber,
    required this.isBatchOpen,
    required this.tabs,
    required this.selectedTabValue,
    required this.onBackToRegister,
    required this.onTabChanged,
    super.key,
  }) : variant = AegisTopStatusBarVariant.supervisorConsole,
       storeName = '',
       branchCode = '',
       terminalId = '',
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       systemStatusLabel = '',
       systemStatusTone = AegisStatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = AegisStatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = AegisStatusTone.ready,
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
       onBack = null;

  const AegisTopStatusBar.chaosStagingGuard({
    required this.onBackToRegister,
    super.key,
    this.warningMessage = 'STAGING: Fault Injection Active · Mock HAL',
    this.buildBadge = 'staging_mock · MOCK_HAL_V2',
  }) : variant = AegisTopStatusBarVariant.chaosStagingGuard,
       storeName = '',
       branchCode = '',
       terminalId = '',
       registerLabel = '',
       cashierShortName = '',
       exceptionCount = 0,
       isOffline = false,
       offlineQueuedCount = 0,
       systemStatusLabel = '',
       systemStatusTone = AegisStatusTone.ready,
       edcStatusLabel = '',
       edcStatusTone = AegisStatusTone.ready,
       printerStatusLabel = '',
       printerStatusTone = AegisStatusTone.ready,
       title = '',
       currentStep = 1,
       totalSteps = 1,
       isBackLocked = false,
       batchNumber = 0,
       isBatchOpen = true,
       tabs = const <AegisSegmentOption<String>>[],
       selectedTabValue = '',
       onSessionTap = null,
       onTitleTap = null,
       onExceptionTap = null,
       onOfflineQueueTap = null,
       onSystemStatusTap = null,
       onEdcStatusTap = null,
       onPrinterStatusTap = null,
       onBack = null,
       onTabChanged = null;

  final AegisTopStatusBarVariant variant;
  final String storeName;
  final String branchCode;
  final String terminalId;
  final String registerLabel;
  final String cashierShortName;
  final int exceptionCount;
  final bool isOffline;
  final int offlineQueuedCount;
  final String systemStatusLabel;
  final AegisStatusTone systemStatusTone;
  final String edcStatusLabel;
  final AegisStatusTone edcStatusTone;
  final String printerStatusLabel;
  final AegisStatusTone printerStatusTone;
  final String title;
  final int currentStep;
  final int totalSteps;
  final bool isBackLocked;
  final int batchNumber;
  final bool isBatchOpen;
  final List<AegisSegmentOption<String>> tabs;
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

  @override
  Widget build(BuildContext context) {
    final isChaos = variant == AegisTopStatusBarVariant.chaosStagingGuard;
    final background = isChaos ? AegisColors.warningContainer : AegisColors.surfaceContainer;
    final borderColor = isChaos ? AegisColors.warning : AegisColors.outlineVariant;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < AegisSpacing.tabletBreakpoint;
        final horizontalPadding = isCompact
            ? AegisSpacing.pageMarginMobile
            : AegisSpacing.pageMargin;

        final content = switch (variant) {
          AegisTopStatusBarVariant.preShift => _buildPreShift(isCompact: isCompact),
          AegisTopStatusBarVariant.activeRegister => _buildActiveRegister(isCompact: isCompact),
          AegisTopStatusBarVariant.paymentExecution => _buildPaymentExecution(),
          AegisTopStatusBarVariant.receiptPostAuth => _buildReceiptPostAuth(isCompact: isCompact),
          AegisTopStatusBarVariant.supervisorConsole => _buildSupervisorConsole(
            isCompact: isCompact,
          ),
          AegisTopStatusBarVariant.chaosStagingGuard => _buildChaosStagingGuard(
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
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: AegisSpacing.sm,
              ),
              child: content,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreShift({required bool isCompact}) {
    final identity = Semantics(
      label: storeName,
      container: true,
      excludeSemantics: true,
      child: Text(
        storeName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AegisTypography.titleMd,
      ),
    );

    final pills = _buildPeripheralPills(includeSystemReady: true);

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          identity,
          const SizedBox(height: AegisSpacing.xs),
          pills,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(child: identity),
        const SizedBox(width: AegisSpacing.md),
        Flexible(child: pills),
      ],
    );
  }

  AegisStatusTone? _highestHealthAlertTone() {
    final tones = <AegisStatusTone>[systemStatusTone, edcStatusTone, printerStatusTone];
    if (tones.contains(AegisStatusTone.critical)) {
      return AegisStatusTone.critical;
    }
    if (tones.contains(AegisStatusTone.warning)) {
      return AegisStatusTone.warning;
    }
    return null;
  }

  Widget _buildActiveRegister({required bool isCompact}) {
    final healthAlertTone = _highestHealthAlertTone();
    final sessionLabel = switch (healthAlertTone) {
      AegisStatusTone.critical =>
        '$storeName · $registerLabel · Cashier: $cashierShortName · System fault',
      AegisStatusTone.warning =>
        '$storeName · $registerLabel · Cashier: $cashierShortName · System alert',
      _ => '$storeName · $registerLabel · Cashier: $cashierShortName',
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
                style: AegisTypography.titleMd,
              ),
            ),
            if (healthAlertTone != null) ...<Widget>[
              const SizedBox(width: AegisSpacing.xs),
              SizedBox(
                key: const ValueKey<String>('session-health-alert-indicator'),
                width: 8,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: healthAlertTone == AegisStatusTone.critical
                        ? AegisColors.error
                        : AegisColors.warning,
                    borderRadius: AegisRadii.pillRadius,
                  ),
                ),
              ),
            ],
            if (tapSession != null) ...<Widget>[
              const SizedBox(width: AegisSpacing.xs),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: AegisColors.onSurfaceVariant,
              ),
            ],
          ],
        ),
        Text(
          '$registerLabel · Cashier: $cashierShortName',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AegisTypography.labelSm.copyWith(
            color: AegisColors.onSurfaceVariant,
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
            borderRadius: AegisRadii.smRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.xs,
                  vertical: AegisSpacing.xs,
                ),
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
            borderRadius: AegisRadii.smRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.xs,
                  vertical: AegisSpacing.xs,
                ),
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

    final statusPills = <Widget>[
      if (exceptionCount > 0)
        AegisStatusPill(
          label: exceptionCount == 1 ? '1 Exception' : '$exceptionCount Exceptions',
          tone: AegisStatusTone.warning,
          showDot: false,
          isLive: true,
          showChevron: onExceptionTap != null,
          onTap: onExceptionTap,
        ),
      if (isOffline || offlineQueuedCount > 0)
        AegisStatusPill(
          label: 'Offline · $offlineQueuedCount Queued',
          tone: AegisStatusTone.neutral,
          showDot: false,
          isLive: true,
          showChevron: onOfflineQueueTap != null,
          onTap: onOfflineQueueTap,
        ),
    ];

    final wrappedPills = Wrap(
      spacing: AegisSpacing.sm,
      runSpacing: AegisSpacing.xs,
      alignment: isCompact ? WrapAlignment.start : WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: statusPills,
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          identityTrigger,
          if (statusPills.isNotEmpty) ...<Widget>[
            const SizedBox(height: AegisSpacing.xs),
            wrappedPills,
          ],
        ],
      );
    }

    return Row(
      children: <Widget>[
        Flexible(child: identityTrigger),
        if (statusPills.isNotEmpty) ...<Widget>[
          const SizedBox(width: AegisSpacing.md),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: wrappedPills),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentExecution() {
    final backEnabled = !isBackLocked && onBack != null;

    return Row(
      children: <Widget>[
        _HeaderBackButton(
          label: 'Back',
          semanticLabel: backEnabled ? 'Back' : 'Back locked during payment',
          isLocked: isBackLocked,
          onPressed: backEnabled ? onBack : null,
        ),
        const SizedBox(width: AegisSpacing.sm),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AegisTypography.titleMd,
          ),
        ),
        const SizedBox(width: AegisSpacing.sm),
        AegisCountBadge(
          label: 'Step $currentStep of $totalSteps',
          tone: AegisCountBadgeTone.neutral,
          semanticLabel: 'Step $currentStep of $totalSteps',
        ),
      ],
    );
  }

  Widget _buildReceiptPostAuth({required bool isCompact}) {
    final identity = Text(
      'Terminal $terminalId · Cashier: $cashierShortName',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
    );

    final connectivityPill = isOffline || offlineQueuedCount > 0
        ? AegisStatusPill(
            label: 'Offline · $offlineQueuedCount Queued',
            tone: AegisStatusTone.offline,
            isLive: true,
            showChevron: onOfflineQueueTap != null,
            onTap: onOfflineQueueTap,
          )
        : AegisStatusPill(
            label: 'Online',
            tone: AegisStatusTone.ready,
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
          const SizedBox(height: AegisSpacing.xs),
          Align(alignment: Alignment.centerLeft, child: connectivityPill),
        ],
      );
    }

    return Row(
      children: <Widget>[
        Expanded(child: identity),
        const SizedBox(width: AegisSpacing.md),
        connectivityPill,
      ],
    );
  }

  Widget _buildSupervisorConsole({required bool isCompact}) {
    final batchLabel = isBatchOpen ? 'Batch #$batchNumber · Open' : 'Batch #$batchNumber · Settled';
    final batchPill = AegisStatusPill(
      label: batchLabel,
      tone: isBatchOpen ? AegisStatusTone.ready : AegisStatusTone.neutral,
      isLive: true,
    );

    final backButton = _HeaderBackButton(
      label: 'Register',
      semanticLabel: 'Back to Register',
      onPressed: onBackToRegister,
    );

    final tabChanged = onTabChanged;
    final tabControl = tabChanged == null || tabs.isEmpty
        ? const SizedBox.shrink()
        : AegisSegmentedControl<String>(
            options: tabs,
            selectedValue: selectedTabValue,
            onChanged: tabChanged,
            semanticLabel: '$title navigation tabs',
          );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              backButton,
              const SizedBox(width: AegisSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AegisTypography.titleMd,
                ),
              ),
              const SizedBox(width: AegisSpacing.xs),
              Flexible(child: batchPill),
            ],
          ),
          if (tabs.isNotEmpty) ...<Widget>[const SizedBox(height: AegisSpacing.xs), tabControl],
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        const SizedBox(width: AegisSpacing.sm),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AegisTypography.titleMd,
          ),
        ),
        if (tabs.isNotEmpty) ...<Widget>[
          const SizedBox(width: AegisSpacing.md),
          Expanded(
            flex: 2,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: tabControl,
              ),
            ),
          ),
        ],
        const SizedBox(width: AegisSpacing.md),
        batchPill,
      ],
    );
  }

  Widget _buildChaosStagingGuard({required bool isCompact}) {
    final backButton = _HeaderBackButton(
      label: 'Register',
      semanticLabel: 'Back to Register',
      foregroundColor: AegisColors.onWarningContainer,
      onPressed: onBackToRegister,
    );

    final warningText = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Icon(Icons.science_outlined, size: 18, color: AegisColors.onWarningContainer),
        const SizedBox(width: AegisSpacing.xs),
        Flexible(
          child: Text(
            warningMessage,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AegisTypography.labelMd.copyWith(
              color: AegisColors.onWarningContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: AegisColors.surfaceContainer,
        borderRadius: AegisRadii.pillRadius,
        border: Border.all(color: AegisColors.warning),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.md, vertical: AegisSpacing.xs),
        child: Text(
          buildBadge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AegisTypography.monoSm.copyWith(color: AegisColors.onWarningContainer),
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
              const SizedBox(width: AegisSpacing.sm),
              Expanded(child: warningText),
            ],
          ),
          const SizedBox(height: AegisSpacing.xs),
          Align(alignment: Alignment.centerLeft, child: badge),
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        const SizedBox(width: AegisSpacing.md),
        Expanded(child: warningText),
        const SizedBox(width: AegisSpacing.md),
        badge,
      ],
    );
  }

  Widget _buildPeripheralPills({required bool includeSystemReady}) {
    return Wrap(
      spacing: AegisSpacing.sm,
      runSpacing: AegisSpacing.xs,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (includeSystemReady)
          AegisStatusPill(
            label: systemStatusLabel,
            tone: systemStatusTone,
            showDot: false,
            showChevron: onSystemStatusTap != null,
            isLive: true,
            onTap: onSystemStatusTap,
          ),
        AegisStatusPill(
          label: edcStatusLabel,
          tone: edcStatusTone,
          showDot: false,
          isLive: true,
          onTap: onEdcStatusTap,
        ),
        AegisStatusPill(
          label: printerStatusLabel,
          tone: printerStatusTone,
          showDot: false,
          isLive: true,
          onTap: onPrinterStatusTap,
        ),
      ],
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({
    required this.label,
    required this.semanticLabel,
    this.isLocked = false,
    this.foregroundColor = AegisColors.onSurface,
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
    final effectiveColor = enabled ? foregroundColor : AegisColors.onSurfaceVariant;

    return Semantics(
      label: semanticLabel,
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? callback : null,
          borderRadius: AegisRadii.smRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isLocked ? Icons.lock_outline : Icons.arrow_back_rounded,
                    size: 18,
                    color: effectiveColor,
                  ),
                  const SizedBox(width: AegisSpacing.xs),
                  Text(
                    label,
                    style: AegisTypography.labelMd.copyWith(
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

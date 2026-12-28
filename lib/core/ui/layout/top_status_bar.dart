import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/count_badge.dart';
import 'package:pos/core/ui/primitives/segmented_control.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';

enum TopStatusBarVariant {
  preShift,
  activeRegister,
  paymentExecution,
  receiptPostAuth,
  supervisorConsole,
  chaosStagingGuard,
}

class TopStatusBar extends StatelessWidget {
  const TopStatusBar.preShift({
    required this.storeName,
    required this.branchCode,
    required this.terminalId,
    super.key,
    this.systemStatusLabel = 'System Ready',
    this.systemStatusTone = StatusTone.neutral,
    this.onSystemStatusTap,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = StatusTone.neutral,
    this.onEdcStatusTap,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = StatusTone.neutral,
    this.onPrinterStatusTap,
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

  const TopStatusBar.activeRegister({
    required this.storeName,
    required this.registerLabel,
    required this.cashierShortName,
    super.key,
    this.exceptionCount = 0,
    this.isOffline = false,
    this.offlineQueuedCount = 0,
    this.systemStatusLabel = 'System Ready',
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

  const TopStatusBar.paymentExecution({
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
       onTabChanged = null;

  const TopStatusBar.receiptPostAuth({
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
       onTabChanged = null;

  const TopStatusBar.supervisorConsole({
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
       onBack = null;

  const TopStatusBar.chaosStagingGuard({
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
       onTabChanged = null;

  final TopStatusBarVariant variant;
  final String storeName;
  final String branchCode;
  final String terminalId;
  final String registerLabel;
  final String cashierShortName;
  final int exceptionCount;
  final bool isOffline;
  final int offlineQueuedCount;
  final String systemStatusLabel;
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

  @override
  Widget build(BuildContext context) {
    final isChaos = variant == TopStatusBarVariant.chaosStagingGuard;
    final background = isChaos ? PosColors.warningContainer : PosColors.surfaceContainer;
    final borderColor = isChaos ? PosColors.warning : PosColors.outlineVariant;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < Spacing.tabletBreakpoint;
        final horizontalPadding = isCompact ? Spacing.pageMarginMobile : Spacing.pageMargin;

        final content = switch (variant) {
          TopStatusBarVariant.preShift => _buildPreShift(isCompact: isCompact),
          TopStatusBarVariant.activeRegister => _buildActiveRegister(isCompact: isCompact),
          TopStatusBarVariant.paymentExecution => _buildPaymentExecution(),
          TopStatusBarVariant.receiptPostAuth => _buildReceiptPostAuth(isCompact: isCompact),
          TopStatusBarVariant.supervisorConsole => _buildSupervisorConsole(isCompact: isCompact),
          TopStatusBarVariant.chaosStagingGuard => _buildChaosStagingGuard(isCompact: isCompact),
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

  Widget _buildPreShift({required bool isCompact}) {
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

    final statusEntries = <_StatusMenuEntry>[
      _StatusMenuEntry(label: systemStatusLabel, tone: systemStatusTone, onTap: onSystemStatusTap),
      _StatusMenuEntry(label: edcStatusLabel, tone: edcStatusTone, onTap: onEdcStatusTap),
      _StatusMenuEntry(
        label: printerStatusLabel,
        tone: printerStatusTone,
        onTap: onPrinterStatusTap,
      ),
    ];

    if (isCompact) {
      return Row(
        children: <Widget>[
          Expanded(child: identity),
          const SizedBox(width: Spacing.sm),
          _StatusDropdownButton(entries: statusEntries),
        ],
      );
    }

    final pills = _buildPeripheralPills(includeSystemReady: true);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(child: identity),
        const SizedBox(width: Spacing.md),
        Flexible(child: pills),
      ],
    );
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

  Widget _buildActiveRegister({required bool isCompact}) {
    final healthAlertTone = _highestHealthAlertTone();
    final sessionLabel = switch (healthAlertTone) {
      StatusTone.critical =>
        '$storeName · $registerLabel · Cashier: $cashierShortName · System fault',
      StatusTone.warning =>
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
          '$registerLabel · Cashier: $cashierShortName',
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
          label: exceptionCount == 1 ? '1 Exception' : '$exceptionCount Exceptions',
          tone: StatusTone.warning,
          onTap: onExceptionTap,
        ),
      if (isOffline || offlineQueuedCount > 0)
        _StatusMenuEntry(
          label: 'Offline · $offlineQueuedCount Queued',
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
        ],
      );
    }

    final statusPills = <Widget>[
      for (final entry in statusEntries)
        StatusPill(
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

    return Row(
      children: <Widget>[
        Flexible(child: identityTrigger),
        if (statusPills.isNotEmpty) ...<Widget>[
          const SizedBox(width: Spacing.md),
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
        CountBadge(
          label: 'Step $currentStep of $totalSteps',
          tone: CountBadgeTone.neutral,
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
      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
    );

    final connectivityPill = isOffline || offlineQueuedCount > 0
        ? StatusPill(
            label: 'Offline · $offlineQueuedCount Queued',
            tone: StatusTone.offline,
            isLive: true,
            showChevron: onOfflineQueueTap != null,
            onTap: onOfflineQueueTap,
          )
        : StatusPill(
            label: 'Online',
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

  Widget _buildSupervisorConsole({required bool isCompact}) {
    final batchLabel = isBatchOpen ? 'Batch #$batchNumber · Open' : 'Batch #$batchNumber · Settled';
    final batchPill = StatusPill(
      key: const ValueKey<String>('supervisor-batch-pill'),
      label: batchLabel,
      tone: isBatchOpen ? StatusTone.ready : StatusTone.neutral,
      isLive: true,
    );

    final backButton = _HeaderBackButton(
      key: const ValueKey<String>('supervisor-back-register-btn'),
      label: 'Register',
      semanticLabel: 'Back to Register',
      onPressed: onBackToRegister,
    );

    final tabChanged = onTabChanged;
    final tabControl = tabChanged == null || tabs.isEmpty
        ? const SizedBox.shrink()
        : SegmentedControl<String>(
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
              const SizedBox(width: Spacing.xs),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.titleMd,
                ),
              ),
              const SizedBox(width: Spacing.xs),
              Flexible(child: batchPill),
            ],
          ),
          if (tabs.isNotEmpty) ...<Widget>[const SizedBox(height: Spacing.xs), tabControl],
        ],
      );
    }

    return Row(
      children: <Widget>[
        backButton,
        const SizedBox(width: Spacing.sm),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PosTypography.titleMd,
          ),
        ),
        if (tabs.isNotEmpty) ...<Widget>[
          const SizedBox(width: Spacing.md),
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
        const SizedBox(width: Spacing.md),
        batchPill,
      ],
    );
  }

  Widget _buildChaosStagingGuard({required bool isCompact}) {
    final backButton = _HeaderBackButton(
      label: 'Register',
      semanticLabel: 'Back to Register',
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

  Widget _buildPeripheralPills({required bool includeSystemReady}) {
    return Wrap(
      spacing: Spacing.sm,
      runSpacing: Spacing.xs,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (includeSystemReady)
          StatusPill(
            label: systemStatusLabel,
            tone: systemStatusTone,
            showDot: false,
            showChevron: onSystemStatusTap != null,
            isLive: true,
            onTap: onSystemStatusTap,
          ),
        StatusPill(
          label: edcStatusLabel,
          tone: edcStatusTone,
          showDot: false,
          isLive: true,
          onTap: onEdcStatusTap,
        ),
        StatusPill(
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
    final triggerLabel = entries.length == 1 || isAlert ? highest.label : 'Status';
    final (background, border, foreground) = _colorsForTone(highest.tone);
    final semanticLabel = entries.length == 1
        ? '${highest.label}, open status menu'
        : '$triggerLabel, ${entries.length} status items, open status menu';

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
              child: StatusPill(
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

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/ports/master_data_sync_port.dart';

class StoreSettingsGate extends StatefulWidget {
  const StoreSettingsGate({
    required this.sessionContext,
    required this.masterDataSync,
    required this.child,
    super.key,
  });

  final SessionContext sessionContext;
  final MasterDataSyncPort masterDataSync;
  final Widget child;

  @override
  State<StoreSettingsGate> createState() => _StoreSettingsGateState();
}

class _StoreSettingsGateState extends State<StoreSettingsGate> {
  StreamSubscription<SyncResult>? _syncSubscription;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _syncSubscription = widget.masterDataSync.dataChangedStream.listen(
      (_) => unawaited(widget.sessionContext.refreshTerminalConfig()),
    );
    unawaited(_load(widget.sessionContext.refreshTerminalConfig));
  }

  @override
  void dispose() {
    unawaited(_syncSubscription?.cancel());
    super.dispose();
  }

  Future<void> _retry() => _load(() async {
    await widget.masterDataSync.syncMasterData();
    await widget.sessionContext.refreshTerminalConfig();
  });

  Future<void> _load(Future<void> Function() load) async {
    if (!_isLoading) {
      setState(() => _isLoading = true);
    }
    try {
      await load();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.sessionContext,
      builder: (context, _) {
        final config = widget.sessionContext.terminalConfig;
        if (config != null) {
          return StoreMoneyScope(settings: config.moneySettings, child: widget.child);
        }
        if (_isLoading) {
          return const ColoredBox(color: PosColors.surface);
        }
        final strings = context.strings.common;
        return Scaffold(
          backgroundColor: PosColors.surface,
          body: SafeArea(
            child: PosEmptyState(
              key: const ValueKey<String>('store-settings-missing'),
              icon: LucideIcons.store,
              title: strings.storeNotReadyTitle,
              message: strings.storeNotReadyMessage,
              action: PosPrimaryButton(
                key: const ValueKey<String>('store-settings-retry-btn'),
                label: strings.tryAgain,
                onPressed: () => unawaited(_retry()),
              ),
            ),
          ),
        );
      },
    );
  }
}

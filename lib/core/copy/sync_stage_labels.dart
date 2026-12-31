import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/ports/master_data_sync_port.dart';

extension SyncStageLabels on BootShiftStrings {
  String syncStage(SyncStage stage, {int items = 0, int operators = 0}) => switch (stage) {
    SyncStage.idle => syncIdle,
    SyncStage.openingDatabase => syncOpening,
    SyncStage.fetchingTerminalConfig => syncSettings,
    SyncStage.fetchingOperators => syncOperators,
    SyncStage.fetchingCatalog => syncCatalog,
    SyncStage.provisioningSqlite => syncSaving,
    SyncStage.completed => syncDone(items, operators),
    SyncStage.offlineFallback => offlineReady(items),
    SyncStage.failed => serverUnreachable,
  };
}

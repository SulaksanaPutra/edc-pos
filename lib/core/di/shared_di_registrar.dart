import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/core/routing/single_flight_nav_guard.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/fsm/idempotency_guard.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/ports/wal_repository_port.dart';

void registerSharedDependencies(
  GetIt sl, {
  required PosDatabase database,
  required DualClock clock,
  required WalRepositoryPort walRepository,
}) {
  sl
    ..registerSingleton<PosDatabase>(database)
    ..registerSingleton<DualClock>(clock)
    ..registerSingleton<WalRepositoryPort>(walRepository)
    ..registerSingleton<HeldOrderRepositoryPort>(HeldOrderDao(database))
    ..registerSingleton<IdempotencyGuard>(IdempotencyGuard(clock: clock))
    ..registerSingleton<LedgerJournalEngine>(const LedgerJournalEngine())
    ..registerSingleton<SingleFlightNavGuard>(SingleFlightNavGuard());
}

import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/daos/held_order_dao.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/fsm/idempotency_guard.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_engine.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:get_it/get_it.dart';

/// Registers flavor-agnostic database, domain services, and navigation guard.
void registerSharedDependencies(
  GetIt sl, {
  required AegisDatabase database,
  required DualClock clock,
  required WalRepositoryPort walRepository,
}) {
  sl
    ..registerSingleton<AegisDatabase>(database)
    ..registerSingleton<DualClock>(clock)
    ..registerSingleton<WalRepositoryPort>(walRepository)
    ..registerSingleton<HeldOrderRepositoryPort>(HeldOrderDao(database))
    ..registerSingleton<IdempotencyGuard>(IdempotencyGuard(clock: clock))
    ..registerSingleton<LedgerJournalEngine>(const LedgerJournalEngine())
    ..registerSingleton<SingleFlightNavGuard>(SingleFlightNavGuard());
}

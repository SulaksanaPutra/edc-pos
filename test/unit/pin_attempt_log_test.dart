import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';

import 'support/store_money_fixtures.dart';

void main() {
  late PosDatabase db;
  late FakeDualClock clock;
  late PinAttemptLog log;

  setUp(() {
    db = PosDatabase(NativeDatabase.memory());
    clock = FakeDualClock();
    log = PinAttemptLog();
  });

  tearDown(() => db.close());

  PinLockoutBloc openWindow({PinAttemptScope scope = PinAttemptScope.supervisor}) {
    final bloc = PinLockoutBloc(
      dualClock: clock,
      walRepository: WalDao(db),
      terminalId: 'T-1',
      currency: idr,
      attemptLog: log,
      scope: scope,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  Future<PinLockoutBloc> failOnce({PinAttemptScope scope = PinAttemptScope.supervisor}) async {
    final bloc = openWindow(scope: scope)..add(const PinLockoutFailedAttemptRecorded());
    await pumpEventQueue();
    await bloc.close();
    return bloc;
  }

  test('closing and reopening the PIN window does not give new tries', () async {
    for (var i = 0; i < 4; i++) {
      await failOnce();
    }
    final reopened = openWindow();
    expect(reopened.state.isKeypadLocked, isTrue);
    expect(reopened.state.remainingMs, 30000);

    clock.advanceMs(30000);
    expect(openWindow().state.isKeypadLocked, isFalse);
    expect((await failOnce()).state.tier, PinLockoutTier.lockout5m);
    clock.advanceMs(299999);
    expect(openWindow().state.isKeypadLocked, isTrue);
  });

  test('a hard lock stays after the window is reopened', () async {
    for (var i = 0; i < 8; i++) {
      await failOnce();
      clock.advanceMs(300000);
    }
    expect(openWindow().state.isHardLockdown, isTrue);
  });

  test('a correct PIN starts the count again, but only for its own kind of PIN', () async {
    for (var i = 0; i < 3; i++) {
      await failOnce();
    }
    final staff = openWindow(scope: PinAttemptScope.staff)..add(const PinLockoutSuccessRecorded());
    await pumpEventQueue();
    expect(staff.state.consecutiveFailures, 0);
    expect(openWindow().state.consecutiveFailures, 3);

    openWindow().add(const PinLockoutSuccessRecorded());
    await pumpEventQueue();
    expect(openWindow().state.consecutiveFailures, 0);
  });

  test('sign-in waits after four wrong passcodes, even for the right one', () {
    Notice? signIn(int nowMs, {required bool isCorrect}) =>
        log.check(PinAttemptScope.staff, nowMonotonicMs: nowMs, isCorrect: () => isCorrect);

    for (var i = 1; i <= 3; i++) {
      expect(signIn(0, isCorrect: false), Notice(NoticeCode.pinAttemptFailed, count: i));
    }
    expect(signIn(0, isCorrect: false), const Notice(NoticeCode.pinTryLater, count: 30));
    expect(signIn(1000, isCorrect: true), const Notice(NoticeCode.pinTryLater, count: 29));
    expect(signIn(30000, isCorrect: true), isNull);
    expect(log.read(PinAttemptScope.staff).failures, 0);
  });
}

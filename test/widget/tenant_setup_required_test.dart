import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/ui/tenant_setup_required_app.dart';
import 'package:pos/main_production.dart' as production;
import 'package:pos/main_staging.dart' as staging;
import 'package:pos/ports/wal_repository_port.dart';

void main() {
  for (final (name, start) in <(String, Future<void> Function())>[
    ('staging', staging.main),
    ('production', production.main),
  ]) {
    testWidgets('$name does not start without TENANT_ID', (tester) async {
      await start();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(TenantSetupRequiredApp), findsOneWidget);
      expect(find.text('This App Is Not Set Up'), findsOneWidget);
      expect(find.byType(PosApp), findsNothing);
      expect(GetIt.instance.isRegistered<WalRepositoryPort>(), isFalse);
    });
  }
}

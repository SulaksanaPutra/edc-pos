import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_state.dart';

import 'support/store_money_fixtures.dart';

void main() {
  const testCatalog = <CatalogItem>[
    CatalogItem(
      id: 'cat-bev-01',
      sku: 'BEV-ESP',
      name: 'Double Espresso',
      categoryId: 'cat-bev',
      categoryName: 'Beverages',
      unitPriceMinor: Money(32000, idr),
    ),
    CatalogItem(
      id: 'cat-bev-02',
      sku: 'BEV-LAT',
      name: 'Oat Latte',
      categoryId: 'cat-bev',
      categoryName: 'Beverages',
      unitPriceMinor: Money(48000, idr),
    ),
    CatalogItem(
      id: 'cat-bev-03',
      sku: 'BEV-MTC',
      name: 'Matcha Latte',
      categoryId: 'cat-bev',
      categoryName: 'Beverages',
      unitPriceMinor: Money(50000, idr),
    ),
    CatalogItem(
      id: 'cat-pst-01',
      sku: 'PST-CRS',
      name: 'Butter Croissant',
      categoryId: 'cat-pst',
      categoryName: 'Pastries',
      unitPriceMinor: Money(38000, idr),
    ),
    CatalogItem(
      id: 'cat-mrc-01',
      sku: 'MRC-KNT',
      name: 'House Roast 250g',
      categoryId: 'cat-mrc',
      categoryName: 'Beans & Merch',
      unitPriceMinor: Money(165000, idr),
    ),
  ];

  group('CatalogBloc', () {
    Future<({PosDatabase db, CatalogBloc bloc})> setUpEnv() async {
      final db = PosDatabase(NativeDatabase.memory());
      final repo = WalDao(db);
      await seedStore(db);
      for (final item in testCatalog) {
        await repo.insertCatalogItemIfAbsent(item);
      }
      final bloc = CatalogBloc(walRepository: repo);
      return (db: db, bloc: bloc);
    }

    test('loads active catalog items and filters by category and query', () async {
      final env = await setUpEnv();
      addTearDown(() async {
        await env.bloc.close();
        await env.db.close();
      });

      env.bloc.add(const CatalogLoadRequested());
      await expectLater(
        env.bloc.stream,
        emitsThrough(
          isA<CatalogState>()
              .having((s) => s.status, 'status', CatalogStatus.ready)
              .having((s) => s.allItems.length, 'allItems.length', testCatalog.length),
        ),
      );

      env.bloc.add(const CatalogCategorySelected('cat-bev'));
      await expectLater(
        env.bloc.stream,
        emits(
          isA<CatalogState>()
              .having((s) => s.selectedCategoryId, 'selectedCategoryId', 'cat-bev')
              .having((s) => s.filteredItems.length, 'bev count', 3),
        ),
      );

      env.bloc.add(const CatalogSearchChanged('latte'));
      await expectLater(
        env.bloc.stream,
        emits(
          isA<CatalogState>().having(
            (s) => s.filteredItems.map((e) => e.sku).toList(),
            'skus',
            <String>['BEV-LAT', 'BEV-MTC'],
          ),
        ),
      );

      env.bloc
        ..add(const CatalogCategorySelected(null))
        ..add(const CatalogSearchChanged('mrc-knt'));
      await expectLater(
        env.bloc.stream,
        emitsThrough(
          isA<CatalogState>()
              .having((s) => s.filteredItems.length, 'matched count', 1)
              .having((s) => s.filteredItems.first.sku, 'sku', 'MRC-KNT'),
        ),
      );
    });

    test('supports exact case-insensitive SKU barcode lookup', () async {
      final env = await setUpEnv();
      addTearDown(() async {
        await env.bloc.close();
        await env.db.close();
      });

      env.bloc.add(const CatalogLoadRequested());
      await expectLater(
        env.bloc.stream,
        emitsThrough(isA<CatalogState>().having((s) => s.status, 'status', CatalogStatus.ready)),
      );

      env.bloc.add(const CatalogBarcodeScanned('  pst-crs  '));
      await expectLater(
        env.bloc.stream,
        emits(
          isA<CatalogState>()
              .having((s) => s.lastScannedItem?.sku, 'lastScannedItem', 'PST-CRS')
              .having((s) => s.scanNotFoundSku, 'scanNotFoundSku', isNull),
        ),
      );

      env.bloc.add(const CatalogBarcodeScanned('NO-SUCH-SKU'));
      await expectLater(
        env.bloc.stream,
        emits(
          isA<CatalogState>()
              .having((s) => s.lastScannedItem, 'lastScannedItem', isNull)
              .having((s) => s.scanNotFoundSku, 'scanNotFoundSku', 'NO-SUCH-SKU'),
        ),
      );
    });
  });
}

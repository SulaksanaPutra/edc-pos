import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_state.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testCatalog = <CatalogItem>[
    CatalogItem(
      id: 'cat-bev-01',
      sku: 'BEV-ESP',
      name: 'Double Espresso',
      category: CatalogCategory.bev,
      unitPriceMinor: 32000,
      stockCount: 120,
    ),
    CatalogItem(
      id: 'cat-bev-02',
      sku: 'BEV-LAT',
      name: 'Oat Latte',
      category: CatalogCategory.bev,
      unitPriceMinor: 48000,
      stockCount: 85,
    ),
    CatalogItem(
      id: 'cat-bev-03',
      sku: 'BEV-MTC',
      name: 'Matcha Latte',
      category: CatalogCategory.bev,
      unitPriceMinor: 50000,
      stockCount: 55,
    ),
    CatalogItem(
      id: 'cat-pst-01',
      sku: 'PST-CRS',
      name: 'Butter Croissant',
      category: CatalogCategory.pst,
      unitPriceMinor: 38000,
      stockCount: 24,
    ),
    CatalogItem(
      id: 'cat-mrc-01',
      sku: 'MRC-KNT',
      name: 'House Roast 250g',
      category: CatalogCategory.mrc,
      unitPriceMinor: 165000,
      stockCount: 16,
    ),
  ];

  group('CatalogBloc', () {
    Future<({AegisDatabase db, CatalogBloc bloc})> setUpEnv() async {
      final db = AegisDatabase(NativeDatabase.memory());
      final repo = WalRepositoryImpl(db);
      for (final item in testCatalog) {
        await repo.dao.insertCatalogItemIfAbsent(item);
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

      env.bloc.add(const CatalogCategorySelected(CatalogCategory.bev));
      await expectLater(
        env.bloc.stream,
        emits(
          isA<CatalogState>()
              .having((s) => s.selectedCategory, 'selectedCategory', CatalogCategory.bev)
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

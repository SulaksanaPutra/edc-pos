import 'package:aegistill_mpos/adapters/database/daos/wal_dao.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';

/// Idempotent Kala Roastery flagship terminal seed (`TerminalConfig`, 2
/// operators, and 10 Indonesian specialty coffee, pastry & merch catalog SKUs).
final class KalaRoasterySeed {
  const KalaRoasterySeed._();

  static const TerminalConfig terminalConfig = TerminalConfig(
    terminalId: 'POS-KALA-01',
    storeName: 'Kala Roastery',
    branchCode: 'BALI-01',
    registerLabel: 'Register 01',
    defaultFloatMinor: 1500000,
    inventoryTrackingEnabled: true,
  );

  static const List<Operator> operators = <Operator>[
    Operator(
      id: 'op-cashier-01',
      displayName: 'Ayu Pratiwi',
      shortName: 'Ayu P.',
      role: OperatorRole.cashier,
      pinHash: 'sha256:cashier_demo_pin_hash_01',
    ),
    Operator(
      id: 'op-supervisor-01',
      displayName: 'Made Wijaya',
      shortName: 'Made W.',
      role: OperatorRole.supervisor,
      pinHash: 'sha256:supervisor_demo_pin_hash_01',
    ),
  ];

  static const List<CatalogItem> catalogItems = <CatalogItem>[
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
      name: 'Kala Oat Latte',
      category: CatalogCategory.bev,
      unitPriceMinor: 48000,
      stockCount: 85,
    ),
    CatalogItem(
      id: 'cat-bev-03',
      sku: 'BEV-V60',
      name: 'Kintamani V60 Pour Over',
      category: CatalogCategory.bev,
      unitPriceMinor: 52000,
      stockCount: 40,
    ),
    CatalogItem(
      id: 'cat-bev-04',
      sku: 'BEV-CBR',
      name: 'Cold Brew Tonic',
      category: CatalogCategory.bev,
      unitPriceMinor: 46000,
      stockCount: 60,
    ),
    CatalogItem(
      id: 'cat-bev-05',
      sku: 'BEV-MTC',
      name: 'Uji Matcha Latte',
      category: CatalogCategory.bev,
      unitPriceMinor: 50000,
      stockCount: 55,
    ),
    CatalogItem(
      id: 'cat-bev-06',
      sku: 'BEV-CHC',
      name: 'Single-Origin Bali Cacao',
      category: CatalogCategory.bev,
      unitPriceMinor: 45000,
      stockCount: 45,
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
      id: 'cat-pst-02',
      sku: 'PST-KGN',
      name: 'Kouign-Amann',
      category: CatalogCategory.pst,
      unitPriceMinor: 42000,
      stockCount: 18,
    ),
    CatalogItem(
      id: 'cat-mrc-01',
      sku: 'MRC-KNT',
      name: 'Kintamani Natural 250g',
      category: CatalogCategory.mrc,
      unitPriceMinor: 165000,
      stockCount: 16,
    ),
    CatalogItem(
      id: 'cat-mrc-02',
      sku: 'MRC-FLR',
      name: 'Flores Bajawa Washed 250g',
      category: CatalogCategory.mrc,
      unitPriceMinor: 155000,
      stockCount: 14,
    ),
  ];

  /// Seeds terminal configuration, operators, and catalog items idempotently.
  static Future<void> seedIfAbsent(WalDao dao) async {
    await dao.insertTerminalConfigIfAbsent(terminalConfig);
    for (final op in operators) {
      await dao.insertOperatorIfAbsent(op);
    }
    for (final item in catalogItems) {
      await dao.insertCatalogItemIfAbsent(item);
    }
  }
}

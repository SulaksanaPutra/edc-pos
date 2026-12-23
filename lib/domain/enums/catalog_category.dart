enum CatalogCategory {
  bev('BEV'),
  pst('PST'),
  mrc('MRC'),
  custom('CUSTOM');

  const CatalogCategory(this.wireValue);

  final String wireValue;

  static CatalogCategory fromWireValue(String value) {
    return switch (value) {
      'BEV' => CatalogCategory.bev,
      'PST' => CatalogCategory.pst,
      'MRC' => CatalogCategory.mrc,
      'CUSTOM' => CatalogCategory.custom,
      _ => throw ArgumentError.value(value, 'value', 'Unknown CatalogCategory'),
    };
  }
}

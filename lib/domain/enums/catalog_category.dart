enum CatalogCategory {
  bev('BEV'),
  pst('PST'),
  mrc('MRC'),
  custom('CUSTOM');

  const CatalogCategory(this.wireValue);

  final String wireValue;

  static CatalogCategory fromWireValue(String value) {
    return CatalogCategory.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown CatalogCategory'),
    );
  }
}

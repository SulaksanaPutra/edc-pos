import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:equatable/equatable.dart';

enum CatalogStatus { initial, loading, ready, failure }

final class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.initial,
    this.allItems = const <CatalogItem>[],
    this.filteredItems = const <CatalogItem>[],
    this.selectedCategory,
    this.searchQuery = '',
    this.lastScannedItem,
    this.scanNotFoundSku,
    this.errorMessage,
  });

  final CatalogStatus status;
  final List<CatalogItem> allItems;
  final List<CatalogItem> filteredItems;
  final CatalogCategory? selectedCategory;
  final String searchQuery;
  final CatalogItem? lastScannedItem;
  final String? scanNotFoundSku;
  final String? errorMessage;

  CatalogState copyWith({
    CatalogStatus? status,
    List<CatalogItem>? allItems,
    List<CatalogItem>? filteredItems,
    CatalogCategory? selectedCategory,
    bool clearSelectedCategory = false,
    String? searchQuery,
    CatalogItem? lastScannedItem,
    bool clearLastScannedItem = false,
    String? scanNotFoundSku,
    bool clearScanNotFoundSku = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CatalogState(
      status: status ?? this.status,
      allItems: allItems ?? this.allItems,
      filteredItems: filteredItems ?? this.filteredItems,
      selectedCategory: clearSelectedCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
      lastScannedItem: clearLastScannedItem ? null : (lastScannedItem ?? this.lastScannedItem),
      scanNotFoundSku: clearScanNotFoundSku ? null : (scanNotFoundSku ?? this.scanNotFoundSku),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    allItems,
    filteredItems,
    selectedCategory,
    searchQuery,
    lastScannedItem,
    scanNotFoundSku,
    errorMessage,
  ];
}

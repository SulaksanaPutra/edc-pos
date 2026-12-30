import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';

enum CatalogStatus { initial, loading, ready, failure }

final class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.initial,
    this.categories = const <CatalogItemCategory>[],
    this.allItems = const <CatalogItem>[],
    this.filteredItems = const <CatalogItem>[],
    this.selectedCategoryId,
    this.searchQuery = '',
    this.lastScannedItem,
    this.scanNotFoundSku,
    this.errorMessage,
  });

  final CatalogStatus status;
  final List<CatalogItemCategory> categories;
  final List<CatalogItem> allItems;
  final List<CatalogItem> filteredItems;
  final String? selectedCategoryId;
  final String searchQuery;
  final CatalogItem? lastScannedItem;
  final String? scanNotFoundSku;
  final String? errorMessage;

  CatalogState copyWith({
    CatalogStatus? status,
    List<CatalogItemCategory>? categories,
    List<CatalogItem>? allItems,
    List<CatalogItem>? filteredItems,
    String? selectedCategoryId,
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
      categories: categories ?? this.categories,
      allItems: allItems ?? this.allItems,
      filteredItems: filteredItems ?? this.filteredItems,
      selectedCategoryId: clearSelectedCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
      lastScannedItem: clearLastScannedItem ? null : (lastScannedItem ?? this.lastScannedItem),
      scanNotFoundSku: clearScanNotFoundSku ? null : (scanNotFoundSku ?? this.scanNotFoundSku),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    categories,
    allItems,
    filteredItems,
    selectedCategoryId,
    searchQuery,
    lastScannedItem,
    scanNotFoundSku,
    errorMessage,
  ];
}

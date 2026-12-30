import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/catalog_state.dart';
import 'package:pos/ports/wal_repository_port.dart';

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({required WalRepositoryPort walRepository})
    : _walRepository = walRepository,
      super(const CatalogState()) {
    on<CatalogLoadRequested>(_onLoadRequested);
    on<CatalogCategorySelected>(_onCategorySelected);
    on<CatalogSearchChanged>(_onSearchChanged);
    on<CatalogBarcodeScanned>(_onBarcodeScanned);
  }

  final WalRepositoryPort _walRepository;

  Future<void> _onLoadRequested(CatalogLoadRequested event, Emitter<CatalogState> emit) async {
    emit(state.copyWith(status: CatalogStatus.loading, clearErrorMessage: true));
    try {
      final categories = await _walRepository.getActiveCatalogCategories();
      if (isClosed) return;
      final items = await _walRepository.getActiveCatalogItems();
      if (isClosed) return;
      final activeItems = items.where((item) => item.isActive).toList(growable: false);
      emit(
        state.copyWith(
          status: CatalogStatus.ready,
          categories: categories,
          allItems: activeItems,
          filteredItems: _applyFilters(
            items: activeItems,
            categoryId: state.selectedCategoryId,
            query: state.searchQuery,
          ),
          clearLastScannedItem: true,
          clearScanNotFoundSku: true,
        ),
      );
    } on Exception catch (error) {
      if (isClosed) return;
      emit(state.copyWith(status: CatalogStatus.failure, errorMessage: error.toString()));
    }
  }

  void _onCategorySelected(CatalogCategorySelected event, Emitter<CatalogState> emit) {
    emit(
      state.copyWith(
        selectedCategoryId: event.categoryId,
        clearSelectedCategory: event.categoryId == null,
        filteredItems: _applyFilters(
          items: state.allItems,
          categoryId: event.categoryId,
          query: state.searchQuery,
        ),
      ),
    );
  }

  void _onSearchChanged(CatalogSearchChanged event, Emitter<CatalogState> emit) {
    emit(
      state.copyWith(
        searchQuery: event.query,
        filteredItems: _applyFilters(
          items: state.allItems,
          categoryId: state.selectedCategoryId,
          query: event.query,
        ),
      ),
    );
  }

  void _onBarcodeScanned(CatalogBarcodeScanned event, Emitter<CatalogState> emit) {
    final normalizedSku = event.sku.trim().toLowerCase();
    if (normalizedSku.isEmpty) {
      emit(state.copyWith(clearLastScannedItem: true, clearScanNotFoundSku: true));
      return;
    }
    CatalogItem? match;
    for (final item in state.allItems) {
      if (item.sku.trim().toLowerCase() == normalizedSku) {
        match = item;
        break;
      }
    }
    if (match != null) {
      emit(state.copyWith(lastScannedItem: match, clearScanNotFoundSku: true));
    } else {
      emit(state.copyWith(clearLastScannedItem: true, scanNotFoundSku: event.sku.trim()));
    }
  }

  List<CatalogItem> _applyFilters({
    required List<CatalogItem> items,
    required String? categoryId,
    required String query,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return items
        .where((item) {
          final matchesCategory = categoryId == null || item.categoryId == categoryId;
          if (!matchesCategory) {
            return false;
          }
          if (normalizedQuery.isEmpty) {
            return true;
          }
          return item.name.toLowerCase().contains(normalizedQuery) ||
              item.sku.toLowerCase().contains(normalizedQuery);
        })
        .toList(growable: false);
  }
}

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_search_field.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/features/pos_register/application/register_workspace_mode.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_state.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_product_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Left Catalog/Keypad workspace for Screen 02A POS Register (`#44`).
class PosCatalogWorkspace extends StatefulWidget {
  const PosCatalogWorkspace({
    required this.mode,
    required this.onModeChanged,
    required this.onProductSelected,
    super.key,
    this.onScanBarcode,
    this.inventoryTrackingEnabled = false,
    this.keypadChild,
  });

  final RegisterWorkspaceMode mode;
  final ValueChanged<RegisterWorkspaceMode> onModeChanged;
  final ValueChanged<CatalogItem> onProductSelected;
  final VoidCallback? onScanBarcode;
  final bool inventoryTrackingEnabled;
  final Widget? keypadChild;

  @override
  State<PosCatalogWorkspace> createState() => _PosCatalogWorkspaceState();
}

class _PosCatalogWorkspaceState extends State<PosCatalogWorkspace> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch(CatalogBloc bloc) {
    _searchController.clear();
    bloc.add(const CatalogSearchChanged(''));
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    final catalogBloc = context.read<CatalogBloc>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: AegisSearchField(
                key: const ValueKey<String>('pos-catalog-search'),
                controller: _searchController,
                onChanged: (value) => catalogBloc.add(CatalogSearchChanged(value)),
                onClear: () => _clearSearch(catalogBloc),
                onScanTap: widget.onScanBarcode,
              ),
            ),
            if (isTablet) ...<Widget>[
              const SizedBox(width: AegisSpacing.md),
              SizedBox(
                width: 240,
                child: AegisSegmentedControl<RegisterWorkspaceMode>(
                  key: const ValueKey<String>('pos-workspace-mode-switch'),
                  selectedValue: widget.mode,
                  size: AegisSegmentedSize.cashier,
                  options: const <AegisSegmentOption<RegisterWorkspaceMode>>[
                    AegisSegmentOption<RegisterWorkspaceMode>(
                      value: RegisterWorkspaceMode.catalog,
                      label: 'Catalog',
                    ),
                    AegisSegmentOption<RegisterWorkspaceMode>(
                      value: RegisterWorkspaceMode.keypad,
                      label: 'Keypad',
                    ),
                  ],
                  onChanged: widget.onModeChanged,
                ),
              ),
            ],
          ],
        ),
        if (!isTablet) ...<Widget>[
          const SizedBox(height: AegisSpacing.sm),
          AegisSegmentedControl<RegisterWorkspaceMode>(
            key: const ValueKey<String>('pos-workspace-mode-switch'),
            selectedValue: widget.mode,
            size: AegisSegmentedSize.cashier,
            options: const <AegisSegmentOption<RegisterWorkspaceMode>>[
              AegisSegmentOption<RegisterWorkspaceMode>(
                value: RegisterWorkspaceMode.catalog,
                label: 'Catalog',
              ),
              AegisSegmentOption<RegisterWorkspaceMode>(
                value: RegisterWorkspaceMode.keypad,
                label: 'Keypad',
              ),
            ],
            onChanged: widget.onModeChanged,
          ),
        ],
        const SizedBox(height: AegisSpacing.sm),
        if (widget.mode == RegisterWorkspaceMode.keypad)
          Expanded(
            child:
                widget.keypadChild ??
                const Center(
                  child: Text(
                    'Custom Amount Keypad',
                    key: ValueKey<String>('pos-keypad-slot'),
                    style: AegisTypography.titleMd,
                  ),
                ),
          )
        else
          Expanded(
            child: BlocBuilder<CatalogBloc, CatalogState>(
              builder: (context, state) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          AegisFilterChip(
                            key: const ValueKey<String>('pos-category-all'),
                            label: 'All Items',
                            selected: state.selectedCategory == null,
                            onSelected: (_) => catalogBloc.add(const CatalogCategorySelected(null)),
                          ),
                          for (final category in CatalogCategory.values) ...<Widget>[
                            const SizedBox(width: AegisSpacing.xs),
                            AegisFilterChip(
                              key: ValueKey<String>('pos-category-${category.wireValue}'),
                              label: category.wireValue,
                              selected: state.selectedCategory == category,
                              onSelected: (_) => catalogBloc.add(CatalogCategorySelected(category)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.md),
                    Expanded(
                      child: state.filteredItems.isEmpty
                          ? _EmptyCatalogState(
                              hasQuery: state.searchQuery.trim().isNotEmpty,
                              onClearSearch: () => _clearSearch(catalogBloc),
                            )
                          : GridView.builder(
                              key: const ValueKey<String>('pos-catalog-grid'),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isTablet ? 3 : 2,
                                mainAxisSpacing: AegisSpacing.md,
                                crossAxisSpacing: AegisSpacing.md,
                                mainAxisExtent: 148,
                              ),
                              itemCount: state.filteredItems.length,
                              itemBuilder: (context, index) {
                                final item = state.filteredItems[index];
                                return AegisProductTile(
                                  key: ValueKey<String>('pos-product-tile-${item.sku}'),
                                  item: item,
                                  inventoryTrackingEnabled: widget.inventoryTrackingEnabled,
                                  onTap: widget.onProductSelected,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

class _EmptyCatalogState extends StatelessWidget {
  const _EmptyCatalogState({required this.hasQuery, required this.onClearSearch});

  final bool hasQuery;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const AegisIconBadge(
              icon: Icons.search_off_rounded,
              tone: AegisIconBadgeTone.neutralSubtle,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
            const SizedBox(height: AegisSpacing.md),
            Text(
              hasQuery ? 'No matching items found' : 'No catalog items available',
              style: AegisTypography.titleMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AegisSpacing.xs),
            Text(
              hasQuery
                  ? 'Try another name or SKU, or clear the search filter.'
                  : 'Check catalog synchronization in System Diagnostics.',
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (hasQuery) ...<Widget>[
              const SizedBox(height: AegisSpacing.md),
              AegisSecondaryButton(
                key: const ValueKey<String>('pos-clear-search-btn'),
                label: 'Clear Search',
                onPressed: onClearSearch,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

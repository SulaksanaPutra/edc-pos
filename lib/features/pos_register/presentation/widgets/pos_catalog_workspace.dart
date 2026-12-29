import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/empty_state.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/search_field.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/segmented_control.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/pos_register/application/register_workspace_mode.dart';
import 'package:pos/features/pos_register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/catalog_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/product_tile.dart';

class PosCatalogWorkspace extends StatefulWidget {
  const PosCatalogWorkspace({
    required this.mode,
    required this.onModeChanged,
    required this.onProductSelected,
    super.key,
    this.onScanBarcode,
    this.onOpenBookingLookup,
    this.inventoryTrackingEnabled = false,
    this.isSelfCheckout = false,
    this.cartQuantitiesBySku = const <String, int>{},
    this.keypadChild,
  });

  final RegisterWorkspaceMode mode;
  final ValueChanged<RegisterWorkspaceMode> onModeChanged;
  final ValueChanged<CatalogItem> onProductSelected;
  final VoidCallback? onScanBarcode;
  final VoidCallback? onOpenBookingLookup;
  final bool inventoryTrackingEnabled;
  final bool isSelfCheckout;
  final Map<String, int> cartQuantitiesBySku;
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
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    final catalogBloc = context.read<CatalogBloc>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: SearchField(
                key: const ValueKey<String>('pos-catalog-search'),
                controller: _searchController,
                hintText: widget.isSelfCheckout
                    ? 'Search items or scan barcode'
                    : 'Search items or SKU',
                onChanged: (value) => catalogBloc.add(CatalogSearchChanged(value)),
                onClear: () => _clearSearch(catalogBloc),
                onScanTap: widget.onScanBarcode,
              ),
            ),
            if (!widget.isSelfCheckout && widget.onOpenBookingLookup != null) ...<Widget>[
              const SizedBox(width: Spacing.sm),
              SecondaryButton(
                key: const ValueKey<String>('pos-booking-lookup-btn'),
                label: 'Booking',
                leadingIcon: LucideIcons.qrCode,
                onPressed: widget.onOpenBookingLookup,
              ),
            ],
            if (isTablet && !widget.isSelfCheckout) ...<Widget>[
              const SizedBox(width: Spacing.md),
              SizedBox(
                width: 240,
                child: SegmentedControl<RegisterWorkspaceMode>(
                  key: const ValueKey<String>('pos-workspace-mode-switch'),
                  selectedValue: widget.mode,
                  size: SegmentedSize.cashier,
                  options: const <SegmentOption<RegisterWorkspaceMode>>[
                    SegmentOption<RegisterWorkspaceMode>(
                      value: RegisterWorkspaceMode.catalog,
                      label: 'Catalog',
                    ),
                    SegmentOption<RegisterWorkspaceMode>(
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
        if (!isTablet && !widget.isSelfCheckout) ...<Widget>[
          const SizedBox(height: Spacing.sm),
          SegmentedControl<RegisterWorkspaceMode>(
            key: const ValueKey<String>('pos-workspace-mode-switch'),
            selectedValue: widget.mode,
            size: SegmentedSize.cashier,
            options: const <SegmentOption<RegisterWorkspaceMode>>[
              SegmentOption<RegisterWorkspaceMode>(
                value: RegisterWorkspaceMode.catalog,
                label: 'Catalog',
              ),
              SegmentOption<RegisterWorkspaceMode>(
                value: RegisterWorkspaceMode.keypad,
                label: 'Keypad',
              ),
            ],
            onChanged: widget.onModeChanged,
          ),
        ],
        const SizedBox(height: Spacing.sm),
        if (widget.mode == RegisterWorkspaceMode.keypad)
          Expanded(
            child:
                widget.keypadChild ??
                const Center(
                  child: Text(
                    'Custom Amount Keypad',
                    key: ValueKey<String>('pos-keypad-slot'),
                    style: PosTypography.titleMd,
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
                    if (state.categories.isNotEmpty) ...<Widget>[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            PosFilterChip(
                              key: const ValueKey<String>('pos-category-all'),
                              label: 'All Items',
                              selected: state.selectedCategoryId == null,
                              onSelected: (_) =>
                                  catalogBloc.add(const CatalogCategorySelected(null)),
                            ),
                            for (final category in state.categories) ...<Widget>[
                              const SizedBox(width: Spacing.xs),
                              PosFilterChip(
                                key: ValueKey<String>('pos-category-${category.id}'),
                                label: category.name,
                                selected: state.selectedCategoryId == category.id,
                                onSelected: (_) =>
                                    catalogBloc.add(CatalogCategorySelected(category.id)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                    ],
                    Expanded(
                      child: state.filteredItems.isEmpty
                          ? EmptyState(
                              icon: LucideIcons.searchX,
                              title: state.searchQuery.trim().isNotEmpty
                                  ? 'No matching items found'
                                  : 'No catalog items available',
                              message: state.searchQuery.trim().isNotEmpty
                                  ? 'Try another name or SKU, or clear the search filter.'
                                  : 'Check catalog synchronization in System Diagnostics.',
                              action: state.searchQuery.trim().isNotEmpty
                                  ? SecondaryButton(
                                      key: const ValueKey<String>('pos-clear-search-btn'),
                                      label: 'Clear Search',
                                      onPressed: () => _clearSearch(catalogBloc),
                                    )
                                  : null,
                            )
                          : GridView.builder(
                              key: const ValueKey<String>('pos-catalog-grid'),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isTablet ? 3 : 2,
                                mainAxisSpacing: Spacing.md,
                                crossAxisSpacing: Spacing.md,
                                mainAxisExtent: 236,
                              ),
                              itemCount: state.filteredItems.length,
                              itemBuilder: (context, index) {
                                final item = state.filteredItems[index];
                                return ProductTile(
                                  key: ValueKey<String>('pos-product-tile-${item.sku}'),
                                  item: item,
                                  inventoryTrackingEnabled: widget.inventoryTrackingEnabled,
                                  inCartQuantity: widget.cartQuantitiesBySku[item.sku] ?? 0,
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

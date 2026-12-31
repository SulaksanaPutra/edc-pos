import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_search_field.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_segmented_control.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/register/application/register_workspace_mode.dart';
import 'package:pos/features/register/capabilities/product_card_capability.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_state.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/features/register/presentation/widgets/register_workspace_tab_item.dart';

class CatalogWorkspace extends StatefulWidget {
  const CatalogWorkspace({
    required this.mode,
    required this.onModeChanged,
    required this.onProductSelected,
    super.key,
    this.onScanBarcode,
    this.headerActionWidgets = const <Widget>[],
    this.extraWorkspaceTabs,
    this.canUseCustomKeypad = true,
    this.searchHint,
    this.cartQuantitiesBySku = const <String, int>{},
    this.keypadChild,
    this.catalogCard,
  });

  final RegisterWorkspaceMode mode;
  final ValueChanged<RegisterWorkspaceMode> onModeChanged;
  final ValueChanged<CatalogItem> onProductSelected;
  final VoidCallback? onScanBarcode;
  final List<Widget> headerActionWidgets;
  final List<RegisterWorkspaceTabItem>? extraWorkspaceTabs;
  final bool canUseCustomKeypad;
  final String? searchHint;
  final Map<String, int> cartQuantitiesBySku;
  final Widget? keypadChild;
  final CatalogCardCapability? catalogCard;

  @override
  State<CatalogWorkspace> createState() => _PosCatalogWorkspaceState();
}

class _PosCatalogWorkspaceState extends State<CatalogWorkspace> {
  static const String _catalogTabId = '__catalog__';

  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _selectedTabIdNotifier = ValueNotifier<String>(_catalogTabId);

  @override
  void dispose() {
    _searchController.dispose();
    _selectedTabIdNotifier.dispose();
    super.dispose();
  }

  void _clearSearch(CatalogBloc bloc) {
    _searchController.clear();
    bloc.add(const CatalogSearchChanged(''));
  }

  RegisterWorkspaceTabItem? _findActiveTab(
    List<RegisterWorkspaceTabItem>? extraTabs,
    String selectedId,
  ) {
    if (extraTabs == null) {
      return null;
    }
    for (final tab in extraTabs) {
      if (tab.id == selectedId) {
        return tab;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
    final copy = context.posCopy;
    final catalogBloc = context.read<CatalogBloc>();
    final extraTabs = widget.extraWorkspaceTabs;
    final showTabSwitcher = extraTabs != null ? extraTabs.isNotEmpty : widget.canUseCustomKeypad;

    return ValueListenableBuilder<String>(
      valueListenable: _selectedTabIdNotifier,
      builder: (context, selectedTabId, _) {
        final activeExtraTab = _findActiveTab(extraTabs, selectedTabId);
        final activeTabId = activeExtraTab?.id ?? _catalogTabId;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: PosSearchField(
                    key: const ValueKey<String>('pos-catalog-search'),
                    controller: _searchController,
                    hintText: widget.searchHint,
                    onChanged: (value) => catalogBloc.add(CatalogSearchChanged(value)),
                    onClear: () => _clearSearch(catalogBloc),
                    onScanTap: widget.onScanBarcode,
                  ),
                ),
                for (final action in widget.headerActionWidgets) ...<Widget>[
                  SizedBox(width: Spacing.sm),
                  action,
                ],
                if (isTablet && showTabSwitcher) ...<Widget>[
                  SizedBox(width: Spacing.md),
                  SizedBox(
                    width: 240,
                    child: _TabSwitcher(
                      copy: copy,
                      extraTabs: extraTabs,
                      activeTabId: activeTabId,
                      catalogTabId: _catalogTabId,
                      mode: widget.mode,
                      onModeChanged: widget.onModeChanged,
                      onTabSelected: (next) => _selectedTabIdNotifier.value = next,
                    ),
                  ),
                ],
              ],
            ),
            if (!isTablet && showTabSwitcher) ...<Widget>[
              SizedBox(height: Spacing.sm),
              _TabSwitcher(
                copy: copy,
                extraTabs: extraTabs,
                activeTabId: activeTabId,
                catalogTabId: _catalogTabId,
                mode: widget.mode,
                onModeChanged: widget.onModeChanged,
                onTabSelected: (next) => _selectedTabIdNotifier.value = next,
              ),
            ],
            SizedBox(height: Spacing.sm),
            if (activeExtraTab != null)
              Expanded(child: activeExtraTab.child)
            else if (extraTabs == null && widget.mode == RegisterWorkspaceMode.keypad)
              Expanded(
                child:
                    widget.keypadChild ??
                    Center(
                      child: Text(
                        context.strings.register.customKeypadTitle,
                        key: const ValueKey<String>('pos-keypad-slot'),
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
                                  label: copy.allCategoriesLabel,
                                  selected: state.selectedCategoryId == null,
                                  onSelected: (_) =>
                                      catalogBloc.add(const CatalogCategorySelected(null)),
                                ),
                                for (final category in state.categories) ...<Widget>[
                                  SizedBox(width: Spacing.xs),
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
                          SizedBox(height: Spacing.md),
                        ],
                        Expanded(
                          child: state.filteredItems.isEmpty
                              ? PosEmptyState(
                                  icon: LucideIcons.searchX,
                                  title: state.searchQuery.trim().isNotEmpty
                                      ? context.strings.register.noMatchTitle
                                      : context.strings.register.noCatalogTitle,
                                  message: state.searchQuery.trim().isNotEmpty
                                      ? context.strings.register.noMatchMessage
                                      : context.strings.register.noCatalogMessage,
                                  action: state.searchQuery.trim().isNotEmpty
                                      ? PosSecondaryButton(
                                          key: const ValueKey<String>('pos-clear-search-btn'),
                                          label: context.strings.register.clearSearch,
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
                                      inCartQuantity: widget.cartQuantitiesBySku[item.sku] ?? 0,
                                      onTap: widget.onProductSelected,
                                      card: widget.catalogCard ?? const ProductCardCapability(),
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
      },
    );
  }
}

class _TabSwitcher extends StatelessWidget {
  const _TabSwitcher({
    required this.copy,
    required this.extraTabs,
    required this.activeTabId,
    required this.catalogTabId,
    required this.mode,
    required this.onModeChanged,
    required this.onTabSelected,
  });

  final PosCopy copy;
  final List<RegisterWorkspaceTabItem>? extraTabs;
  final String activeTabId;
  final String catalogTabId;
  final RegisterWorkspaceMode mode;
  final ValueChanged<RegisterWorkspaceMode> onModeChanged;
  final ValueChanged<String> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final extraTabs = this.extraTabs;
    if (extraTabs != null) {
      return PosSegmentedControl<String>(
        key: const ValueKey<String>('pos-workspace-mode-switch'),
        selectedValue: activeTabId,
        size: SegmentedSize.cashier,
        options: <SegmentOption<String>>[
          SegmentOption<String>(value: catalogTabId, label: copy.catalogTabLabel),
          for (final tab in extraTabs) SegmentOption<String>(value: tab.id, label: tab.label),
        ],
        onChanged: onTabSelected,
      );
    }

    return PosSegmentedControl<RegisterWorkspaceMode>(
      key: const ValueKey<String>('pos-workspace-mode-switch'),
      selectedValue: mode,
      size: SegmentedSize.cashier,
      options: <SegmentOption<RegisterWorkspaceMode>>[
        SegmentOption<RegisterWorkspaceMode>(
          value: RegisterWorkspaceMode.catalog,
          label: copy.catalogTabLabel,
        ),
        SegmentOption<RegisterWorkspaceMode>(
          value: RegisterWorkspaceMode.keypad,
          label: copy.keypadTabLabel,
        ),
      ],
      onChanged: onModeChanged,
    );
  }
}

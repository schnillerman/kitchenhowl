import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/enums/shoppinglist_sorting.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/home_page/sliver_category_item_grid_list.dart';

class SliverShopinglistItemView extends StatelessWidget {
  final ShoppingList? shoppingList;
  final List<Category> categories;
  final void Function()? onRefresh;
  final Nullable<void Function(ShoppinglistItem)>? onPressed;
  final Nullable<void Function(ItemWithDescription)>? onRecentPressed;

  /// Shows a category again that this list hides but still has items in
  final void Function(Category)? onShowCategory;
  final ShoppinglistSorting sorting;
  final bool isLoading;
  final List<ShoppinglistItem> selectedListItems;
  final ShoppingListStyle shoppingListStyle;

  /// Shared lists whose items are shown among the items of [shoppingList],
  /// outlined to set them apart
  final List<ShoppingList> sharedLists;

  /// Called for an item of one of the [sharedLists]
  final void Function(ShoppingList shared, ShoppinglistItem item)?
      onSharedPressed;

  /// Whether an item of a shared list is marked to be checked off
  final bool Function(ShoppingList shared, ShoppinglistItem item)?
      isSharedItemSelected;

  const SliverShopinglistItemView({
    super.key,
    this.shoppingList,
    required this.categories,
    this.onRefresh,
    this.onPressed,
    this.onRecentPressed,
    this.onShowCategory,
    required this.sorting,
    required this.isLoading,
    required this.selectedListItems,
    this.shoppingListStyle = const ShoppingListStyle(),
    this.sharedLists = const [],
    this.onSharedPressed,
    this.isSharedItemSelected,
  });

  /// Whether an item is shown as not yet checked off
  static bool _shownSelected(bool marked) =>
      App.settings.shoppingListTapToRemove &&
          !App.settings.shoppingListListView ||
      !App.settings.shoppingListTapToRemove &&
          App.settings.shoppingListListView ^ !marked;

  @override
  Widget build(BuildContext context) {
    final sortedCategories =
        shoppingList?.sortCategories(categories) ?? categories;
    // categories offered for items of this list, e.g. on the item page
    final offeredCategories =
        shoppingList?.offeredCategories(sortedCategories) ?? sortedCategories;
    // Recent items are shown as they are added again: without their last
    // description, unless it is kept
    final recentItems = (shoppingList?.offeredRecentItems ??
            const <ItemWithDescription>[])
        .map((e) => App.settings.recentItemsKeepDescription
            ? e
            : e.copyWith(description: ''))
        .toList();
    // The shared list of each shown shared entry. By identity: an entry can
    // equal one of the shown list.
    final sharedListOf = Map<ShoppinglistItem, ShoppingList>.identity();
    if (shoppingList != null) {
      for (final shared in sharedLists) {
        for (final item in shoppingList!.offeredSharedItems(shared)) {
          sharedListOf[item] = shared;
        }
      }
    }
    final allItems = [...?shoppingList?.items, ...sharedListOf.keys];
    if (sharedListOf.isNotEmpty) {
      ShoppinglistSorting.sortShoppinglistItems(allItems, sorting);
    }

    bool isSelected(ShoppinglistItem item) {
      final shared = sharedListOf[item];

      return _shownSelected(shared == null
          ? selectedListItems.contains(item)
          : isSharedItemSelected?.call(shared, item) ?? false);
    }

    final Nullable<void Function(ShoppinglistItem)>? onItemPressed =
        sharedListOf.isEmpty
            ? onPressed
            : Nullable((item) {
                final shared = sharedListOf[item];
                if (shared == null) {
                  onPressed?.value?.call(item);
                } else {
                  onSharedPressed?.call(shared, item);
                }
              });

    dynamic main;
    if (sorting != ShoppinglistSorting.category ||
        isLoading && (shoppingList?.items.isEmpty ?? false)) {
      main = SliverItemGridList<ShoppinglistItem>(
        items: allItems,
        categories: offeredCategories,
        shoppingList: shoppingList,
        sharedListOf: (item) => sharedListOf[item],
        selected: isSelected,
        isLoading: isLoading,
        onRefresh: onRefresh,
        onPressed: onItemPressed,
        shoppingListStyle: shoppingListStyle,
      );
    } else {
      List<Widget> grids = [];
      // add items from categories
      for (int i = 0; i < sortedCategories.length + 1; i++) {
        Category? category =
            i < sortedCategories.length ? sortedCategories[i] : null;
        final List<ShoppinglistItem> items =
            allItems.where((e) => e.category == category).toList();
        if (items.isEmpty) continue;

        grids.add(SliverCategoryItemGridList<ShoppinglistItem>(
          name: category?.name ?? AppLocalizations.of(context)!.uncategorized,
          // a hidden category is still shown while the list has items in it
          titleTrailing: category != null &&
                  onShowCategory != null &&
                  (shoppingList?.hidesCategory(category) ?? false)
              ? TextButton.icon(
                  icon: const Icon(Icons.visibility_rounded),
                  label: Text(AppLocalizations.of(context)!.categoryShowInList),
                  onPressed: () => onShowCategory!(category),
                )
              : null,
          items: items,
          categories: offeredCategories,
          shoppingList: shoppingList,
          sharedListOf: (item) => sharedListOf[item],
          selected: isSelected,
          isLoading: isLoading,
          onRefresh: onRefresh,
          onPressed: onItemPressed,
          shoppingListStyle: shoppingListStyle,
        ));
      }
      main = grids;
    }
    return SliverMainAxisGroup(slivers: [
      if (main is List) ...main,
      if (main is! List) main,
      if ((recentItems.isNotEmpty && (App.settings.recentItemsCount > 0)) ||
          isLoading)
        SliverCategoryItemGridList<ItemWithDescription>(
          name: '${AppLocalizations.of(context)!.itemsRecent}:',
          items: recentItems.take(App.settings.recentItemsCount).toList(),
          onPressed: onRecentPressed,
          categories: offeredCategories,
          shoppingList: shoppingList,
          onRefresh: onRefresh,
          isLoading: isLoading,
          shoppingListStyle: shoppingListStyle,
          splitByCategories: App.settings.recentItemsCategorize &&
              !(sorting != ShoppinglistSorting.category ||
                  isLoading && (shoppingList?.items.isEmpty ?? false)),
        ),
    ]);
  }
}

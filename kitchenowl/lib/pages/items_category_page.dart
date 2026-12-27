import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/helpers/category_move.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/home_page/sliver_category_item_grid_list.dart';

/// Multi selection of [items] to change the category of all of them at once
/// or, with [onMoveToList], to move them to another shopping list
class ItemsCategoryPage<T extends Item> extends StatefulWidget {
  final List<T> items;
  final List<Category> categories;
  final ShoppingListStyle shoppingListStyle;

  /// Changing the category needs the server
  final bool canChangeCategory;

  /// The shopping lists the selected items can be moved to
  final List<ShoppingList> moveTargets;

  /// Moves the selected items to a list of [moveTargets]
  final Future<bool> Function(List<T> items, ShoppingList target)?
      onMoveToList;

  const ItemsCategoryPage({
    super.key,
    required this.items,
    required this.categories,
    this.shoppingListStyle = const ShoppingListStyle(allRaised: true),
    this.canChangeCategory = true,
    this.moveTargets = const [],
    this.onMoveToList,
  });

  @override
  State<ItemsCategoryPage<T>> createState() => _ItemsCategoryPageState<T>();
}

class _ItemsCategoryPageState<T extends Item>
    extends State<ItemsCategoryPage<T>> {
  late List<T> _items = widget.items.where((e) => e.id != null).toList();
  final Set<int> _selected = {};
  bool _moving = false;

  void _toggle(T item) {
    if (_moving) return;
    setState(() {
      if (!_selected.remove(item.id)) _selected.add(item.id!);
    });
  }

  bool get _canMove =>
      widget.onMoveToList != null && widget.moveTargets.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final allSelected = _selected.length == _items.length;
    final changeCategoryButton = FilledButton.icon(
      icon: const Icon(Icons.category_rounded),
      label: Text(AppLocalizations.of(context)!.changeCategory),
      onPressed: _selected.isEmpty || _moving || !widget.canChangeCategory
          ? null
          : _changeCategory,
    );

    return PopScope(
      canPop: !_moving,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              title: Text(
                AppLocalizations.of(context)!.itemsSelected(_selected.length),
              ),
              actions: [
                IconButton(
                  icon: Icon(allSelected
                      ? Icons.deselect_rounded
                      : Icons.select_all_rounded),
                  tooltip: allSelected
                      ? AppLocalizations.of(context)!.deselectAll
                      : AppLocalizations.of(context)!.selectAll,
                  onPressed: _moving
                      ? null
                      : () => setState(() {
                            if (allSelected) {
                              _selected.clear();
                            } else {
                              _selected.addAll(_items.map((e) => e.id!));
                            }
                          }),
                ),
              ],
              bottom: _moving
                  ? const PreferredSize(
                      preferredSize: Size.fromHeight(4),
                      child: LinearProgressIndicator(),
                    )
                  : null,
            ),
            for (final (category, items)
                in groupItemsByCategory(_items, widget.categories))
              SliverCategoryItemGridList<T>(
                key: ValueKey(category?.id),
                name: category?.name ??
                    AppLocalizations.of(context)!.uncategorized,
                items: items,
                selected: (item) => _selected.contains(item.id),
                onPressed: Nullable(_toggle),
                // no item page while selecting
                onLongPressed: Nullable<void Function(T)>(null),
                shoppingListStyle: widget.shoppingListStyle,
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: !_canMove
                ? changeCategoryButton
                : Row(
                    children: [
                      Expanded(child: changeCategoryButton),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.drive_file_move_rounded),
                          label: Text(
                            AppLocalizations.of(context)!.moveToShoppingList,
                          ),
                          onPressed: _selected.isEmpty || _moving
                              ? null
                              : _moveToList,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Future<Nullable<Category>?> _askForCategory() => showDialog(
        context: context,
        builder: (context) => KitchenOwlAlertDialog(
          title: Text(AppLocalizations.of(context)!.changeCategory),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final category in [...widget.categories, null])
                ListTile(
                  title: Text(category?.name ??
                      AppLocalizations.of(context)!.uncategorized),
                  onTap: () => Navigator.of(context).pop(Nullable(category)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
          ],
        ),
      );

  Future<void> _changeCategory() async {
    final choice = await _askForCategory();
    if (choice == null || !mounted) return;
    final category = choice.value;
    final selected = _items.where((e) => _selected.contains(e.id)).toList();
    final confirmed = await askForConfirmation(
      context: context,
      title: Text(AppLocalizations.of(context)!.changeCategory),
      content: Text(AppLocalizations.of(context)!.itemsMoveConfirmation(
        selected.length,
        category?.name ?? AppLocalizations.of(context)!.uncategorized,
      )),
      confirmText: AppLocalizations.of(context)!.changeCategory,
      confirmBackgroundColor: null,
      confirmForegroundColor: null,
    );
    if (!confirmed || !mounted) return;

    setState(() => _moving = true);
    final result = await moveItemsToCategory(selected, category);
    if (!mounted) return;

    if (result.failed.isEmpty) {
      showSnackbar(
        context: context,
        width: null,
        content: Text(
          AppLocalizations.of(context)!.itemsMoved(result.moved.length),
        ),
      );
      setState(() => _moving = false);
      // PopScope reads canPop from the last build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });

      return;
    }

    // Stay on the page with the failed items selected, to try again
    final movedIds = result.moved.map((e) => e.id).toSet();
    setState(() {
      _moving = false;
      _items = [
        for (final item in _items)
          movedIds.contains(item.id)
              ? item.copyWith(category: Nullable(category)) as T
              : item,
      ];
      _selected
        ..clear()
        ..addAll(result.failed.map((e) => e.id!));
    });
    showSnackbar(
      context: context,
      width: null,
      duration: const Duration(seconds: 4),
      content: Text(
        AppLocalizations.of(context)!.itemsNotMoved(result.failed.length),
      ),
    );
  }

  Future<ShoppingList?> _askForShoppingList() => showDialog(
        context: context,
        builder: (context) => KitchenOwlAlertDialog(
          title: Text(AppLocalizations.of(context)!.moveToShoppingList),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final shoppingList in widget.moveTargets)
                ListTile(
                  title: Text(shoppingList.name),
                  onTap: () => Navigator.of(context).pop(shoppingList),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
          ],
        ),
      );

  Future<void> _moveToList() async {
    final target = await _askForShoppingList();
    if (target == null || !mounted) return;
    final selected = _items.where((e) => _selected.contains(e.id)).toList();
    final confirmed = await askForConfirmation(
      context: context,
      title: Text(AppLocalizations.of(context)!.moveToShoppingList),
      content: Text(AppLocalizations.of(context)!
          .itemsMoveToListConfirmation(selected.length, target.name)),
      confirmText: AppLocalizations.of(context)!.moveToShoppingList,
      confirmBackgroundColor: null,
      confirmForegroundColor: null,
    );
    if (!confirmed || !mounted) return;

    setState(() => _moving = true);
    final moved = await widget.onMoveToList!(selected, target);
    if (!mounted) return;
    setState(() => _moving = false);
    if (!moved) {
      showSnackbar(
        context: context,
        width: null,
        duration: const Duration(seconds: 4),
        content: Text(
          AppLocalizations.of(context)!.itemsNotMoved(selected.length),
        ),
      );

      return;
    }

    showSnackbar(
      context: context,
      width: null,
      content: Text(AppLocalizations.of(context)!.itemsMoved(selected.length)),
    );
    // PopScope reads canPop from the last build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }
}

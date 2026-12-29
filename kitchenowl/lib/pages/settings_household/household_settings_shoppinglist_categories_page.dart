import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';
import 'package:kitchenowl/helpers/category_visibility_groups.dart';
import 'package:kitchenowl/helpers/item_name.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/dismissible_card.dart';
import 'package:reorderables/reorderables.dart';
import 'package:sliver_tools/sliver_tools.dart';

enum _CategoryAction {
  rename,
  delete;
}

/// Order and visibility of the categories within one shopping list. The
/// categories themselves belong to the household: adding one adds it to
/// every list, renaming or deleting one changes every list.
class HouseholdSettingsShoppinglistCategoriesPage extends StatefulWidget {
  final int shoppingListId;

  const HouseholdSettingsShoppinglistCategoriesPage({
    super.key,
    required this.shoppingListId,
  });

  @override
  State<HouseholdSettingsShoppinglistCategoriesPage> createState() =>
      _HouseholdSettingsShoppinglistCategoriesPageState();
}

class _HouseholdSettingsShoppinglistCategoriesPageState
    extends State<HouseholdSettingsShoppinglistCategoriesPage> {
  /// Only changes what is shown, the stored order stays the manual one
  bool _alphabetical = false;

  /// The newest state of [shoppingList] in the cubit. A callback holds the
  /// list of the last build, which is older if the cubit changed since (a
  /// reload, a save in progress); a set built from it would overwrite the
  /// newer one on the server.
  ShoppingList _latest(BuildContext context, ShoppingList shoppingList) =>
      BlocProvider.of<HouseholdUpdateCubit>(context)
          .state
          .shoppingLists
          .firstWhereOrNull((e) => e.id == shoppingList.id) ??
      shoppingList;

  Future<void> _save(
    BuildContext context,
    ShoppingList shoppingList, {
    List<int>? categoryOrdering,
    List<int>? hiddenCategories,
  }) async {
    final ok = await BlocProvider.of<HouseholdUpdateCubit>(context)
        .updateShoppingList(
      _latest(context, shoppingList).copyWith(
        categoryOrdering: categoryOrdering,
        hiddenCategories: hiddenCategories,
      ),
      updateCategoryOrdering: categoryOrdering != null,
      updateHiddenCategories: hiddenCategories != null,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.error)),
      );
    }
  }

  /// Whether the server has the Omni list and its single hide command, which
  /// removes the items of a hidden category
  static bool get _omni {
    final serverInfo = App.serverInfo;

    return serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistOmni;
  }

  Future<void> _setVisible(
    BuildContext context,
    ShoppingList shoppingList,
    Category category,
    bool visible,
  ) async {
    if (_omni) {
      final latest = _latest(context, shoppingList);
      final count = latest.itemCountOf(category);
      if (!visible &&
          count > 0 &&
          !await askForConfirmation(
            context: context,
            title: Text(AppLocalizations.of(context)!.shoppingListCategoryHide),
            content: Text(AppLocalizations.of(context)!
                .shoppingListCategoryHideConfirmation(category.name, count)),
            confirmText: AppLocalizations.of(context)!.remove,
          )) {
        return;
      }
      if (!context.mounted) return;
      final ok =
          await BlocProvider.of<HouseholdUpdateCubit>(context).setCategoryHidden(
        _latest(context, shoppingList),
        category,
        !visible,
      );
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.error)),
        );
      }

      return;
    }

    final hidden = _latest(context, shoppingList)
        .hiddenCategories
        .whereNot((id) => id == category.id)
        .toList();
    if (!visible && category.id != null) hidden.add(category.id!);
    _save(context, shoppingList, hiddenCategories: hidden);
  }

  Future<void> _addCategory(
    BuildContext context,
    ShoppingList shoppingList,
    List<Category> categories,
  ) async {
    final cubit = BlocProvider.of<HouseholdUpdateCubit>(context);
    final name = (await showDialog<String>(
      context: context,
      builder: (context) => TextDialog(
        title: AppLocalizations.of(context)!.addCategory,
        description: AppLocalizations.of(context)!.categoryAddAllLists,
        doneText: AppLocalizations.of(context)!.add,
        hintText: AppLocalizations.of(context)!.name,
        isInputValid: (s) => s.trim().isNotEmpty,
      ),
    ))
        ?.trim();
    if (name == null || name.isEmpty || !context.mounted) return;

    // the same name (ignoring case) reuses the category instead of a second one
    final existing = categories.firstWhereOrNull(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
    );
    if (existing == null) {
      if (!await cubit.addCategory(name) && context.mounted) {
        showSnackbar(
          context: context,
          content: Text(AppLocalizations.of(context)!.error),
        );
      }
    } else if (shoppingList.hidesCategory(existing)) {
      _setVisible(context, shoppingList, existing, true);
    } else {
      showSnackbar(
        context: context,
        width: null,
        content: Text(
          AppLocalizations.of(context)!.categoryExists(existing.name),
        ),
      );
    }
  }

  Future<void> _handleAction(
    BuildContext context,
    Category category,
    _CategoryAction? action,
  ) async {
    final cubit = BlocProvider.of<HouseholdUpdateCubit>(context);
    switch (action) {
      case null:
        return;
      case _CategoryAction.rename:
        final name = (await showDialog<String>(
          context: context,
          builder: (context) => TextDialog(
            title: AppLocalizations.of(context)!.categoryEdit,
            description: AppLocalizations.of(context)!.categoryRenameAllLists,
            doneText: AppLocalizations.of(context)!.rename,
            hintText: AppLocalizations.of(context)!.name,
            initialText: category.name,
            isInputValid: (s) =>
                s.trim().isNotEmpty && s.trim() != category.name,
          ),
        ))
            ?.trim();
        if (name != null && name.isNotEmpty) {
          await cubit.updateCategory(category.copyWith(name: name));
        }
        break;
      case _CategoryAction.delete:
        if (await askForConfirmation(
          context: context,
          title: Text(AppLocalizations.of(context)!.categoryDelete),
          content: Text(
            AppLocalizations.of(context)!
                .categoryDeleteAllListsConfirmation(category.name),
          ),
        )) {
          await cubit.deleteCategory(category);
        }
        break;
    }
  }

  Future<_CategoryAction?> _askForAction(
    BuildContext context,
    Category category,
  ) =>
      showKitchenOwlBottomSheet<_CategoryAction>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    category.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Text(
                    AppLocalizations.of(context)!.categoryChangesAllLists,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const Divider(),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.edit_rounded),
                      label: Text(AppLocalizations.of(context)!.rename),
                      onPressed: () =>
                          Navigator.of(context).pop(_CategoryAction.rename),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.delete_rounded),
                      label: Text(AppLocalizations.of(context)!.delete),
                      onPressed: () =>
                          Navigator.of(context).pop(_CategoryAction.delete),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final serverInfo = App.serverInfo;
    final categoryVisibility = serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistCategoryVisibility;

    return BlocBuilder<HouseholdUpdateCubit, HouseholdUpdateState>(
      builder: (context, state) {
        final shoppingList = state.shoppingLists
            .firstWhereOrNull((e) => e.id == widget.shoppingListId);
        final ordered =
            shoppingList?.sortCategories(state.categories) ?? const <Category>[];
        // shown categories first, hidden ones below, each group in the
        // order of the view
        final categories = shownCategoriesFirst(
          _alphabetical
              ? (List<Category>.of(ordered)
                ..sort((a, b) => compareItemNames(a.name, b.name)))
              : ordered,
          (e) => shoppingList?.hidesCategory(e) ?? false,
        );

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context)!
                        .shoppingListCategoryOrder),
                    if (shoppingList != null)
                      Text(
                        shoppingList.name,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                actions: [
                  if (shoppingList != null)
                    IconButton(
                      icon: const Icon(Icons.sort_by_alpha_rounded),
                      isSelected: _alphabetical,
                      tooltip: _alphabetical
                          ? AppLocalizations.of(context)!
                              .categoriesShowManualOrder
                          : AppLocalizations.of(context)!
                              .categoriesShowAlphabetically,
                      onPressed: () =>
                          setState(() => _alphabetical = !_alphabetical),
                    ),
                  if (shoppingList != null && !App.isOffline)
                    IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: AppLocalizations.of(context)!.addCategory,
                      onPressed: () =>
                          _addCategory(context, shoppingList, state.categories),
                    ),
                  if (shoppingList != null &&
                      shoppingList.categoryOrdering.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.restore_rounded),
                      tooltip: AppLocalizations.of(context)!.reset,
                      onPressed: () => _save(
                        context,
                        shoppingList,
                        categoryOrdering: const [],
                      ),
                    ),
                ],
              ),
              // opened from a shopping list, the household is still loading
              if (shoppingList == null && state is LoadingHouseholdUpdateState)
                const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (shoppingList != null && categoryVisibility)
                SliverCrossAxisConstrained(
                  maxCrossAxisExtent: 600,
                  child: SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        _omni
                            ? AppLocalizations.of(context)!
                                .shoppingListCategoryVisibilityHintOmni
                            : AppLocalizations.of(context)!
                                .shoppingListCategoryVisibilityHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
              if (shoppingList != null)
                SliverCrossAxisConstrained(
                  maxCrossAxisExtent: 600,
                  child: _buildCategories(
                    shoppingList,
                    ordered,
                    categories,
                    categoryVisibility,
                  ),
                ),
              if (shoppingList != null && categoryVisibility && _omni)
                SliverCrossAxisConstrained(
                  maxCrossAxisExtent: 600,
                  child: SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Text(
                        AppLocalizations.of(context)!
                            .shoppingListCategoryHideHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
              const SliverBottomInset(),
            ],
          ),
        );
      },
    );
  }

  /// [categories] is the shown order of [ordered], the stored one
  Widget _buildCategories(
    ShoppingList shoppingList,
    List<Category> ordered,
    List<Category> categories,
    bool categoryVisibility,
  ) {
    Widget buildCategory(BuildContext context, int i) {
      final category = categories[i];
      final visible = !shoppingList.hidesCategory(category);

      return DismissibleCard(
        key: ValueKey<int?>(category.id),
        isDismissable: false,
        displayDraggable: !_alphabetical,
        leading: categoryVisibility
            ? Switch(
                value: visible,
                onChanged: (value) => _setVisible(
                  context,
                  shoppingList,
                  category,
                  value,
                ),
              )
            : null,
        title: Text(category.name),
        onTap: App.isOffline
            ? null
            : () async => _handleAction(
                  context,
                  category,
                  await _askForAction(context, category),
                ),
      );
    }

    if (_alphabetical) {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          childCount: categories.length,
          buildCategory,
        ),
      );
    }

    return ReorderableSliverList(
      onReorder: (oldIndex, newIndex) {
        // a category stays in its group, the other group keeps its order
        final ids = moveCategoryInGroup(
          ordered,
          shoppingList.hidesCategory,
          oldIndex,
          newIndex,
        ).map((e) => e.id).nonNulls.toList();
        _save(context, shoppingList, categoryOrdering: ids);
      },
      buildDraggableFeedback: (_, c, w) => ConstrainedBox(
        constraints: c,
        child: w,
      ),
      delegate: ReorderableSliverChildBuilderDelegate(
        childCount: categories.length,
        buildCategory,
      ),
    );
  }
}

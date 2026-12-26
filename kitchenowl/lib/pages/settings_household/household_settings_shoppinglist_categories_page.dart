import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/dismissible_card.dart';
import 'package:reorderables/reorderables.dart';
import 'package:sliver_tools/sliver_tools.dart';

/// Order and visibility of the categories within one shopping list
class HouseholdSettingsShoppinglistCategoriesPage extends StatelessWidget {
  final int shoppingListId;

  const HouseholdSettingsShoppinglistCategoriesPage({
    super.key,
    required this.shoppingListId,
  });

  Future<void> _save(
    BuildContext context,
    ShoppingList shoppingList, {
    List<int>? categoryOrdering,
    List<int>? hiddenCategories,
  }) async {
    final ok = await BlocProvider.of<HouseholdUpdateCubit>(context)
        .updateShoppingList(
      shoppingList.copyWith(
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

  void _setVisible(
    BuildContext context,
    ShoppingList shoppingList,
    Category category,
    bool visible,
  ) {
    final hidden = shoppingList.hiddenCategories
        .whereNot((id) => id == category.id)
        .toList();
    if (!visible && category.id != null) hidden.add(category.id!);
    _save(context, shoppingList, hiddenCategories: hidden);
  }

  @override
  Widget build(BuildContext context) {
    final serverInfo = App.serverInfo;
    final categoryVisibility = serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistCategoryVisibility;

    return BlocBuilder<HouseholdUpdateCubit, HouseholdUpdateState>(
      builder: (context, state) {
        final shoppingList =
            state.shoppingLists.firstWhereOrNull((e) => e.id == shoppingListId);
        final categories =
            shoppingList?.sortCategories(state.categories) ?? const [];

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.shoppingListCategoryOrder,
                    ),
                    if (shoppingList != null)
                      Text(
                        shoppingList.name,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                actions: [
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
              if (shoppingList != null && categoryVisibility)
                SliverCrossAxisConstrained(
                  maxCrossAxisExtent: 600,
                  child: SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        AppLocalizations.of(context)!
                            .shoppingListCategoryVisibilityHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
              if (shoppingList != null)
                SliverCrossAxisConstrained(
                  maxCrossAxisExtent: 600,
                  child: ReorderableSliverList(
                    onReorder: (oldIndex, newIndex) {
                      final ids =
                          categories.map((e) => e.id).nonNulls.toList();
                      ids.insert(newIndex, ids.removeAt(oldIndex));
                      _save(context, shoppingList, categoryOrdering: ids);
                    },
                    buildDraggableFeedback: (_, c, w) => ConstrainedBox(
                      constraints: c,
                      child: w,
                    ),
                    delegate: ReorderableSliverChildBuilderDelegate(
                      childCount: categories.length,
                      (context, i) {
                        final category = categories[i];
                        final visible = !shoppingList.hidesCategory(category);

                        return DismissibleCard(
                          key: ValueKey<int?>(category.id),
                          isDismissable: false,
                          displayDraggable: true,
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
                          subtitle: visible
                              ? null
                              : Text(
                                  AppLocalizations.of(context)!
                                      .categoryHiddenInList,
                                ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

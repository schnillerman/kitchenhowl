import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/dismissible_card.dart';
import 'package:reorderables/reorderables.dart';
import 'package:sliver_tools/sliver_tools.dart';

/// Order of the categories within one shopping list
class HouseholdSettingsShoppinglistCategoriesPage extends StatelessWidget {
  final int shoppingListId;

  const HouseholdSettingsShoppinglistCategoriesPage({
    super.key,
    required this.shoppingListId,
  });

  Future<void> _save(
    BuildContext context,
    ShoppingList shoppingList,
    List<int> categoryOrdering,
  ) async {
    final ok = await BlocProvider.of<HouseholdUpdateCubit>(context)
        .updateShoppingList(
      shoppingList.copyWith(categoryOrdering: categoryOrdering),
      updateCategoryOrdering: true,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.error)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      onPressed: () => _save(context, shoppingList, const []),
                    ),
                ],
              ),
              if (shoppingList != null)
                SliverCrossAxisConstrained(
                  maxCrossAxisExtent: 600,
                  child: ReorderableSliverList(
                    onReorder: (oldIndex, newIndex) {
                      final ids =
                          categories.map((e) => e.id).nonNulls.toList();
                      ids.insert(newIndex, ids.removeAt(oldIndex));
                      _save(context, shoppingList, ids);
                    },
                    buildDraggableFeedback: (_, c, w) => ConstrainedBox(
                      constraints: c,
                      child: w,
                    ),
                    delegate: ReorderableSliverChildBuilderDelegate(
                      childCount: categories.length,
                      (context, i) => DismissibleCard(
                        key: ValueKey<int?>(categories[i].id),
                        isDismissable: false,
                        displayDraggable: true,
                        title: Text(categories[i].name),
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
}

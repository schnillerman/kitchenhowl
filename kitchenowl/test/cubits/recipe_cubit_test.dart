import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/recipe_cubit.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/recipe.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

import 'local_only_transaction_handler.dart';

const flour = RecipeItem(name: "Flour");
const salt = RecipeItem(name: "Salt");
const recipe = Recipe(
    id: 100,
    name: "foo",
    description: "The desc",
    items: [flour, salt],
    yields: 1);

RecipeCubit createSampleCubit() =>
    RecipeCubit.forTesting(LocalOnlyTransactionHandler(), null, recipe, 1);

void main() {
  test("Item selection works", () {
    final cubit = createSampleCubit();
    final allItems = recipe.mandatoryItems.map((e) => e.name).toSet();

    expect(cubit.state.selectedItems, allItems);

    cubit.itemSelected(flour);
    expect(cubit.state.selectedItems, {salt.name});

    cubit.itemSelected(flour);
    expect(cubit.state.selectedItems, allItems);

    cubit.itemSelected(flour);
    cubit.itemSelected(salt);
    expect(cubit.state.selectedItems, isEmpty);
  });

  test("Changing the category of an ingredient keeps the selection", () {
    const category = Category(id: 1, name: "Baking");
    const eggs = RecipeItem(id: 1, name: "Eggs", description: "2");
    final cubit = RecipeCubit.forTesting(LocalOnlyTransactionHandler(), null,
        const Recipe(id: 101, name: "bar", items: [eggs], yields: 1), 2);
    cubit.itemSelected(eggs);

    cubit.setItemCategory(const Item(id: 1, name: "Eggs", category: category));

    expect(cubit.state.recipe.items.single.category, category);
    expect(cubit.state.recipe.items.single.description, "2");
    expect(cubit.state.dynamicRecipe.items.single.category, category);
    expect(cubit.state.selectedYields, 2);
    expect(cubit.state.selectedItems, isEmpty);
  });

  test("Changing the yield works", () {
    final cubit = createSampleCubit();
    expect(cubit.state.selectedYields, 1);

    cubit.setSelectedYields(4);
    expect(cubit.state.selectedYields, 4);
  });

  test("The target list is the default list with its loaded category order",
      () {
    const stale = ShoppingList(id: 2, name: "Market");
    const loaded = ShoppingList(id: 2, name: "Market", categoryOrdering: [3]);
    const other = ShoppingList(id: 1, name: "Home", categoryOrdering: [1]);

    expect(
      RecipeState(
        recipe: recipe,
        household: const Household(id: 1, defaultShoppingList: stale),
        shoppingLists: const [other, loaded],
      ).targetShoppingList,
      loaded,
    );
    expect(
      RecipeState(
        recipe: recipe,
        household: const Household(id: 1, defaultShoppingList: stale),
      ).targetShoppingList,
      stale,
    );
    expect(
      RecipeState(
        recipe: recipe,
        household: const Household(id: 1),
        shoppingLists: const [other],
      ).targetShoppingList,
      isNull,
    );
    expect(RecipeState(recipe: recipe).targetShoppingList, isNull);
  });
}

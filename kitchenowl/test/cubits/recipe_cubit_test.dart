import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/recipe_cubit.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/recipe.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/transaction.dart';
import 'package:kitchenowl/services/transaction_handler.dart';
import 'package:kitchenowl/services/transactions/shoppinglist.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_only_transaction_handler.dart';

const flour = RecipeItem(name: "Flour");
const salt = RecipeItem(name: "Salt");
const recipe = Recipe(
    id: 100,
    name: "foo",
    description: "The desc",
    items: [flour, salt],
    yields: 1);

/// Records the added ingredients and answers with [success]. Everything else
/// stays pending, so that no refresh replaces the selection during a test.
class AddRecipeItemsTransactionHandler extends TransactionHandler {
  bool success = true;
  final List<List<String>> added = [];

  AddRecipeItemsTransactionHandler() : super.internal();

  @override
  Future<T> runTransaction<T>(Transaction<T> t,
      {bool forceOffline = false, bool saveTransaction = true}) {
    if (t is TransactionShoppingListAddRecipeItems) {
      final add = t as TransactionShoppingListAddRecipeItems;
      added.add(add.items.map((e) => e.name).toList());

      return Future.value(success as T);
    }

    return Completer<T>().future;
  }
}

const parsley = RecipeItem(name: "Parsley", optional: true);

RecipeCubit createAddingCubit(AddRecipeItemsTransactionHandler handler) {
  SharedPreferences.setMockInitialValues({});

  return RecipeCubit.forTesting(
      handler,
      const Household(
          id: 1, defaultShoppingList: ShoppingList(id: 1, name: "Home")),
      const Recipe(
          id: 104, name: "quux", items: [flour, salt, parsley], yields: 1),
      1);
}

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

  test("Adding selects exactly the required ingredients which were not added",
      () async {
    final handler = AddRecipeItemsTransactionHandler();
    final cubit = createAddingCubit(handler);
    cubit.itemSelected(salt);

    await cubit.addItemsToList();
    expect(handler.added.last, [flour.name]);
    expect(cubit.state.selectedItems, {salt.name});

    // the complement again, not everything which was not added yet
    await cubit.addItemsToList();
    expect(handler.added.last, [salt.name]);
    expect(cubit.state.selectedItems, {flour.name});
  });

  test("Adding all ingredients leaves nothing selected", () async {
    final cubit = createAddingCubit(AddRecipeItemsTransactionHandler());
    cubit.itemSelected(parsley);
    expect(cubit.state.selectedItems, {flour.name, salt.name, parsley.name});

    await cubit.addItemsToList();
    expect(cubit.state.selectedItems, isEmpty);
  });

  test("Adding does not select optional ingredients", () async {
    final handler = AddRecipeItemsTransactionHandler();
    final cubit = createAddingCubit(handler);

    // not added: stays unselected
    await cubit.addItemsToList();
    expect(cubit.state.selectedItems, isEmpty);

    // added by hand: not selected again either
    cubit.itemSelected(parsley);
    await cubit.addItemsToList();
    expect(handler.added.last, [parsley.name]);
    expect(cubit.state.selectedItems, {flour.name, salt.name});
  });

  test("A failed add keeps the selection", () async {
    final handler = AddRecipeItemsTransactionHandler()..success = false;
    final cubit = createAddingCubit(handler);
    cubit.itemSelected(salt);

    await cubit.addItemsToList();
    expect(handler.added, hasLength(1));
    expect(cubit.state.selectedItems, {flour.name});
  });

  test("Select all toggles between all and none", () {
    final cubit = createSampleCubit();
    final allItems = {flour.name, salt.name};
    expect(cubit.state.allSelected, isTrue);

    cubit.toggleSelectAll();
    expect(cubit.state.selectedItems, isEmpty);
    expect(cubit.state.allSelected, isFalse);

    cubit.itemSelected(salt);
    cubit.toggleSelectAll();
    expect(cubit.state.selectedItems, allItems);
  });

  test("Select all leaves optional ingredients to the user", () {
    const parsley = RecipeItem(name: "Parsley", optional: true);
    final cubit = RecipeCubit.forTesting(
        LocalOnlyTransactionHandler(),
        null,
        const Recipe(id: 102, name: "baz", items: [flour, parsley], yields: 1),
        1);
    expect(cubit.state.allSelected, isTrue);

    cubit.itemSelected(flour);
    cubit.itemSelected(parsley);
    cubit.toggleSelectAll();
    expect(cubit.state.selectedItems, {flour.name, parsley.name});

    cubit.toggleSelectAll();
    expect(cubit.state.selectedItems, isEmpty);

    cubit.toggleSelectAll();
    expect(cubit.state.selectedItems, {flour.name});
  });

  test("Select all takes the optional ingredients if there are no others", () {
    const parsley = RecipeItem(name: "Parsley", optional: true);
    final cubit = RecipeCubit.forTesting(LocalOnlyTransactionHandler(), null,
        const Recipe(id: 103, name: "qux", items: [parsley], yields: 1), 1);
    expect(cubit.state.allSelected, isFalse);

    cubit.toggleSelectAll();
    expect(cubit.state.selectedItems, {parsley.name});

    cubit.toggleSelectAll();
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

  test("The remembered target list wins while it exists", () {
    const defaultList = ShoppingList(id: 1, name: "Home");
    const market = ShoppingList(id: 2, name: "Market", categoryOrdering: [3]);
    const household = Household(id: 1, defaultShoppingList: defaultList);

    expect(
      RecipeState(
        recipe: recipe,
        household: household,
        shoppingLists: const [defaultList, market],
        targetShoppingListId: 2,
      ).targetShoppingList,
      market,
    );
    // the remembered list was deleted: back to the default list
    expect(
      RecipeState(
        recipe: recipe,
        household: household,
        shoppingLists: const [defaultList],
        targetShoppingListId: 2,
      ).targetShoppingList,
      defaultList,
    );
    // lists not loaded yet: the default list
    expect(
      RecipeState(
        recipe: recipe,
        household: household,
        targetShoppingListId: 2,
      ).targetShoppingList,
      defaultList,
    );
    // no default list: no add button, so no target
    expect(
      RecipeState(
        recipe: recipe,
        household: const Household(id: 1),
        shoppingLists: const [defaultList, market],
        targetShoppingListId: 2,
      ).targetShoppingList,
      isNull,
    );
  });

  test("Changing the selection keeps the remembered target list", () {
    const defaultList = ShoppingList(id: 1, name: "Home");
    const market = ShoppingList(id: 2, name: "Market");
    final state = RecipeState(
      recipe: recipe,
      household: const Household(id: 1, defaultShoppingList: defaultList),
      shoppingLists: const [defaultList, market],
      targetShoppingListId: 2,
    ).copyWith(selectedItems: {});

    expect(state.targetShoppingListId, 2);
    expect(state.targetShoppingList, market);
  });
}

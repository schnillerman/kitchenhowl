import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/helpers/recipe_category_groups.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

const dairy = Category(id: 1, name: "Dairy", ordering: 2);
const vegetables = Category(id: 2, name: "Vegetables", ordering: 1);
const spices = Category(id: 3, name: "Spices", ordering: 2);

const water = RecipeItem(name: "Water");
const milk = RecipeItem(name: "Milk", category: dairy);
const pepper = RecipeItem(name: "Pepper", category: spices);
const onion = RecipeItem(name: "Onion", category: vegetables);
const butter = RecipeItem(name: "Butter", category: dairy);
const ice = RecipeItem(name: "Ice");
const carrot = RecipeItem(name: "Carrot", category: vegetables);

void main() {
  test("Groups are sorted by the category ordering, uncategorized last", () {
    final groups = groupItemsByCategory(
      [water, milk, pepper, onion, butter, ice, carrot],
    );

    expect(groups.map((e) => e.key), [vegetables, dairy, spices, null]);
    expect(groups.map((e) => e.value), [
      [onion, carrot],
      [milk, butter],
      [pepper],
      [water, ice],
    ]);
  });

  test("Categories with the same ordering keep their first appearance", () {
    final groups = groupItemsByCategory([pepper, milk]);

    expect(groups.map((e) => e.key), [spices, dairy]);
  });

  test("No items give no groups", () {
    expect(groupItemsByCategory(const []), isEmpty);
  });

  test("Groups follow the category order of the shopping list", () {
    final groups = groupItemsByCategory(
      [water, milk, pepper, onion],
      shoppingList: const ShoppingList(
        name: "Market",
        categoryOrdering: [3, 1, 2],
      ),
    );

    expect(groups.map((e) => e.key), [spices, dairy, vegetables, null]);
  });

  test("Categories without a position in the list follow in household order",
      () {
    final groups = groupItemsByCategory(
      [milk, pepper, onion],
      shoppingList: const ShoppingList(
        name: "Market",
        categoryOrdering: [99, 3],
      ),
    );

    expect(groups.map((e) => e.key), [spices, vegetables, dairy]);
  });

  test("A list without an own order keeps the household order", () {
    final groups = groupItemsByCategory(
      [milk, onion],
      shoppingList: const ShoppingList(name: "Market"),
    );

    expect(groups.map((e) => e.key), [vegetables, dairy]);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

void main() {
  const bakery = Category(id: 1, name: "Bakery");
  const dairy = Category(id: 2, name: "Dairy");
  const tools = Category(id: 3, name: "Tools");
  const categories = [bakery, dairy, tools];

  // hides Dairy (with an item in the list) and Tools (without)
  const shoppingList = ShoppingList(
    name: "Groceries",
    hiddenCategories: [2, 3],
    items: [ShoppinglistItem(id: 10, name: "Milk", category: dairy)],
    recentItems: [
      ItemWithDescription(id: 11, name: "Bread", category: bakery),
      ItemWithDescription(id: 12, name: "Cheese", category: dairy),
      ItemWithDescription(id: 13, name: "Screws", category: tools),
      ItemWithDescription(id: 14, name: "Batteries"),
    ],
  );

  test("ShoppingList hides no category if the server does not send it", () {
    final list = ShoppingList.fromJson({"id": 1, "name": "A"});

    expect(list.hiddenCategories, isEmpty);
    expect(list.offeredCategories(categories), categories);
  });

  test("ShoppingList keeps the hidden categories when de-/serialized", () {
    final list = ShoppingList.fromJson({
      "id": 1,
      "name": "A",
      "hidden_categories": [3, 1],
    });

    final actual = ShoppingList.fromJson(list.toJsonWithId());

    expect(actual.hiddenCategories, [3, 1]);
    expect(actual, equals(list));
    expect(list.copyWith(name: "B").hiddenCategories, [3, 1]);
  });

  test("Hidden categories are only sent when asked for", () {
    expect(shoppingList.toJson().containsKey("hidden_categories"), isFalse);
  });

  test("Hidden categories with items are still offered", () {
    expect(shoppingList.hidesCategory(dairy), isTrue);
    expect(shoppingList.offersCategory(dairy), isTrue);
    expect(shoppingList.offersCategory(tools), isFalse);
    expect(shoppingList.offersCategory(null), isTrue);
    expect(shoppingList.offeredCategories(categories), [bakery, dairy]);
  });

  test("Recent items of categories that are not offered are left out", () {
    expect(
      shoppingList.offeredRecentItems.map((e) => e.name),
      ["Bread", "Cheese", "Batteries"],
    );
  });

  test("A new category is offered in every list", () {
    const spices = Category(id: 4, name: "Spices");

    expect(
      shoppingList.offeredCategories([...categories, spices]),
      [bakery, dairy, spices],
    );
  });
}

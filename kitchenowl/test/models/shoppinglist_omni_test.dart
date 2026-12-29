import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

void main() {
  const bakery = Category(id: 1, name: "Bakery");
  const drugstore = Category(id: 2, name: "Drugstore");

  const groceries = ShoppingList(
    id: 1,
    name: "Groceries",
    items: [
      ShoppinglistItem(id: 10, name: "Bread", category: bakery),
      ShoppinglistItem(id: 11, name: "Rolls", category: bakery),
      ShoppinglistItem(id: 12, name: "Soap", category: drugstore),
      ShoppinglistItem(id: 13, name: "Batteries"),
    ],
  );
  const omni = ShoppingList(
    id: 2,
    name: "Omni",
    showInAll: true,
    items: [ShoppinglistItem(id: 20, name: "Milk")],
  );

  test("A list is shown if the server does not send the hidden flag", () {
    final list = ShoppingList.fromJson({"id": 2, "name": "Omni"});

    expect(list.hidden, isFalse);
  });

  test("The hidden flag is read and kept in the offline storage", () {
    final list = ShoppingList.fromJson({
      "id": 2,
      "name": "Omni",
      "show_in_all": true,
      "hidden": true,
    });
    expect(list.hidden, isTrue);
    expect(list.isOmni, isTrue);

    final stored = ShoppingList.fromJson(list.toJsonWithId());
    expect(stored.hidden, isTrue);
  });

  test("A hidden Omni list shows its items in no other list", () {
    expect(groceries.sharedListsOf([groceries, omni]), [omni]);
    expect(
      groceries.sharedListsOf([groceries, omni.copyWith(hidden: true)]),
      isEmpty,
    );
  });

  test("The items a hidden category removes are counted per list", () {
    expect(groceries.itemCountOf(bakery), 2);
    expect(groceries.itemCountOf(drugstore), 1);
    expect(groceries.itemCountOf(const Category(id: 3, name: "Tools")), 0);
    expect(omni.itemCountOf(bakery), 0);
  });
}

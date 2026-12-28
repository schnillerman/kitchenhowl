import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

void main() {
  const bakery = Category(id: 1, name: "Bakery");
  const drugstore = Category(id: 2, name: "Drugstore");

  const groceries = ShoppingList(id: 1, name: "Groceries");
  const everywhere = ShoppingList(
    id: 2,
    name: "Everywhere",
    showInAll: true,
    items: [
      ShoppinglistItem(id: 10, name: "Bread", category: bakery),
      ShoppinglistItem(id: 11, name: "Soap", category: drugstore),
      ShoppinglistItem(id: 12, name: "Batteries"),
    ],
  );
  const market = ShoppingList(id: 3, name: "Market");
  const lists = [groceries, everywhere, market];

  test("A list is a normal list if the server does not send the flag", () {
    final list = ShoppingList.fromJson({"id": 1, "name": "A"});

    expect(list.showInAll, isFalse);
    expect(list.sharedListsOf([list]), isEmpty);
  });

  test("The flag is read and kept in the offline storage", () {
    final list = ShoppingList.fromJson({
      "id": 2,
      "name": "Everywhere",
      "show_in_all": true,
    });
    expect(list.showInAll, isTrue);

    final stored = ShoppingList.fromJson(list.toJsonWithId());
    expect(stored.showInAll, isTrue);
    expect(stored, list);
    expect(list.copyWith(showInAll: false).showInAll, isFalse);
    expect(list.copyWith(name: "Anywhere").showInAll, isTrue);
  });

  test("Updates do not send the flag unless asked, for older servers", () {
    expect(everywhere.toJson().containsKey("show_in_all"), isFalse);
    expect(everywhere.toJsonWithLocations().containsKey("show_in_all"), isFalse);
  });

  test("Every other list shows the shared list, the shared list not itself",
      () {
    expect(groceries.sharedListsOf(lists), [everywhere]);
    expect(market.sharedListsOf(lists), [everywhere]);
    expect(everywhere.sharedListsOf(lists), isEmpty);
  });

  test("The default list may be the shared list", () {
    final shared = groceries.copyWith(isDefault: true, showInAll: true);

    expect(market.sharedListsOf([shared, market]), [shared]);
    expect(shared.sharedListsOf([shared, market]), isEmpty);
  });

  test("A list shows the shared items of the categories it offers", () {
    expect(groceries.offeredSharedItems(everywhere), everywhere.items);

    // a bakery hides the drugstore category: soap is not offered there
    final bakeryShop = groceries.copyWith(hiddenCategories: [2]);
    expect(
      bakeryShop.offeredSharedItems(everywhere).map((e) => e.name),
      ["Bread", "Batteries"],
    );
  });

  test("An item which is on both lists is shown once", () {
    final both = groceries.copyWith(items: [everywhere.items.first]);

    expect(
      both.shownSharedItems(everywhere),
      everywhere.items.skip(1).toList(),
    );
    // checking everything off still includes the shared entry
    expect(both.offeredSharedItems(everywhere), everywhere.items);
  });
}

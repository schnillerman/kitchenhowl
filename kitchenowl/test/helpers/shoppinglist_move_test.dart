import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/helpers/shoppinglist_move.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

List<String> describe(ShoppingList list) =>
    list.items.map((e) => "${e.name} ${e.description}".trim()).toList();

void main() {
  const groceries = ShoppingList(
    id: 1,
    name: "Groceries",
    items: [
      ShoppinglistItem(id: 1, name: "Milk", description: "2"),
      ShoppinglistItem(id: 2, name: "Eggs", description: "6"),
      ShoppinglistItem(id: 3, name: "Bread"),
    ],
    recentItems: [ItemWithDescription(id: 1, name: "Milk")],
  );
  const market = ShoppingList(
    id: 2,
    name: "Market",
    items: [ShoppinglistItem(id: 1, name: "Milk", description: "1 organic")],
    recentItems: [ItemWithDescription(id: 2, name: "Eggs")],
  );

  test("descriptions of both entries are kept", () {
    expect(combineDescriptions("1 organic", "2"), "1 organic, 2");
    expect(combineDescriptions("", "2"), "2");
    expect(combineDescriptions("2 ", ""), "2");
    expect(combineDescriptions("", ""), "");
  });

  test("moved items leave the source list and become recent items there", () {
    final moved = moveItemsBetweenLists(
      groceries,
      market,
      [groceries.items[0], groceries.items[1]],
    );

    expect(describe(moved.source), ["Bread"]);
    expect(moved.source.recentItems.map((e) => e.name), ["Milk", "Eggs"]);
  });

  test("an item on the target list keeps its entry and both descriptions",
      () {
    final moved = moveItemsBetweenLists(
      groceries,
      market,
      [groceries.items[0], groceries.items[1]],
    );

    expect(describe(moved.target), ["Milk 1 organic, 2", "Eggs 6"]);
    // Eggs are on the target list now, not a recent item any more
    expect(moved.target.recentItems, isEmpty);
  });

  test("the given lists are not changed", () {
    moveItemsBetweenLists(groceries, market, [groceries.items[0]]);

    expect(describe(groceries), ["Milk 2", "Eggs 6", "Bread"]);
    expect(describe(market), ["Milk 1 organic"]);
  });

  test("an item added by name to the target list is found by its name", () {
    const target = ShoppingList(
      id: 3,
      name: "Bakery",
      items: [ShoppinglistItem(name: "Bread", description: "1")],
    );
    final moved =
        moveItemsBetweenLists(groceries, target, [groceries.items[2]]);

    expect(describe(moved.target), ["Bread 1"]);
  });
}

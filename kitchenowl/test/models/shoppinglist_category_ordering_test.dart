import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

void main() {
  const categories = [
    Category(id: 1, name: "A"),
    Category(id: 2, name: "B"),
    Category(id: 3, name: "C"),
  ];

  List<int?> sorted(List<int> categoryOrdering) =>
      ShoppingList(name: "L", categoryOrdering: categoryOrdering)
          .sortCategories(categories)
          .map((e) => e.id)
          .toList();

  test("ShoppingList has no category order if the server does not send it", () {
    final list = ShoppingList.fromJson({"id": 1, "name": "A"});

    expect(list.categoryOrdering, isEmpty);
  });

  test("ShoppingList keeps the category order when de-/serialized", () {
    final list = ShoppingList.fromJson({
      "id": 1,
      "name": "A",
      "category_ordering": [3, 1],
    });

    final actual = ShoppingList.fromJson(list.toJsonWithId());

    expect(actual.categoryOrdering, [3, 1]);
    expect(actual, equals(list));
    expect(list.copyWith(name: "B").categoryOrdering, [3, 1]);
  });

  test("Categories keep the household order without an own order", () {
    expect(sorted(const []), [1, 2, 3]);
  });

  test("Categories without own position follow in household order", () {
    expect(sorted(const [3]), [3, 1, 2]);
  });

  test("Unknown category ids are ignored", () {
    expect(sorted(const [9, 2]), [2, 1, 3]);
  });
}

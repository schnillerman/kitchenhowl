import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

/// Groups recipe ingredients by their category for the recipe read view.
///
/// Groups are sorted by ascending household category ordering (ties keep the
/// order of first appearance), then by the category order of [shoppingList]
/// if given (see [ShoppingList.sortCategories]); items without a category
/// form the last group with a `null` key. Inside a group the ingredient order
/// of the recipe is kept.
List<MapEntry<Category?, List<RecipeItem>>> groupItemsByCategory(
  List<RecipeItem> items, {
  ShoppingList? shoppingList,
}) {
  final groups = <Category, List<RecipeItem>>{};
  final uncategorized = <RecipeItem>[];
  for (final item in items) {
    final category = item.category;
    if (category == null) {
      uncategorized.add(item);
    } else {
      groups.putIfAbsent(category, () => []).add(item);
    }
  }

  final categories = groups.keys.toList();
  final firstSeen = {
    for (int i = 0; i < categories.length; i++) categories[i]: i,
  };
  categories.sort((a, b) {
    final res = a.ordering.compareTo(b.ordering);
    return res != 0 ? res : firstSeen[a]!.compareTo(firstSeen[b]!);
  });

  final sorted = shoppingList?.sortCategories(categories) ?? categories;

  return [
    for (final category in sorted)
      MapEntry<Category?, List<RecipeItem>>(category, groups[category]!),
    if (uncategorized.isNotEmpty)
      MapEntry<Category?, List<RecipeItem>>(null, uncategorized),
  ];
}

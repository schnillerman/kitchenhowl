import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/services/api/api_service.dart';

/// Moves [items] to [category] (`null`: uncategorized) with one request each.
/// Items which are in this category already are left alone. A failed request
/// does not stop the remaining ones.
Future<({List<T> moved, List<T> failed})> moveItemsToCategory<T extends Item>(
  Iterable<T> items,
  Category? category, {
  Future<bool> Function(Item item, Category? category)? update,
}) async {
  update ??= ApiService.getInstance().updateItemCategory;
  final moved = <T>[];
  final failed = <T>[];
  for (final item in items) {
    if (item.category?.id == category?.id) continue;
    (await update(item, category) ? moved : failed).add(item);
  }

  return (moved: moved, failed: failed);
}

/// Splits [items] into one group per category, in the order of [categories].
/// Items without one of these categories form the last group. Empty groups are
/// left out.
List<(Category?, List<T>)> groupItemsByCategory<T extends Item>(
  List<T> items,
  List<Category> categories,
) {
  final ids = categories.map((e) => e.id).toSet();

  return [
    for (final category in categories)
      (category, items.where((e) => e.category?.id == category.id).toList()),
    (null, items.where((e) => !ids.contains(e.category?.id)).toList()),
  ].where((group) => group.$2.isNotEmpty).toList();
}

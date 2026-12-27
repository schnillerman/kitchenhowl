import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';

/// Keeps both descriptions of an item that is moved onto a list where it is
/// already. This is only shown until the server answers: the server merges
/// the quantities (e.g. "2" and "3" become "5") when the move is sent.
String combineDescriptions(String target, String moved) {
  final parts = [target.trim(), moved.trim()].where((e) => e.isNotEmpty);

  return parts.join(', ');
}

/// Moves [items] from [source] to [target] and returns both changed lists.
///
/// The moved items become recent items of [source], as the server records
/// their removal there. An item that is on [target] already keeps its entry,
/// and the descriptions of both entries are combined.
({ShoppingList source, ShoppingList target}) moveItemsBetweenLists(
  ShoppingList source,
  ShoppingList target,
  List<ShoppinglistItem> items,
) {
  bool isMoved(Item e) => items.any(e.isSameItem);

  final sourceItems = source.items.where((e) => !isMoved(e)).toList();
  final sourceRecent = [
    ...items.map((e) => ItemWithDescription.fromItem(item: e)),
    ...source.recentItems.where((e) => !items.any((i) => i.name == e.name)),
  ];

  final targetItems = List.of(target.items);
  for (final item in items) {
    final i = targetItems.indexWhere(item.isSameItem);
    if (i >= 0) {
      targetItems[i] = targetItems[i].copyWith(
        description:
            combineDescriptions(targetItems[i].description, item.description),
      );
    } else {
      targetItems.add(item);
    }
  }
  final targetRecent = target.recentItems
      .where((e) => !items.any((i) => i.name == e.name))
      .toList();

  return (
    source: source.copyWith(items: sourceItems, recentItems: sourceRecent),
    target: target.copyWith(items: targetItems, recentItems: targetRecent),
  );
}

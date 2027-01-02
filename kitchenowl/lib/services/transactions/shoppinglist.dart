import 'package:collection/collection.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/enums/shoppinglist_sorting.dart';
import 'package:kitchenowl/helpers/item_name.dart';
import 'package:kitchenowl/helpers/shoppinglist_move.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/storage/mem_storage.dart';
import 'package:kitchenowl/services/transaction.dart';
import 'package:kitchenowl/services/api/api_service.dart';

class TransactionShoppingListGet extends Transaction<List<ShoppingList>> {
  final Household household;
  final ShoppinglistSorting sorting;

  TransactionShoppingListGet({
    DateTime? timestamp,
    required this.household,
    this.sorting = ShoppinglistSorting.alphabetical,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListGet",
        );

  @override
  Future<List<ShoppingList>> runLocal() async {
    return await MemStorage.getInstance().readShoppingLists(household) ?? [];
  }

  @override
  Future<List<ShoppingList>?> runOnline() async {
    final lists = await ApiService.getInstance().getShoppingLists(
      household,
      sorting: sorting,
      recentItemlimit: App.settings.recentItemsCount + 3,
    );
    if (lists != null) {
      MemStorage.getInstance().writeShoppingLists(household, lists);
    }

    return lists;
  }
}

class TransactionShoppingListSearchItem extends Transaction<List<Item>> {
  final Household household;
  final String query;

  TransactionShoppingListSearchItem({
    required this.household,
    required this.query,
    DateTime? timestamp,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListSearchItem",
        );

  @override
  Future<List<Item>> runLocal() async {
    final normalizedQuery = normalizeItemName(query);
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household);
    return (shoppingLists
            ?.map((shoppingList) =>
                shoppingList.recentItems
                    .map((e) => Item.fromItem(item: e))
                    .toList() +
                shoppingList.items)
            .fold<List<Item>>(
          [],
          (p, e) => p + e,
        ) ??
        [])
      ..retainWhere((e) => normalizeItemName(e.name).contains(normalizedQuery));
  }

  @override
  Future<List<Item>?> runOnline() async {
    return await ApiService.getInstance().searchItem(household, query);
  }
}

class TransactionShoppingListAddItem extends Transaction<bool> {
  final Household household;
  final ShoppingList shoppinglist;
  final Item item;

  TransactionShoppingListAddItem({
    required this.household,
    required this.shoppinglist,
    required this.item,
    DateTime? timestamp,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListAddItem",
        );

  factory TransactionShoppingListAddItem.fromJson(
    Map<String, dynamic> map,
    DateTime timestamp,
  ) =>
      TransactionShoppingListAddItem(
        household: Household.fromJson(map['household']),
        shoppinglist: ShoppingList.fromJson(map['shoppinglist']),
        item: ItemWithDescription.fromJson(map['item']),
        timestamp: timestamp,
      );

  @override
  bool get saveTransaction => true;

  @override
  Map<String, dynamic> toJson() => super.toJson()
    ..addAll({
      "household": household.toJsonWithId(),
      "shoppinglist": shoppinglist.toJsonWithId(),
      "item": item.toJsonWithId(),
    });

  @override
  Future<bool> runLocal() async {
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household) ?? [];
    final latestShoppingList =
        shoppingLists.where((e) => e.id == shoppinglist.id).firstOrNull;
    if (latestShoppingList == null) return false;
    // The item might already be on the list, e.g. if a refresh was faster
    latestShoppingList.items.removeWhere(
        (e) => (item.id != null && e.id == item.id) || e.name == item.name);
    latestShoppingList.items.add(ShoppinglistItem.fromItem(item: item));
    latestShoppingList.recentItems
        .removeWhere((item) => item.name == this.item.name);
    MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

    return true;
  }

  @override
  Future<bool?> runOnline() {
    if (item.id != null) {
      return ApiService.getInstance().putItem(
        shoppinglist,
        item,
      );
    } else {
      return ApiService.getInstance().addItemByName(
        shoppinglist,
        item.name,
        (item is ItemWithDescription
            ? (item as ItemWithDescription).description
            : ""),
      );
    }
  }
}

class TransactionShoppingListRemoveItem extends Transaction<bool> {
  final Household household;
  final ShoppingList shoppinglist;
  final ShoppinglistItem item;

  TransactionShoppingListRemoveItem({
    DateTime? timestamp,
    required this.household,
    required this.item,
    required this.shoppinglist,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListDeleteItem",
        );

  factory TransactionShoppingListRemoveItem.fromJson(
    Map<String, dynamic> map,
    DateTime timestamp,
  ) =>
      TransactionShoppingListRemoveItem(
        household: Household.fromJson(map['household']),
        shoppinglist: ShoppingList.fromJson(map['shoppinglist']),
        item: ShoppinglistItem.fromJson(map['item']),
        timestamp: timestamp,
      );

  @override
  bool get saveTransaction => true;

  @override
  Map<String, dynamic> toJson() => super.toJson()
    ..addAll({
      'household': household.toJsonWithId(),
      "shoppinglist": shoppinglist.toJsonWithId(),
      "item": item.toJsonWithId(),
    });

  @override
  Future<bool> runLocal() async {
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household) ?? [];
    final latestShoppingList =
        shoppingLists.where((e) => e.id == shoppinglist.id).firstOrNull;
    if (latestShoppingList == null) return false;
    latestShoppingList.items.removeWhere((e) => e.name == item.name);
    latestShoppingList.recentItems.removeWhere((e) => e.name == item.name);
    latestShoppingList.recentItems.insert(0, item);
    MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

    return true;
  }

  @override
  Future<bool?> runOnline() {
    runLocal();

    return ApiService.getInstance().removeItem(shoppinglist, item, timestamp);
  }
}

class TransactionShoppingListRemoveItems extends Transaction<bool> {
  final Household household;
  final ShoppingList shoppinglist;
  final List<ShoppinglistItem> items;

  TransactionShoppingListRemoveItems({
    DateTime? timestamp,
    required this.household,
    required this.items,
    required this.shoppinglist,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListDeleteItems",
        );

  factory TransactionShoppingListRemoveItems.fromJson(
    Map<String, dynamic> map,
    DateTime timestamp,
  ) =>
      TransactionShoppingListRemoveItems(
        household: Household.fromJson(map['household']),
        shoppinglist: ShoppingList.fromJson(map['shoppinglist']),
        items: List.from(map['items'])
            .map((e) => ShoppinglistItem.fromJson(e))
            .toList(),
        timestamp: timestamp,
      );

  @override
  bool get saveTransaction => true;

  @override
  Map<String, dynamic> toJson() => super.toJson()
    ..addAll({
      'household': household.toJsonWithId(),
      "shoppinglist": shoppinglist.toJsonWithId(),
      "items": items.map((e) => e.toJsonWithId()).toList(),
    });

  @override
  Future<bool> runLocal() async {
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household) ?? [];
    final latestShoppingList =
        shoppingLists.where((e) => e.id == shoppinglist.id).firstOrNull;
    if (latestShoppingList == null) return false;
    latestShoppingList.items
        .removeWhere((e) => items.map((e) => e.name).contains(e.name));
    latestShoppingList.recentItems.insertAll(0, items);
    MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

    return true;
  }

  @override
  Future<bool?> runOnline() {
    runLocal();

    return ApiService.getInstance().removeItems(shoppinglist, items, timestamp);
  }
}

class TransactionShoppingListUpdateItem extends Transaction<bool> {
  final Household household;
  final ShoppingList shoppinglist;
  final Item item;
  final String description;

  TransactionShoppingListUpdateItem({
    required this.household,
    required this.shoppinglist,
    required this.item,
    required this.description,
    DateTime? timestamp,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListUpdateItem",
        );

  factory TransactionShoppingListUpdateItem.fromJson(
    Map<String, dynamic> map,
    DateTime timestamp,
  ) =>
      TransactionShoppingListUpdateItem(
        household: Household.fromJson(map['household']),
        shoppinglist: ShoppingList.fromJson(map['shoppinglist']),
        item: Item.fromJson(map['item']),
        description: map['description'],
        timestamp: timestamp,
      );

  @override
  bool get saveTransaction => true;

  @override
  Map<String, dynamic> toJson() => super.toJson()
    ..addAll({
      'household': household.toJsonWithId(),
      "shoppinglist": shoppinglist.toJsonWithId(),
      "item": item.toJsonWithId(),
      "description": description,
    });

  @override
  Future<bool> runLocal() async {
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household) ?? [];
    final latestShoppingList =
        shoppingLists.where((e) => e.id == shoppinglist.id).firstOrNull;
    if (latestShoppingList == null) return false;

    if (item is ShoppinglistItem) {
      final int i = latestShoppingList.items.indexWhere(item.isSameItem);
      // The item might have been removed from the list in the meantime
      if (i < 0) return false;
      latestShoppingList.items[i] =
          (item as ShoppinglistItem).copyWith(description: description);
      MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

      return true;
    } else if (description.isNotEmpty) {
      latestShoppingList.items
          .add(ShoppinglistItem(name: item.name, description: description));
      latestShoppingList.recentItems
          .removeWhere((item) => item.name == this.item.name);
      MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

      return true;
    }

    return false;
  }

  @override
  Future<bool?> runOnline() async {
    int? id = item.id ?? await _cachedId();
    if (id == null) {
      // Added offline by name and changed before the list was reloaded: the
      // server knows item names regardless of case
      final name = item.name.trim().toLowerCase();
      final found =
          await ApiService.getInstance().searchItem(household, item.name);
      if (found == null) return false;
      id = found
          .firstWhereOrNull(
            (e) => e.id != null && e.name.trim().toLowerCase() == name,
          )
          ?.id;
    }
    if (id == null) {
      // The server does not know the item yet, so it is not on the list
      return ApiService.getInstance()
          .addItemByName(shoppinglist, item.name, description);
    }

    return ApiService.getInstance().putItem(
      shoppinglist,
      ItemWithDescription(id: id, name: item.name, description: description),
    );
  }

  /// The id of an item without id from the cached list, if it was reloaded
  /// since the item was changed
  Future<int?> _cachedId() async {
    final lists = await MemStorage.getInstance().readShoppingLists(household);

    return lists
        ?.firstWhereOrNull((e) => e.id == shoppinglist.id)
        ?.items
        .firstWhereOrNull((e) => e.id != null && e.name == item.name)
        ?.id;
  }
}

class TransactionShoppingListAddRecipeItems extends Transaction<bool> {
  final Household household;
  final ShoppingList shoppinglist;
  final List<RecipeItem> items;

  TransactionShoppingListAddRecipeItems({
    required this.household,
    required this.shoppinglist,
    required this.items,
    DateTime? timestamp,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListAddRecipeItems",
        );

  factory TransactionShoppingListAddRecipeItems.fromJson(
    Map<String, dynamic> map,
    DateTime timestamp,
  ) {
    final List<RecipeItem> items =
        List.from(map['items'].map((e) => RecipeItem.fromJson(e)));

    return TransactionShoppingListAddRecipeItems(
      household: Household.fromJson(map['household']),
      shoppinglist: ShoppingList.fromJson(map['shoppinglist']),
      items: items,
      timestamp: timestamp,
    );
  }

  @override
  bool get saveTransaction => true;

  @override
  Map<String, dynamic> toJson() => super.toJson()
    ..addAll({
      "household": household.toJsonWithId(),
      "shoppinglist": shoppinglist.toJsonWithId(),
      "items": items.map((e) => e.toJsonWithId()).toList(),
    });

  @override
  Future<bool> runLocal() async {
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household) ?? [];
    final latestShoppingList =
        shoppingLists.where((e) => e.id == shoppinglist.id).firstOrNull;
    if (latestShoppingList == null) return false;

    for (final item in items) {
      final int i = latestShoppingList.items.indexWhere(item.isSameItem);
      if (i >= 0) {
        latestShoppingList.items[i] = item.toShoppingListItem();
      } else {
        latestShoppingList.items.add(item.toShoppingListItem());
        latestShoppingList.recentItems.removeWhere((e) => e.name == item.name);
      }
    }
    MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

    return true;
  }

  @override
  Future<bool?> runOnline() {
    return ApiService.getInstance().addRecipeItems(shoppinglist, items);
  }
}

/// Moves items from one shopping list to another of the same household. An
/// item that is on the target list already keeps its entry there, and the
/// server merges both descriptions (as when recipe items are added).
class TransactionShoppingListMoveItems extends Transaction<bool> {
  final Household household;
  final ShoppingList source;
  final ShoppingList target;
  final List<ShoppinglistItem> items;

  TransactionShoppingListMoveItems({
    DateTime? timestamp,
    required this.household,
    required this.source,
    required this.target,
    required this.items,
  }) : super.internal(
          timestamp ?? DateTime.now(),
          "TransactionShoppingListMoveItems",
        );

  factory TransactionShoppingListMoveItems.fromJson(
    Map<String, dynamic> map,
    DateTime timestamp,
  ) =>
      TransactionShoppingListMoveItems(
        household: Household.fromJson(map['household']),
        source: ShoppingList.fromJson(map['source']),
        target: ShoppingList.fromJson(map['target']),
        items: List.from(map['items'])
            .map((e) => ShoppinglistItem.fromJson(e))
            .toList(),
        timestamp: timestamp,
      );

  @override
  bool get saveTransaction => true;

  @override
  Map<String, dynamic> toJson() => super.toJson()
    ..addAll({
      'household': household.toJsonWithId(),
      'source': source.toJsonWithId(),
      'target': target.toJsonWithId(),
      'items': items.map((e) => e.toJsonWithId()).toList(),
    });

  @override
  Future<bool> runLocal() async {
    final shoppingLists =
        await MemStorage.getInstance().readShoppingLists(household) ?? [];
    final sourceIndex = shoppingLists.indexWhere((e) => e.id == source.id);
    final targetIndex = shoppingLists.indexWhere((e) => e.id == target.id);
    if (sourceIndex < 0 || targetIndex < 0 || sourceIndex == targetIndex) {
      return false;
    }
    final moved = moveItemsBetweenLists(
      shoppingLists[sourceIndex],
      shoppingLists[targetIndex],
      items,
    );
    shoppingLists[sourceIndex] = moved.source;
    shoppingLists[targetIndex] = moved.target;
    MemStorage.getInstance().writeShoppingLists(household, shoppingLists);

    return true;
  }

  /// Adds the items to the target list first and removes them from the source
  /// list only after that worked, so that a failure never loses an item. If
  /// only the removal fails, the items stay on both lists; the move is not
  /// sent again, which would add the quantities to the target list twice.
  @override
  Future<bool?> runOnline() async {
    final added = await ApiService.getInstance().addRecipeItems(
      target,
      items.map((e) => RecipeItem.fromItem(item: e)).toList(),
    );
    if (!added) return false;
    await ApiService.getInstance().removeItems(source, items, timestamp);

    return true;
  }
}

import 'dart:math';

import 'package:collection/collection.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/model.dart';

class ShoppingList extends Model {
  final int? id;
  final String name;
  final List<ShoppinglistItem> items;
  final List<ItemWithDescription> recentItems;
  final List<ShoppingListLocation> locations;

  /// Manual position within the household (lower comes first). Set by the
  /// server, lists arrive already sorted by it.
  final int ordering;

  /// Default list of the household (start list, cannot be deleted). Set by
  /// the server; older servers do not send it, see [defaultOf].
  final bool isDefault;

  /// Category ids in the own order of this list, empty for the household
  /// order. Older servers do not send it.
  final List<int> categoryOrdering;

  /// Category ids this list does not offer. Their items are still shown.
  /// Older servers do not send it.
  final List<int> hiddenCategories;

  /// Shared list: its items are also shown in every other list of the
  /// household, see [sharedListsOf]. The server allows one per household;
  /// servers with the Omni list (see [isOmni]) use it to mark that list.
  /// Older servers do not send it.
  final bool showInAll;

  /// Hidden by the household settings (Omni list only): not shown, and its
  /// items are not shown in other lists. Older servers do not send it.
  final bool hidden;

  const ShoppingList({
    this.id,
    required this.name,
    this.items = const [],
    this.recentItems = const [],
    this.locations = const [],
    this.ordering = 0,
    this.isDefault = false,
    this.categoryOrdering = const [],
    this.hiddenCategories = const [],
    this.showInAll = false,
    this.hidden = false,
  });

  factory ShoppingList.fromJson(Map<String, dynamic> map) {
    List<ShoppinglistItem> items = const [];
    if (map.containsKey('items')) {
      items = List.from(map['items'].map((e) => ShoppinglistItem.fromJson(e)));
    }
    List<ItemWithDescription> recentItems = const [];
    if (map.containsKey('recentItems')) {
      recentItems = List.from(
          map['recentItems'].map((e) => ItemWithDescription.fromJson(e)));
    }
    List<ShoppingListLocation> locations = const [];
    if (map['locations'] != null) {
      locations = List.from(
          map['locations'].map((e) => ShoppingListLocation.fromJson(e)));
    }

    return ShoppingList(
      id: map['id'],
      name: map['name'],
      items: items,
      recentItems: recentItems,
      locations: locations,
      ordering: map['ordering'] ?? 0,
      isDefault: map['is_default'] ?? false,
      categoryOrdering: List<int>.from(map['category_ordering'] ?? const []),
      hiddenCategories: List<int>.from(map['hidden_categories'] ?? const []),
      showInAll: map['show_in_all'] ?? false,
      hidden: map['hidden'] ?? false,
    );
  }

  /// The default list among [shoppingLists]: the flagged one, or the lowest
  /// id if none is flagged (servers without the flag).
  static ShoppingList? defaultOf(Iterable<ShoppingList> shoppingLists) =>
      shoppingLists.firstWhereOrNull((e) => e.isDefault) ??
      shoppingLists
          .sorted((a, b) => (a.id ?? 0).compareTo(b.id ?? 0))
          .firstOrNull;

  /// The lists among [shoppingLists] whose items are shown in this list as
  /// well: the shared list of the household, unless it is this one.
  // A list, so that several lists or single included lists can be added later by a
  // condition here.
  List<ShoppingList> sharedListsOf(Iterable<ShoppingList> shoppingLists) =>
      shoppingLists
          .where((e) => e.showInAll && !e.hidden && e.id != id)
          .toList();

  /// The Omni list of a server that has one (see
  /// ConnectedServerInfoState.shoppinglistOmni): it is the list shown in all
  /// lists, cannot be renamed or deleted and has no store locations.
  bool get isOmni => showInAll;

  /// [shoppingLists] with the Omni list first, the others keep their order
  static List<ShoppingList> omniFirst(Iterable<ShoppingList> shoppingLists) => [
        ...shoppingLists.where((e) => e.isOmni),
        ...shoppingLists.whereNot((e) => e.isOmni),
      ];

  /// The items of this list in [category], which hiding it removes
  int itemCountOf(Category category) =>
      items.where((e) => e.category?.id == category.id).length;

  /// The items of [shared] that this list shows: without the ones of the
  /// categories this list hides
  List<ShoppinglistItem> offeredSharedItems(ShoppingList shared) =>
      hiddenCategories.isEmpty
          ? shared.items
          : shared.items.whereNot((e) => hidesCategory(e.category)).toList();

  /// The offered items of [shared] which are shown: an item which is on this
  /// list, too, is only shown once, as the entry of this list
  List<ShoppinglistItem> shownSharedItems(ShoppingList shared) =>
      offeredSharedItems(shared)
          .whereNot(
            (e) => items.any((i) => i.isSameItem(e) || i.name == e.name),
          )
          .toList();

  /// [categories] (given in household order) in the order of this list;
  /// categories without an own position follow in the household order.
  List<Category> sortCategories(List<Category> categories) {
    if (categoryOrdering.isEmpty) return categories;

    final own = categoryOrdering
        .map((id) => categories.firstWhereOrNull((e) => e.id == id))
        .nonNulls
        .toList();

    return [...own, ...categories.whereNot(own.contains)];
  }

  /// Whether this list hides [category]. Items without a category are never
  /// hidden.
  bool hidesCategory(Category? category) =>
      category?.id != null && hiddenCategories.contains(category!.id);

  /// Whether this list offers [category]: it is not hidden, or the list has
  /// items in it.
  bool offersCategory(Category? category) =>
      !hidesCategory(category) ||
      items.any((e) => e.category?.id == category!.id);

  /// [categories] without the ones this list does not offer
  List<Category> offeredCategories(List<Category> categories) =>
      hiddenCategories.isEmpty
          ? categories
          : categories.where(offersCategory).toList();

  /// Recent items without the ones of categories this list does not offer
  List<ItemWithDescription> get offeredRecentItems => hiddenCategories.isEmpty
      ? recentItems
      : recentItems.where((e) => offersCategory(e.category)).toList();

  ShoppingList copyWith({
    String? name,
    List<ShoppinglistItem>? items,
    List<ItemWithDescription>? recentItems,
    List<ShoppingListLocation>? locations,
    int? ordering,
    bool? isDefault,
    List<int>? categoryOrdering,
    List<int>? hiddenCategories,
    bool? showInAll,
    bool? hidden,
  }) =>
      ShoppingList(
        id: id,
        name: name ?? this.name,
        items: items ?? this.items,
        recentItems: recentItems ?? this.recentItems,
        locations: locations ?? this.locations,
        ordering: ordering ?? this.ordering,
        isDefault: isDefault ?? this.isDefault,
        categoryOrdering: categoryOrdering ?? this.categoryOrdering,
        hiddenCategories: hiddenCategories ?? this.hiddenCategories,
        showInAll: showInAll ?? this.showInAll,
        hidden: hidden ?? this.hidden,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        items,
        recentItems,
        locations,
        ordering,
        isDefault,
        categoryOrdering,
        hiddenCategories,
        showInAll,
        hidden,
      ];

  @override
  Map<String, dynamic> toJson() => {
        "name": name,
      };

  Map<String, dynamic> toJsonWithLocations() => toJson()
    ..addAll({
      "locations": locations.map((e) => e.toJson()).toList(),
    });

  @override
  Map<String, dynamic> toJsonWithId() => toJsonWithLocations()
    ..addAll({
      "id": id,
      "ordering": ordering,
      "is_default": isDefault,
      "category_ordering": categoryOrdering,
      "hidden_categories": hiddenCategories,
      "show_in_all": showInAll,
      "hidden": hidden,
      "items": items.map((e) => e.toJsonWithId()).toList(),
      "recentItems": recentItems.map((e) => e.toJsonWithId()).toList(),
    });
}

/// A store location (geofence) assigned to a shopping list.
class ShoppingListLocation extends Model {
  static const int defaultRadius = 150;
  static const int minRadius = 50;
  static const int maxRadius = 2000;

  final String? name;
  final double latitude;
  final double longitude;

  /// Radius in meters
  final int radius;

  const ShoppingListLocation({
    this.name,
    required this.latitude,
    required this.longitude,
    this.radius = defaultRadius,
  });

  factory ShoppingListLocation.fromJson(Map<String, dynamic> map) =>
      ShoppingListLocation(
        name: map['name'],
        latitude: (map['latitude'] as num).toDouble(),
        longitude: (map['longitude'] as num).toDouble(),
        radius: map['radius'] ?? defaultRadius,
      );

  /// Distance in meters between this location and the given coordinates
  double distanceTo(double latitude, double longitude) {
    const earthRadius = 6371000.0;
    double rad(double deg) => deg * pi / 180;
    final dLat = rad(latitude - this.latitude);
    final dLon = rad(longitude - this.longitude);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(rad(this.latitude)) *
            cos(rad(latitude)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    return earthRadius * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  bool contains(double latitude, double longitude) =>
      distanceTo(latitude, longitude) <= radius;

  @override
  List<Object?> get props => [name, latitude, longitude, radius];

  @override
  Map<String, dynamic> toJson() => {
        "name": name,
        "latitude": latitude,
        "longitude": longitude,
        "radius": radius,
      };
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/storage/mem_storage.dart';
import 'package:kitchenowl/services/transaction.dart';
import 'package:kitchenowl/services/transactions/shoppinglist.dart';

const household = Household(id: 1);

Future<List<String>> searchLocally(String query) async =>
    (await TransactionShoppingListSearchItem(
      household: household,
      query: query,
    ).runLocal())
        .map((e) => e.name)
        .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final cacheDir = await Directory.systemTemp.createTemp('kitchenowl_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => cacheDir.path,
    );
    await MemStorage.getInstance().writeShoppingLists(household, [
      const ShoppingList(
        id: 1,
        name: "Groceries",
        items: [
          ShoppinglistItem(id: 1, name: "Œuf"),
          ShoppinglistItem(id: 2, name: "Milk"),
        ],
        recentItems: [
          ItemWithDescription(id: 3, name: "Äpple"),
          ItemWithDescription(id: 4, name: "Crème fraîche"),
        ],
      ),
    ]);
  });

  Future<List<String>> itemsAfter(
    Future<bool> Function(ShoppingList list) run,
  ) async {
    const list = ShoppingList(
      id: 2,
      name: "Market",
      items: [
        ShoppinglistItem(name: "Apples"),
        ShoppinglistItem(name: "Bread"),
      ],
    );
    const household = Household(id: 2);
    await MemStorage.getInstance().writeShoppingLists(household, [list]);
    await run(list);

    return (await MemStorage.getInstance().readShoppingLists(household))!
        .single
        .items
        .map((e) => "${e.name} ${e.description}".trim())
        .toList();
  }

  Future<bool> describe(ShoppingList list, String name) =>
      TransactionShoppingListUpdateItem(
        household: const Household(id: 2),
        shoppinglist: list,
        item: ShoppinglistItem(name: name),
        description: "2",
      ).runLocal();

  test("Changing an item without id offline changes that item", () async {
    expect(
      await itemsAfter((list) => describe(list, "Bread")),
      ["Apples", "Bread 2"],
    );
  });

  test("Changing an item that is not on the list changes nothing", () async {
    expect(
      await itemsAfter((list) async {
        expect(await describe(list, "Milk"), false);

        return false;
      }),
      ["Apples", "Bread"],
    );
  });

  test("Adding recipe items offline does not duplicate items added by name",
      () async {
    expect(
      await itemsAfter((list) => TransactionShoppingListAddRecipeItems(
            household: const Household(id: 2),
            shoppinglist: list,
            items: const [
              RecipeItem(id: 7, name: "Bread", description: "1"),
              RecipeItem(name: "Salt"),
            ],
          ).runLocal()),
      ["Apples", "Bread 1", "Salt"],
    );
  });

  group("Moving items offline", () {
    const household = Household(id: 3);
    const groceries = ShoppingList(
      id: 1,
      name: "Groceries",
      items: [
        ShoppinglistItem(id: 1, name: "Milk", description: "2"),
        ShoppinglistItem(id: 2, name: "Bread"),
      ],
    );
    const market = ShoppingList(
      id: 2,
      name: "Market",
      items: [ShoppinglistItem(id: 1, name: "Milk", description: "1 organic")],
    );
    final move = TransactionShoppingListMoveItems(
      household: household,
      source: groceries,
      target: market,
      items: [groceries.items.first],
    );

    Future<List<List<String>>> cachedLists() async =>
        (await MemStorage.getInstance().readShoppingLists(household))!
            .map((list) => list.items
                .map((e) => "${e.name} ${e.description}".trim())
                .toList())
            .toList();

    setUp(() => MemStorage.getInstance()
        .writeShoppingLists(household, [groceries, market]));

    test("moves the items in the cached lists and keeps both descriptions",
        () async {
      expect(await move.runLocal(), true);
      expect(await cachedLists(), [
        ["Bread"],
        ["Milk 1 organic, 2"],
      ]);
    });

    test("changes nothing if the target list is not cached", () async {
      await MemStorage.getInstance().writeShoppingLists(household, [groceries]);

      expect(await move.runLocal(), false);
      expect(await cachedLists(), [
        ["Milk 2", "Bread"],
      ]);
    });

    test("is stored and read again as the same move", () async {
      final stored = Transaction<bool>.fromJson(
        jsonDecode(jsonEncode(move.toJson())),
      );

      expect(stored, isA<TransactionShoppingListMoveItems>());
      final read = stored as TransactionShoppingListMoveItems;
      expect(read.timestamp, move.timestamp);
      expect(read.source.id, groceries.id);
      expect(read.target.id, market.id);
      expect(read.items.single.id, 1);
      expect(read.items.single.description, "2");
    });
  });

  test("Offline search ignores case", () async {
    expect(await searchLocally("MILK"), ["Milk"]);
  });

  test("Offline search matches ligatures", () async {
    expect(await searchLocally("oeuf"), ["Œuf"]);
    expect(await searchLocally("Œu"), ["Œuf"]);
  });

  test("Offline search ignores diacritics", () async {
    expect(await searchLocally("apple"), ["Äpple"]);
    expect(await searchLocally("creme"), ["Crème fraîche"]);
  });
}

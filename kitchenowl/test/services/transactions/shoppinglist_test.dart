import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/storage/mem_storage.dart';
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

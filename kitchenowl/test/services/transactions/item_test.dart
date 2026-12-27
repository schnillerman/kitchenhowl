import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/recipe.dart';
import 'package:kitchenowl/services/storage/mem_storage.dart';
import 'package:kitchenowl/services/transactions/item.dart';

const household = Household(id: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final cacheDir = await Directory.systemTemp.createTemp('kitchenowl_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => cacheDir.path,
    );
    await MemStorage.getInstance().writeRecipes(household, const [
      Recipe(
        id: 1,
        name: "Pancakes",
        items: [
          RecipeItem(id: 1, name: "Flour"),
          RecipeItem(id: 2, name: "Milk"),
        ],
      ),
      Recipe(id: 2, name: "Salad", items: [RecipeItem(id: 3, name: "Lettuce")]),
    ]);
  });

  test("Looking up the recipes of an item offline keeps the cached recipes",
      () async {
    final recipes = await TransactionItemGetRecipes(
      household: household,
      item: const Item(id: 2, name: "Milk"),
    ).runLocal();

    expect(recipes.map((e) => e.name), ["Pancakes"]);
    expect(recipes.single.items.map((e) => e.name), ["Milk"]);

    final cached = await MemStorage.getInstance().readRecipes(household);
    expect(cached!.map((e) => e.name), ["Pancakes", "Salad"]);
    expect(cached.first.items.map((e) => e.name), ["Flour", "Milk"]);
    expect(cached.last.items.map((e) => e.name), ["Lettuce"]);
  });
}

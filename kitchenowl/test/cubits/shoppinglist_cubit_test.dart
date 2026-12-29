import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/shoppinglist_cubit.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:kitchenowl/services/storage/mem_storage.dart';
import 'package:kitchenowl/services/storage/transaction_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const household = Household(id: 1);

List<String> names(ShoppinglistCubitState state) =>
    state.selectedShoppinglist!.items.map((e) => e.name).toList();

Future<List<String>> cachedNames() async =>
    (await MemStorage.getInstance().readShoppingLists(household))!
        .first
        .items
        .map((e) => e.name)
        .toList();

// removeAll() saves in the background with file access
Future<void> removalSaved() async {
  while ((await cachedNames()).isNotEmpty) {
    await Future.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ShoppinglistCubit cubit;
  // The items of every state at the time it was emitted, i.e. what is rendered
  late List<List<String>> shown;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('kitchenowl_test');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/device_info'),
      (_) => Completer().future,
    );
    PackageInfo.setMockInitialValues(
      appName: 'KitchenOwl',
      packageName: 'kitchenowl',
      version: '0.0.0',
      buildNumber: '0',
      buildSignature: '',
    );
    // The test binding answers every request with 400: the app is offline
    SharedPreferences.setMockInitialValues({'URL': 'http://localhost'});
    FlutterSecureStorage.setMockInitialValues({});
    App();
    await pumpEventQueue();
    await ApiService.getInstance().refresh();
    expect(ApiService.getInstance().isConnected(), false);
  });

  setUp(() async {
    await TransactionStorage.getInstance().clearTransactions();
    await MemStorage.getInstance().writeCategories(household, []);
    await MemStorage.getInstance().writeShoppingLists(household, [
      ShoppingList(
        id: 1,
        name: "Groceries",
        items: [const ShoppinglistItem(id: 1, name: "Milk")],
        recentItems: [const ItemWithDescription(id: 2, name: "Eggs")],
      ),
    ]);
    cubit = ShoppinglistCubit(household);
    await cubit.refresh();
    shown = [];
    cubit.stream.listen((state) => shown.add(names(state)));
  });

  tearDown(() => cubit.close());

  Future<void> searchAndAdd(String name) async {
    await cubit.search(name);
    final result = (cubit.state as SearchShoppinglistCubitState).result;
    await cubit.add(result.firstWhere((e) => e.name == name));
    await pumpEventQueue();
  }

  test("A new item is shown after adding it from the search", () async {
    await searchAndAdd("New item");

    expect(cubit.state, isNot(isA<SearchShoppinglistCubitState>()));
    expect(shown.last, ["Milk", "New item"]);
  });

  test("Leaving the search keeps the item that was just added", () async {
    await cubit.search("New item");
    final result = (cubit.state as SearchShoppinglistCubitState).result;
    final added = cubit.add(result.last);

    // Before the change is sent or saved
    expect(cubit.state, isNot(isA<SearchShoppinglistCubitState>()));
    expect(names(cubit.state), ["Milk", "New item"]);
    await added;
  });

  test("Several new items can be added while offline", () async {
    await searchAndAdd("New item");
    await searchAndAdd("Other item");

    expect(shown, everyElement(contains("Milk")));
    expect(shown.last, ["Milk", "New item", "Other item"]);

    await cubit.search("Other item");
    expect(
      (cubit.state as SearchShoppinglistCubitState).result.map((e) => e.name),
      ["Other item"],
    );
  });

  test("A running refresh does not hide an item added meanwhile", () async {
    final running = cubit.refresh();
    final added = cubit.addRecent(
      const ItemWithDescription(id: 2, name: "Eggs"),
    );
    await Future.wait([running, added]);
    await pumpEventQueue();

    // Once shown, the item stays shown
    final first = shown.indexWhere((e) => e.contains("Eggs"));
    expect(first, isNot(-1));
    expect(shown.sublist(first), everyElement(contains("Eggs")));
    expect(names(cubit.state), unorderedEquals(["Eggs", "Milk"]));
  });

  test("A list changed on the server is read again while a refresh runs",
      () async {
    // started before the change, it may have read the old hidden categories
    final running = cubit.refresh();
    await MemStorage.getInstance().writeShoppingLists(household, [
      ShoppingList(
        id: 1,
        name: "Groceries",
        items: [const ShoppinglistItem(id: 1, name: "Milk")],
        hiddenCategories: const [3, 5],
      ),
    ]);
    final reload = cubit.onShoppinglistUpdate(null);

    // the change starts its own refresh instead of joining the running one
    expect(identical(reload, running), isFalse);
    await Future.wait([running, reload]);
    await pumpEventQueue();
    expect(cubit.state.selectedShoppinglist!.hiddenCategories, [3, 5]);
  });

  test("A refresh without lists does not stop later refreshes", () async {
    await cubit.close();
    await MemStorage.getInstance().writeShoppingLists(household, []);
    cubit = ShoppinglistCubit(household);
    await cubit.refresh();
    expect(cubit.state.selectedShoppinglist, isNull);

    await MemStorage.getInstance().writeShoppingLists(household, [
      ShoppingList(
        id: 1,
        name: "Groceries",
        items: [const ShoppinglistItem(id: 1, name: "Milk")],
      ),
    ]);
    await cubit.refresh();

    expect(names(cubit.state), ["Milk"]);
  });

  test("Changing the cached lists does not change the shown ones", () async {
    final before = cubit.state;
    final lists = await MemStorage.getInstance().readShoppingLists(household);
    lists!.first.items.clear();

    expect(names(before), ["Milk"]);
    expect(await cachedNames(), ["Milk"]);
  });

  test("A selected item without id stays selected after a refresh", () async {
    await cubit.add(const ItemWithDescription(name: "Apples"));
    await cubit.add(const ItemWithDescription(name: "Bread"));
    cubit.selectItem(cubit.state.selectedShoppinglist!.items
        .firstWhere((e) => e.name == "Bread"));

    await cubit.refresh();
    expect(cubit.state.selectedListItems.map((e) => e.name), ["Bread"]);

    await cubit.search("Bread");
    expect(cubit.state.selectedListItems.map((e) => e.name), ["Bread"]);
  });

  test("Adding the same new item twice does not duplicate it", () async {
    const item = ItemWithDescription(name: "New item");
    await cubit.add(item);
    await cubit.add(item);
    await pumpEventQueue();

    expect(names(cubit.state), ["Milk", "New item"]);
    expect(await cachedNames(), ["Milk", "New item"]);
  });

  test("Items can be moved to another list while offline", () async {
    await MemStorage.getInstance().writeShoppingLists(household, [
      ShoppingList(
        id: 1,
        name: "Groceries",
        items: [
          const ShoppinglistItem(id: 1, name: "Milk", description: "2"),
          const ShoppinglistItem(id: 3, name: "Bread"),
        ],
      ),
      ShoppingList(
        id: 2,
        name: "Market",
        items: [
          const ShoppinglistItem(id: 1, name: "Milk", description: "1 organic"),
        ],
      ),
    ]);
    await cubit.refresh();
    final milk = cubit.state.selectedShoppinglist!.items
        .firstWhere((e) => e.name == "Milk");
    cubit.selectItem(milk);

    expect(await cubit.moveItems([milk], cubit.state.shoppinglists[2]!), true);

    expect(names(cubit.state), ["Bread"]);
    expect(cubit.state.selectedListItems, isEmpty);
    expect(
      cubit.state.shoppinglists[2]!.items
          .map((e) => "${e.name} ${e.description}"),
      ["Milk 1 organic, 2"],
    );
    // Sent once the server is reachable
    expect(
      (await TransactionStorage.getInstance().readTransactions())
          .map((e) => e.className),
      ["TransactionShoppingListMoveItems"],
    );
  });

  test("All items can be checked off and put back while offline", () async {
    await cubit.add(
      const ItemWithDescription(id: 3, name: "Bread", description: "2"),
    );
    final removed = cubit.removeAll();

    expect(removed[1]!.map((e) => e.name), unorderedEquals(["Milk", "Bread"]));
    expect(names(cubit.state), isEmpty);
    expect(
      cubit.state.selectedShoppinglist!.recentItems.map((e) => e.name),
      containsAll(["Milk", "Bread", "Eggs"]),
    );
    await removalSaved();
    expect(await cachedNames(), isEmpty);

    await cubit.restoreItems(removed);

    expect(names(cubit.state), unorderedEquals(["Milk", "Bread"]));
    expect(
      cubit.state.selectedShoppinglist!.items
          .firstWhere((e) => e.name == "Bread")
          .description,
      "2",
    );
    expect(await cachedNames(), unorderedEquals(["Milk", "Bread"]));
  });

  test("Checking off an empty list does nothing", () async {
    cubit.removeAll();
    final removed = cubit.removeAll();

    expect(removed, isEmpty);
    expect(names(cubit.state), isEmpty);
    await removalSaved();
  });

  test("Creating a list while offline changes nothing", () async {
    expect(await cubit.addShoppingList("Market"), false);

    expect(cubit.state.shoppinglists.keys, [1]);
    expect(cubit.state.selectedShoppinglistId, 1);
    expect(await TransactionStorage.getInstance().readTransactions(), isEmpty);
  });

  group("A recent item", () {
    setUp(() async {
      await MemStorage.getInstance().writeShoppingLists(household, [
        ShoppingList(
          id: 1,
          name: "Groceries",
          items: [const ShoppinglistItem(id: 1, name: "Milk")],
          recentItems: [
            const ItemWithDescription(id: 2, name: "Eggs", description: "12"),
          ],
        ),
      ]);
      await cubit.refresh();
    });

    String eggsDescription() => cubit.state.selectedShoppinglist!.items
        .firstWhere((e) => e.name == "Eggs")
        .description;

    test("is added again without its last description", () async {
      final eggs = cubit.state.selectedShoppinglist!.recentItems.first;
      await cubit.addRecent(eggs);

      expect(names(cubit.state), unorderedEquals(["Eggs", "Milk"]));
      expect(eggsDescription(), "");
    });

    test("keeps its description if the setting asks for it", () async {
      final eggs = cubit.state.selectedShoppinglist!.recentItems.first;
      await cubit.addRecent(eggs, keepDescription: true);

      expect(eggsDescription(), "12");
    });
  });

  group("A shared list", () {
    setUp(() async {
      await MemStorage.getInstance().writeShoppingLists(household, [
        ShoppingList(
          id: 1,
          name: "Groceries",
          items: [const ShoppinglistItem(id: 1, name: "Milk")],
        ),
        ShoppingList(
          id: 2,
          name: "Everywhere",
          showInAll: true,
          items: [
            const ShoppinglistItem(id: 3, name: "Soap"),
            const ShoppinglistItem(id: 4, name: "Batteries"),
          ],
        ),
      ]);
      await cubit.refresh();
    });

    ShoppinglistItem sharedItem(String name) => cubit
        .state.shoppinglists[2]!.items
        .firstWhere((e) => e.name == name);

    List<String> sharedNames() =>
        cubit.state.shoppinglists[2]!.items.map((e) => e.name).toList();

    Future<List<String>> cachedSharedNames() async =>
        (await MemStorage.getInstance().readShoppingLists(household))!
            .firstWhere((e) => e.id == 2)
            .items
            .map((e) => e.name)
            .toList();

    test("is shown in the other lists but not in itself", () async {
      expect(cubit.state.sharedShoppinglists.map((e) => e.id), [2]);
      expect(cubit.state.hasSharedItems, isTrue);

      cubit.setShoppingList(cubit.state.shoppinglists[2]!);
      expect(cubit.state.sharedShoppinglists, isEmpty);
      expect(cubit.state.hasSharedItems, isFalse);
    });

    test("loses an item checked off in another list, also offline", () async {
      final soap = sharedItem("Soap");

      await cubit.removeShared(2, soap);

      expect(sharedNames(), ["Batteries"]);
      expect(names(cubit.state), ["Milk"]);
      // it becomes a recent item of the shared list, not of the shown one
      expect(
        cubit.state.shoppinglists[2]!.recentItems.map((e) => e.name),
        ["Soap"],
      );
      expect(cubit.state.selectedShoppinglist!.recentItems, isEmpty);
      expect(await cachedSharedNames(), ["Batteries"]);
      // sent to the shared list once the server is reachable
      final transactions =
          await TransactionStorage.getInstance().readTransactions();
      expect(
        transactions.map((e) => e.className),
        ["TransactionShoppingListDeleteItem"],
      );
    });

    test("loses the marked items once the check-off is confirmed", () async {
      final milk = cubit.state.selectedShoppinglist!.items.first;
      cubit.selectSharedItem(2, sharedItem("Soap"));
      // marking twice removes the mark
      cubit.selectSharedItem(2, sharedItem("Batteries"));
      cubit.selectSharedItem(2, sharedItem("Batteries"));
      cubit.selectItem(milk);
      expect(cubit.state.selectedSharedItems.map((e) => e.item.name), ["Soap"]);

      await cubit.confirmRemove();

      expect(sharedNames(), ["Batteries"]);
      expect(names(cubit.state), isEmpty);
      expect(cubit.state.selectedSharedItems, isEmpty);
      expect(cubit.state.selectedListItems, isEmpty);
      expect(await cachedSharedNames(), ["Batteries"]);
    });

    test("is checked off with all items of the shown list and put back",
        () async {
      final removed = cubit.removeAll();

      expect(
        removed.map((id, items) => MapEntry(id, items.map((e) => e.name))),
        {
          1: ["Milk"],
          2: unorderedEquals(["Soap", "Batteries"]),
        },
      );
      expect(names(cubit.state), isEmpty);
      expect(sharedNames(), isEmpty);
      expect(
        cubit.state.shoppinglists[2]!.recentItems.map((e) => e.name),
        unorderedEquals(["Soap", "Batteries"]),
      );
      while ((await cachedSharedNames()).isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 10));
      }

      await cubit.restoreItems(removed);

      expect(names(cubit.state), ["Milk"]);
      expect(sharedNames(), unorderedEquals(["Soap", "Batteries"]));
      expect(await cachedNames(), ["Milk"]);
      expect(await cachedSharedNames(), unorderedEquals(["Soap", "Batteries"]));
      // sent once the server is reachable: both removals before the items
      expect(
        (await TransactionStorage.getInstance().readTransactions())
            .map((e) => e.className),
        [
          "TransactionShoppingListDeleteItems",
          "TransactionShoppingListDeleteItems",
          "TransactionShoppingListAddItem",
          "TransactionShoppingListAddItem",
          "TransactionShoppingListAddItem",
        ],
      );
    });

    test("keeps no marks when another list is selected", () async {
      cubit.selectSharedItem(2, cubit.state.shoppinglists[2]!.items.first);

      cubit.setShoppingList(cubit.state.shoppinglists[2]!);

      expect(cubit.state.selectedSharedItems, isEmpty);
    });
  });
}

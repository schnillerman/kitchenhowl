import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/storage/mem_storage.dart';
import 'package:kitchenowl/services/transactions/shoppinglist.dart';

import '../../fake_http_client.dart';

void main() {
  const household = Household(id: 1);
  const groceries = ShoppingList(id: 1, name: "Groceries");
  late List<(String, String, String)> requests;

  /// Answers the item search with [found] (or [searchStatus]) and every other
  /// request with 200
  void answer({
    List<Map<String, dynamic>> found = const [],
    int? searchStatus,
  }) {
    requests = [];
    useHttpClient(FakeHttpClient((method, path, body) {
      requests.add((method, path, body));
      if (path == '/household/1/item/search') {
        return (searchStatus ?? 200, jsonEncode(found));
      }

      return (200, '{}');
    }));
  }

  /// The cached list holds [items]
  Future<void> cache(List<ShoppinglistItem> items) =>
      MemStorage.getInstance().writeShoppingLists(household, [
        ShoppingList(id: 1, name: "Groceries", items: List.of(items)),
      ]);

  /// The description of an item added offline by name, so without id
  TransactionShoppingListUpdateItem change() =>
      TransactionShoppingListUpdateItem(
        household: household,
        shoppinglist: groceries,
        item: const ShoppinglistItem(name: "Apples"),
        description: "3",
      );

  List<(String, String)> sent() => requests
      .where((e) => !e.$2.startsWith('/health'))
      .map((e) => (e.$1, e.$2))
      .toList();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('kitchenowl_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    // The API service reads App settings; errors of platform plugins which are
    // not available in tests are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  group("Changing an item without id", () {
    test("uses the id of the reloaded list", () async {
      await cache([const ShoppinglistItem(id: 9, name: "Apples")]);
      answer();

      expect(await change().runOnline(), true);
      expect(sent(), [('PUT', '/shoppinglist/1/item/9')]);
      expect(jsonDecode(requests.last.$3)['description'], "3");
    });

    test("asks the server for the id, regardless of case", () async {
      await cache([const ShoppinglistItem(name: "Apples")]);
      answer(found: [
        {'id': 4, 'name': "Apple pie"},
        {'id': 9, 'name': "apples"},
      ]);

      expect(await change().runOnline(), true);
      expect(sent(), [
        ('GET', '/household/1/item/search'),
        ('PUT', '/shoppinglist/1/item/9'),
      ]);
      expect(jsonDecode(requests.last.$3)['description'], "3");
    });

    test("adds it by name if the server does not know it", () async {
      await cache([const ShoppinglistItem(name: "Apples")]);
      answer();

      expect(await change().runOnline(), true);
      expect(sent(), [
        ('GET', '/household/1/item/search'),
        ('POST', '/shoppinglist/1/add-item-by-name'),
      ]);
      final body = jsonDecode(requests.last.$3);
      expect(body['name'], "Apples");
      expect(body['description'], "3");
    });

    test("is never sent as item null and stays queued if the search fails",
        () async {
      await cache([const ShoppinglistItem(name: "Apples")]);
      answer(searchStatus: 500);

      expect(await change().runOnline(), false);
      expect(sent(), [('GET', '/household/1/item/search')]);
      expect(
        requests.map((e) => e.$2),
        everyElement(isNot(contains('null'))),
      );
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/transactions/shoppinglist.dart';

import '../../fake_http_client.dart';

void main() {
  const groceries = ShoppingList(id: 1, name: "Groceries");
  const market = ShoppingList(id: 2, name: "Market");
  final move = TransactionShoppingListMoveItems(
    household: const Household(id: 1),
    source: groceries,
    target: market,
    items: const [ShoppinglistItem(id: 7, name: "Milk", description: "2")],
  );
  late List<(String, String, dynamic)> requests;

  /// Answers the request to add items with [addStatus] and the request to
  /// remove items with [removeStatus]
  void answer({int addStatus = 200, int removeStatus = 200}) {
    requests = [];
    useHttpClient(FakeHttpClient((method, path, body) {
      // The API service checks the connection with GET requests: no server
      if (method == 'GET') return (500, '');
      requests.add((method, path, jsonDecode(body)));

      return (method == 'DELETE' ? removeStatus : addStatus, '{}');
    }));
  }

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The API service reads App settings; errors of platform plugins which are
    // not available in tests are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  test("adds the items to the target list first, then removes them", () async {
    answer();

    expect(await move.runOnline(), true);
    expect(requests.map((e) => (e.$1, e.$2)), [
      ('POST', '/shoppinglist/2/recipeitems'),
      ('DELETE', '/shoppinglist/1/items'),
    ]);
    // The server merges this description with the one on the target list
    final added = requests.first.$3['items'].single;
    expect(added['id'], 7);
    expect(added['name'], "Milk");
    expect(added['description'], "2");
    final removed = requests.last.$3['items'].single;
    expect(removed['item_id'], 7);
    expect(removed['removed_at'], move.timestamp.millisecondsSinceEpoch);
  });

  test("removes nothing if the items could not be added", () async {
    answer(addStatus: 500);

    expect(await move.runOnline(), false);
    expect(requests.map((e) => e.$1), ['POST']);
  });

  test("is not sent again if only the removal failed", () async {
    answer(removeStatus: 500);

    // Sending it again would add the quantities to the target list twice
    expect(await move.runOnline(), true);
    expect(requests.map((e) => e.$1), ['POST', 'DELETE']);
  });
}

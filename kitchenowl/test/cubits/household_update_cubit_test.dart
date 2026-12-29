import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/api/api_service.dart';

typedef _Handler = Future<(int, String)> Function(String method, String path);

/// Answers all requests of the [ApiService] without a server
class _FakeHttpClient implements HttpClient {
  final _Handler handler;

  _FakeHttpClient(this.handler);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeRequest(handler, method, url.path);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeRequest implements HttpClientRequest {
  final _Handler handler;
  @override
  final String method;
  final String path;

  _FakeRequest(this.handler, this.method, this.path);

  @override
  final HttpHeaders headers = _FakeHeaders();

  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.drain<void>();

  @override
  Future<HttpClientResponse> close() async {
    final (status, body) = await handler(method, path);

    return _FakeResponse(status, utf8.encode(body));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  final int statusCode;
  final List<int> bytes;

  _FakeResponse(this.statusCode, this.bytes);

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );

  @override
  int get contentLength => bytes.length;

  @override
  HttpHeaders get headers => _FakeHeaders();

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Recreates the [ApiService] so that it uses [handler]
void _useHandler(_Handler handler) {
  HttpOverrides.runZoned(
    () {
      ApiService.getInstance().dispose();
      ApiService.getInstance();
    },
    createHttpClient: (_) => _FakeHttpClient(handler),
  );
}

/// Answers the requests of [HouseholdUpdateCubit.refresh] with one shopping
/// list, tag, category and expense category, each named [name]
(int, String) _household(String path, String name) => switch (path) {
      '/household/1' => (
          200,
          jsonEncode({'id': 1, 'name': 'Home $name'})
        ),
      '/household/1/shoppinglist' => (
          200,
          jsonEncode([
            {'id': 1, 'name': name}
          ])
        ),
      '/household/1/tag' => (
          200,
          jsonEncode([
            {'id': 1, 'name': name}
          ])
        ),
      '/household/1/category' => (
          200,
          jsonEncode([
            {'id': 1, 'name': name, 'ordering': 0}
          ])
        ),
      '/household/1/expense/categories' => (
          200,
          jsonEncode([
            {'id': 1, 'name': name}
          ])
        ),
      _ => (404, ''),
    };

/// A shopping list item as the server sends it
Map<String, dynamic> _item(int id, String name, [Map? category]) => {
      'id': id,
      'name': name,
      'description': '',
      'ordering': 0,
      'default': false,
      if (category != null) 'category': category,
    };

void expectContent(HouseholdUpdateState state, String name) {
  expect(state.name, 'Home $name');
  expect(state.shoppingLists.map((e) => e.name), [name]);
  expect(state.tags.map((e) => e.name), [name]);
  expect(state.categories.map((e) => e.name), [name]);
  expect(state.expenseCategories.map((e) => e.name), [name]);
}

void main() {
  const household = Household(id: 1, name: 'Home');

  setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

  tearDown(() => ApiService.getInstance().dispose());

  test('a failed reload keeps the lists that are shown', () async {
    var fail = false;
    _useHandler((method, path) async =>
        fail ? (401, '') : _household(path, 'Groceries'));
    final cubit = HouseholdUpdateCubit(household);
    addTearDown(cubit.close);

    await cubit.refresh();
    expectContent(cubit.state, 'Groceries');

    // For example while the session token is refreshed
    fail = true;
    await cubit.refresh();
    expectContent(cubit.state, 'Groceries');
    expect(cubit.state, isNot(isA<LoadingHouseholdUpdateState>()));
  });

  test('an older reload that finishes last does not overwrite a newer one',
      () async {
    final slow = Completer<void>();
    final calls = <String, int>{};
    _useHandler((method, path) async {
      // The first request of each path belongs to the reload started by the
      // constructor, which answers last
      final call = calls[path] = (calls[path] ?? 0) + 1;
      if (call == 1) {
        await slow.future;

        return _household(path, 'Old');
      }

      return _household(path, 'New');
    });
    final cubit = HouseholdUpdateCubit(household);
    addTearDown(cubit.close);

    await cubit.refresh();
    expectContent(cubit.state, 'New');

    slow.complete();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expectContent(cubit.state, 'New');
  });

  test('quick saves of a list cause one reload after the last one', () async {
    final answers = [Completer<int>(), Completer<int>()];
    var saves = 0;
    var reloads = 0;
    _useHandler((method, path) async {
      if (method == 'POST') return (await answers[saves++].future, '');
      if (path == '/household/1/shoppinglist') reloads++;

      return _household(path, 'Groceries');
    });
    final cubit = HouseholdUpdateCubit(household);
    addTearDown(cubit.close);
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));
    Future<bool> hide(List<int> ids) => cubit.updateShoppingList(
          ShoppingList(id: 1, name: 'Groceries', hiddenCategories: ids),
          updateHiddenCategories: true,
        );
    List<int> hidden() => cubit.state.shoppingLists.single.hiddenCategories;

    await cubit.refresh();
    final first = hide([1]);
    final second = hide([1, 2]);

    // A reload during the saves does not bring back the old list
    await cubit.refresh();
    expect(hidden(), [1, 2]);
    await settle();
    // the second save waits for the first one
    expect(saves, 1);
    reloads = 0;

    answers[0].complete(200);
    expect(await first, isTrue);
    await settle();
    expect(saves, 2);
    expect(reloads, 0);
    expect(hidden(), [1, 2]);

    // The failed save is reverted by the reload
    answers[1].complete(500);
    expect(await second, isFalse);
    await settle();
    expect(reloads, 1);
    expect(hidden(), isEmpty);
  });

  test('switching on the shared list switches off the previous one at once',
      () async {
    final answer = Completer<int>();
    final lists = [
      {'id': 1, 'name': 'Groceries', 'show_in_all': true},
      {'id': 2, 'name': 'Drugstore'},
    ];
    _useHandler((method, path) async {
      if (method == 'POST') return (await answer.future, '');
      if (path == '/household/1/shoppinglist') {
        return (200, jsonEncode(lists));
      }

      return _household(path, 'Groceries');
    });
    final cubit = HouseholdUpdateCubit(household);
    addTearDown(cubit.close);
    List<bool> shared() =>
        cubit.state.shoppingLists.map((e) => e.showInAll).toList();

    await cubit.refresh();
    expect(shared(), [true, false]);
    final save = cubit.updateShoppingList(
      cubit.state.shoppingLists[1].copyWith(showInAll: true),
      updateShowInAll: true,
    );

    // shown before the server answers, without a moment with two shared lists
    expect(shared(), [false, true]);
    // the server switched off the first list as well
    lists[0]['show_in_all'] = false;
    lists[1]['show_in_all'] = true;
    answer.complete(200);
    expect(await save, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(shared(), [false, true]);
  });

  test('the Omni list stays first when lists are moved or sorted', () async {
    _useHandler((method, path) async {
      if (method == 'POST') return (200, '');
      if (path == '/household/1/shoppinglist') {
        return (
          200,
          jsonEncode([
            {'id': 1, 'name': 'Groceries'},
            {'id': 2, 'name': 'Omni', 'show_in_all': true},
            {'id': 3, 'name': 'Drugstore'},
          ])
        );
      }

      return _household(path, 'Groceries');
    });
    final cubit = HouseholdUpdateCubit(household);
    addTearDown(cubit.close);
    List<int?> ids() => cubit.state.shoppingLists.map((e) => e.id).toList();
    await cubit.refresh();

    // the indices count the lists after the Omni list
    final moved = cubit.reorderShoppingList(1, 0, omniFirst: true);
    expect(ids(), [2, 3, 1]);
    await moved;

    await cubit.refresh();
    final sorted = cubit.sortShoppingListsAlphabetically(omniFirst: true);
    expect(ids(), [2, 3, 1]);
    await sorted;
  });

  test('a save without the flag keeps the shared list', () async {
    _useHandler((method, path) async {
      if (method == 'POST') return (200, '');
      if (path == '/household/1/shoppinglist') {
        return (
          200,
          jsonEncode([
            {'id': 1, 'name': 'Groceries', 'show_in_all': true},
            {'id': 2, 'name': 'Drugstore'},
          ])
        );
      }

      return _household(path, 'Groceries');
    });
    final cubit = HouseholdUpdateCubit(household);
    addTearDown(cubit.close);
    await cubit.refresh();

    final save = cubit.updateShoppingList(
      cubit.state.shoppingLists[1].copyWith(name: 'Pharmacy'),
    );

    expect(cubit.state.shoppingLists.map((e) => e.showInAll), [true, false]);
    await save;
  });

  test('a reload that finishes after closing does not emit', () async {
    final slow = Completer<void>();
    _useHandler((method, path) async {
      await slow.future;

      return _household(path, 'Groceries');
    });
    // The constructor also loads the supported languages, which answer after
    // closing as well
    final cubit = HouseholdUpdateCubit(household);
    final pending = cubit.refresh();

    await cubit.close();
    slow.complete();

    await expectLater(pending, completes);
  });

  group('Omni list', () {
    List<String> posts = [];
    late HouseholdUpdateCubit cubit;

    setUp(() async {
      posts = [];
      _useHandler((method, path) async {
        if (method == 'POST') {
          posts.add(path);
          return (200, '{}');
        }
        if (path == '/household/1/shoppinglist') {
          return (
            200,
            jsonEncode([
              {
                'id': 1,
                'name': 'Groceries',
                'items': [
                  _item(10, 'Bread', {'id': 5, 'name': 'Bakery'}),
                  _item(11, 'Batteries'),
                ],
              },
              {
                'id': 2,
                'name': 'Omni',
                'show_in_all': true,
                'items': [
                  _item(20, 'Milk'),
                ],
              },
            ])
          );
        }

        return _household(path, 'Groceries');
      });
      cubit = HouseholdUpdateCubit(household);
      await cubit.refresh();
    });

    tearDown(() => cubit.close());

    test('hiding a category sends the single command and removes its items',
        () async {
      final save = cubit.setCategoryHidden(
        cubit.state.shoppingLists[0],
        const Category(id: 5, name: 'Bakery'),
        true,
      );

      // shown before the server answers
      final shown = cubit.state.shoppingLists[0];
      expect(shown.hiddenCategories, [5]);
      expect(shown.items.map((e) => e.name), ['Batteries']);
      expect(await save, isTrue);
      expect(posts, ['/shoppinglist/1/category/5/hidden']);
    });

    test('showing a category again keeps the items', () async {
      final save = cubit.setCategoryHidden(
        cubit.state.shoppingLists[0].copyWith(hiddenCategories: [5]),
        const Category(id: 5, name: 'Bakery'),
        false,
      );

      expect(cubit.state.shoppingLists[0].items, hasLength(2));
      expect(await save, isTrue);
      expect(posts, ['/shoppinglist/1/category/5/hidden']);
    });

    test('hiding the Omni list sends the single command and removes its items',
        () async {
      final save =
          cubit.setOmniListHidden(cubit.state.shoppingLists[1], true);

      final shown = cubit.state.shoppingLists[1];
      expect(shown.hidden, isTrue);
      expect(shown.items, isEmpty);
      expect(await save, isTrue);
      expect(posts, ['/shoppinglist/2/hidden']);
    });
  });
}

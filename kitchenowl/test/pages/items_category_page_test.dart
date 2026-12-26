import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/pages/items_category_page.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

typedef _Handler = (int, String) Function(
  String method,
  String path,
  String body,
);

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
  final List<int> _body = [];

  _FakeRequest(this.handler, this.method, this.path);

  @override
  final HttpHeaders headers = _FakeHeaders();

  @override
  Future<void> addStream(Stream<List<int>> stream) =>
      stream.forEach(_body.addAll);

  @override
  Future<HttpClientResponse> close() async {
    final (status, body) = handler(method, path, utf8.decode(_body));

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

/// Recreates the [ApiService] so that it uses [client]
void _useHttpClient(HttpClient client) {
  HttpOverrides.runZoned(
    () {
      ApiService.getInstance().dispose();
      ApiService.getInstance();
    },
    createHttpClient: (_) => client,
  );
}

void main() {
  const frozen = Category(id: 2, name: 'Frozen');

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The widgets read App settings; errors of platform plugins which are not
    // available in tests are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  testWidgets('selected items are moved, failed ones stay selected',
      (tester) async {
    final requests = <String, Object?>{};
    _useHttpClient(_FakeHttpClient((method, path, body) {
      requests[path] = jsonDecode(body);

      return (path == '/item/2' ? 500 : 200, '{}');
    }));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
          flutter_l10n.GlobalMaterialLocalizations.delegate,
          TypedLocaleDelegate(),
        ],
        supportedLocales:
            const [Locale('en')] + AppLocalizations.supportedLocales,
        home: const ItemsCategoryPage<Item>(
          items: [
            Item(id: 1, name: 'Peas'),
            Item(id: 2, name: 'Spinach'),
            Item(id: 3, name: 'Salt'),
          ],
          categories: [frozen],
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();

    await tester.tap(find.text('Peas'));
    await tester.tap(find.text('Spinach'));
    await tester.pump();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.text('Change category'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Frozen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('all shopping lists'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Change category'),
    ));
    await tester.pumpAndSettle();

    expect(requests.keys, ['/item/1', '/item/2']);
    expect((requests['/item/1'] as Map)['category']['id'], 2);
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('1 item could not be moved'), findsOneWidget);
    // Let the snack bar close
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

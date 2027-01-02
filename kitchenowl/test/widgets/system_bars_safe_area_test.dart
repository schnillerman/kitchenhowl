import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/auth_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/recipe.dart';
import 'package:kitchenowl/models/user.dart';
import 'package:kitchenowl/pages/recipe_cooking_page.dart';
import 'package:kitchenowl/pages/recipe_page.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

const _width = 400.0;
const _height = 800.0;
const _statusBar = 24.0;
const _navigationBar = 48.0;

const _user = User(id: 1, name: 'Self', username: 'self');

/// A signed in user, without any server connection
class _AuthCubit extends Cubit<AuthState> implements AuthCubit {
  _AuthCubit() : super(const Authenticated(_user));

  @override
  User? getUser() => _user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Answers the request for [_recipe] and all other requests of the
/// [ApiService] with an error, so the pages work with the data they are given
class _FakeHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeRequest(method, url);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeRequest implements HttpClientRequest {
  @override
  final String method;

  final Uri url;

  _FakeRequest(this.method, this.url);

  @override
  final HttpHeaders headers = _FakeHeaders();

  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.drain<void>();

  @override
  Future<HttpClientResponse> close() async {
    // The recipe page leaves the page if its recipe cannot be loaded
    if (method == 'GET' && url.path.endsWith('/recipe/${_recipe.id}')) {
      return _FakeResponse(
        utf8.encode(jsonEncode(_recipe.toJsonWithId())),
        200,
      );
    }
    return _FakeResponse(utf8.encode(''), 400);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  final List<int> bytes;

  @override
  final int statusCode;

  _FakeResponse(this.bytes, this.statusCode);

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

/// Recreates the [ApiService] so that it uses the [_FakeHttpClient]
void _useFakeHttpClient() {
  HttpOverrides.runZoned(
    () {
      ApiService.getInstance().dispose();
      ApiService.getInstance();
    },
    createHttpClient: (_) => _FakeHttpClient(),
  );
}

/// A recipe whose description is much longer than the screen
final _recipe = Recipe(
  id: 1,
  name: 'Soup',
  description: [
    for (int i = 1; i <= 40; i++) 'Step $i: stir the soup.',
  ].join('\n\n'),
);

void main() {
  const wakelockChannel =
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle';

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The recipe page reads App.isOffline, which needs an App instance. Its
    // cubits try to use platform plugins which are not available in tests,
    // these errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  setUp(() {
    // The cooking view keeps the screen on, there is no platform in tests.
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMessageHandler(
          wakelockChannel,
          (_) async => const StandardMessageCodec().encodeMessage(<Object?>[]),
        );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMessageHandler(wakelockChannel, null);
  });

  /// Shows [home] like the app does: edge to edge with a status bar and a
  /// navigation bar, all routes inside [SystemBarsSafeArea]
  Future<void> pumpApp(
    WidgetTester tester,
    Widget home, {
    FakeViewPadding padding = const FakeViewPadding(
      top: _statusBar,
      bottom: _navigationBar,
    ),
    Size size = const Size(_width, _height),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    final auth = _AuthCubit();
    addTearDown(auth.close);

    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
            flutter_l10n.GlobalMaterialLocalizations.delegate,
            TypedLocaleDelegate(),
          ],
          supportedLocales:
              const [Locale('en')] + AppLocalizations.supportedLocales,
          builder: (context, child) => SystemBarsSafeArea(child: child!),
          home: home,
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();
  }

  /// A long page which adds no inset of its own, like a page that forgets it
  Widget longPage({bool withInset = false}) => Scaffold(
        body: CustomScrollView(
          slivers: [
            const SliverAppBar(pinned: true, title: Text('Title')),
            SliverList(
              delegate: SliverChildListDelegate([
                for (int i = 0; i < 50; i++)
                  SizedBox(height: 40, child: Text('Entry $i')),
              ]),
            ),
            if (withInset) const SliverBottomInset(),
          ],
        ),
      );

  Future<void> scrollToEnd(WidgetTester tester) async {
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CustomScrollView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    for (int i = 0; i < 3; i++) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
    }
    expect(position.maxScrollExtent, greaterThan(0));
  }

  testWidgets('a page without an inset of its own ends above the bar',
      (tester) async {
    await pumpApp(tester, longPage());

    // Nothing of the page is drawn behind the navigation bar, not even while
    // scrolling
    expect(
      tester.getRect(find.byType(CustomScrollView)).bottom,
      _height - _navigationBar,
    );
    await scrollToEnd(tester);
    expect(
      tester.getRect(find.text('Entry 49')).bottom,
      lessThanOrEqualTo(_height - _navigationBar),
    );
  });

  testWidgets('the inset of a page is not added twice', (tester) async {
    await pumpApp(tester, longPage(withInset: true));
    await scrollToEnd(tester);

    // An empty sliver counts as offstage
    final inset = tester.getSize(find.descendant(
      of: find.byType(SliverBottomInset, skipOffstage: false),
      matching: find.byType(SizedBox, skipOffstage: false),
      skipOffstage: false,
    ));
    expect(inset.height, 0);
    expect(
      tester.getRect(find.text('Entry 49')).bottom,
      _height - _navigationBar,
    );
  });

  testWidgets('the app bar still draws behind the status bar', (tester) async {
    await pumpApp(tester, longPage());

    expect(tester.getRect(find.byType(AppBar)).top, 0);
    expect(
      tester.getRect(find.text('Title')).top,
      greaterThanOrEqualTo(_statusBar),
    );
    await scrollToEnd(tester);
    // The pinned app bar keeps the entries below the status bar
    expect(
      tester.getRect(find.byType(AppBar)).bottom,
      greaterThanOrEqualTo(_statusBar + kToolbarHeight),
    );
  });

  testWidgets('a bottom sheet ends above the bar', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [Text('Sheet entry')],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.byType(BottomSheet)).bottom,
      lessThanOrEqualTo(_height - _navigationBar),
    );
    expect(
      tester.getRect(find.text('Sheet entry')).bottom,
      lessThanOrEqualTo(_height - _navigationBar),
    );
  });

  testWidgets('a navigation bar at the side in landscape stays free',
      (tester) async {
    await pumpApp(
      tester,
      longPage(),
      size: const Size(_height, _width),
      padding: const FakeViewPadding(top: _statusBar, right: _navigationBar),
    );

    expect(
      tester.getRect(find.byType(CustomScrollView)).right,
      _height - _navigationBar,
    );
  });

  testWidgets(
    'other platforms keep their layout',
    (tester) async {
      await pumpApp(tester, longPage(withInset: true));
      await scrollToEnd(tester);

      expect(tester.getRect(find.byType(CustomScrollView)).bottom, _height);
      final inset = tester.getSize(find.descendant(
        of: find.byType(SliverBottomInset),
        matching: find.byType(SizedBox),
      ));
      expect(inset.height, _navigationBar);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('the recipe description ends above the bar', (tester) async {
    _useFakeHttpClient();
    await pumpApp(tester, RecipePage(recipe: _recipe));

    expect(
      find.text('Step 1: stir the soup.', findRichText: true),
      findsOneWidget,
    );
    // The description scrolls only above the navigation bar
    expect(
      tester.getRect(find.byType(CustomScrollView).first).bottom,
      _height - _navigationBar,
    );
    await scrollToEnd(tester);
    expect(
      tester
          .getRect(find.text('Step 40: stir the soup.', findRichText: true))
          .bottom,
      lessThanOrEqualTo(_height - _navigationBar),
    );
  });

  testWidgets('the controls of the cooking view stay above the bar',
      (tester) async {
    await pumpApp(tester, RecipeCookingPage(recipe: _recipe));

    final next = tester.getRect(find.byType(ElevatedButton));
    expect(next.bottom, lessThanOrEqualTo(_height - _navigationBar));
    // The inset is not added twice by the SafeArea of the page
    expect(next.bottom, greaterThan(_height - 2 * _navigationBar));
    expect(
      tester.getRect(find.byType(CloseButton)).bottom,
      lessThanOrEqualTo(_height - _navigationBar),
    );
  });
}

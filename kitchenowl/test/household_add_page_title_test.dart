import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/auth_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/user.dart';
import 'package:kitchenowl/pages/household_add_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

import 'fake_http_client.dart';

const _user = User(id: 1, name: 'Self', username: 'self');

/// A signed in user
class _AuthCubit extends Cubit<AuthState> implements AuthCubit {
  _AuthCubit() : super(const Authenticated(_user));

  @override
  User? getUser() => _user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The page reads App.isOffline, which needs an App instance. Its cubits
    // try to use platform plugins which are not available in tests, these
    // errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  Finder appBarText(String text) => find.descendant(
        of: find.byType(AppBar),
        matching: find.text(text),
      );

  testWidgets('the page names the household once it was created',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useHttpClient(FakeHttpClient((method, path, body) {
      if (method == 'POST' && path == '/household') {
        return (200, jsonEncode({'id': 1, 'name': jsonDecode(body)['name']}));
      }
      if (method == 'POST' && path == '/household/1') return (200, '{}');

      return (404, '{}');
    }));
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
          home: const HouseholdAddPage(),
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();
    expect(appBarText('New household'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Home');
    await tester.pump();
    // The title changes only with the creation, not while typing
    expect(appBarText('New household'), findsOneWidget);
    await tester.tap(find.widgetWithText(LoadingElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    expect(appBarText('New household'), findsNothing);
    expect(appBarText('Household: Home'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Cottage');
    await tester.pump();
    expect(appBarText('Household: Home'), findsOneWidget);
    await tester.tap(find.widgetWithText(LoadingElevatedButton, 'Save'));
    await tester.pumpAndSettle();

    expect(appBarText('Household: Cottage'), findsOneWidget);
  });
}

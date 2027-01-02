import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';
import 'package:kitchenowl/cubits/settings_cubit.dart';
import 'package:kitchenowl/cubits/shoppinglist_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/household_page/shoppinglist.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:kitchenowl/widgets/shared_list_marker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

class _ShoppinglistCubit extends Cubit<ShoppinglistCubitState>
    implements ShoppinglistCubit {
  _ShoppinglistCubit(super.initialState);

  @override
  String get query => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SettingsCubit extends Cubit<SettingsState> implements SettingsCubit {
  _SettingsCubit() : super(const SettingsState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const groceries = ShoppingList(id: 1, name: 'Groceries', isDefault: true);
  const omni = ShoppingList(id: 2, name: 'Omni', showInAll: true);
  const health = <String, dynamic>{
    'version': 1,
    'min_frontend_version': 1,
    'shoppinglist_omni': true,
  };

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The page reads App.settings and App.isOffline, which need an App
    // instance. Its cubits try to use platform plugins which are not available
    // in tests, these errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  setUp(() {
    // the page releases the wake lock when it is closed
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
      (_) async => const StandardMessageCodec().encodeMessage(<Object?>[null]),
    );
  });

  tearDown(() {
    ApiService.setServerInfoForTesting(null);
    ApiService.setStoredServerInfoForTesting(null);
  });

  Future<void> showPage(WidgetTester tester) async {
    final cubit = _ShoppinglistCubit(ShoppinglistCubitState(
      shoppinglists: const {1: groceries, 2: omni},
      selectedShoppinglistId: 1,
    ));
    final settings = _SettingsCubit();
    final serverInfo = ServerInfoCubit()..updateState();
    addTearDown(cubit.close);
    addTearDown(settings.close);
    addTearDown(serverInfo.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ShoppinglistCubit>.value(value: cubit),
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<ServerInfoCubit>.value(value: serverInfo),
        ],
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
          home: const Scaffold(body: ShoppinglistPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectOmniFirstAsSymbol(WidgetTester tester) {
    expect(find.text('Omni'), findsNothing);
    expect(
      tester.getTopLeft(find.byIcon(sharedListIcon)).dx,
      lessThan(tester.getTopLeft(find.text('Groceries')).dx),
    );
  }

  testWidgets('offline, the stored answer keeps the Omni list first',
      (tester) async {
    ApiService.setStoredServerInfoForTesting(health);
    await showPage(tester);

    expectOmniFirstAsSymbol(tester);
  });

  testWidgets('a late answer updates the page', (tester) async {
    await showPage(tester);
    expect(find.text('Omni'), findsOneWidget);

    ApiService.setServerInfoForTesting(health);
    await tester.pumpAndSettle();

    expectOmniFirstAsSymbol(tester);
  });

  testWidgets('an old server has no Omni list, whatever was stored',
      (tester) async {
    ApiService.setStoredServerInfoForTesting(health);
    ApiService.setServerInfoForTesting(const {
      'version': 1,
      'min_frontend_version': 1,
    });
    await showPage(tester);

    expect(find.text('Omni'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_page.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:kitchenowl/widgets/shared_list_marker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

/// Records the changes the page asks for instead of sending them
class _HouseholdUpdateCubit extends Cubit<HouseholdUpdateState>
    implements HouseholdUpdateCubit {
  final List<String> calls = [];

  _HouseholdUpdateCubit(super.initialState);

  @override
  Future<bool> setOmniListHidden(ShoppingList shoppingList, bool hidden) async {
    calls.add('${hidden ? 'hide' : 'show'} ${shoppingList.id}');
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const groceries = ShoppingList(id: 1, name: 'Groceries', isDefault: true);
  const omni = ShoppingList(
    id: 2,
    name: 'Omni',
    showInAll: true,
    items: [
      ShoppinglistItem(id: 10, name: 'Milk'),
      ShoppinglistItem(id: 11, name: 'Soap'),
    ],
  );

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The page reads App.serverInfo, which needs an App instance. Its cubits
    // try to use platform plugins which are not available in tests, these
    // errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  setUp(() => ApiService.setServerInfoForTesting(const {
        'version': 1,
        'min_frontend_version': 1,
        'shoppinglist_default': true,
        'shoppinglist_show_in_all': true,
        'shoppinglist_omni': true,
      }));
  tearDown(() => ApiService.setServerInfoForTesting(null));

  Future<_HouseholdUpdateCubit> showPage(
    WidgetTester tester,
    List<ShoppingList> shoppingLists,
  ) async {
    final cubit = _HouseholdUpdateCubit(
      HouseholdUpdateState(shoppingLists: shoppingLists),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<HouseholdUpdateCubit>.value(
        value: cubit,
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
          home: const HouseholdSettingsShoppinglistPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return cubit;
  }

  Finder omniSwitch() => find.descendant(
        of: find.byKey(const Key('omniShown')),
        matching: find.byType(Switch),
      );

  testWidgets('hiding the Omni list asks first and names its items',
      (tester) async {
    final cubit = await showPage(tester, const [groceries, omni]);

    expect(
      find.textContaining('Hiding the Omni list removes its items. '
          'They stay in the recently used items.'),
      findsOneWidget,
    );
    // the switch is part of the card of the Omni list
    expect(
      find.descendant(
        of: find.widgetWithIcon(ListTile, sharedListIcon),
        matching: find.byType(Switch),
      ),
      findsOneWidget,
    );
    await tester.tap(omniSwitch());
    await tester.pumpAndSettle();
    expect(find.text('Hiding the Omni list removes its 2 items.'),
        findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(cubit.calls, isEmpty);

    await tester.tap(omniSwitch());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(cubit.calls, ['hide 2']);
  });

  testWidgets('an empty Omni list is hidden without asking', (tester) async {
    final cubit =
        await showPage(tester, [groceries, omni.copyWith(items: const [])]);

    await tester.tap(omniSwitch());
    await tester.pumpAndSettle();

    expect(find.byType(KitchenOwlAlertDialog), findsNothing);
    expect(cubit.calls, ['hide 2']);
  });

  testWidgets('a hidden Omni list is shown again', (tester) async {
    final cubit =
        await showPage(tester, [groceries, omni.copyWith(hidden: true)]);

    expect(find.textContaining('Hidden'), findsOneWidget);
    await tester.tap(omniSwitch());
    await tester.pumpAndSettle();

    expect(cubit.calls, ['show 2']);
  });

  testWidgets('the switch is locked while the Omni list is the default',
      (tester) async {
    final cubit = await showPage(tester, [
      groceries.copyWith(isDefault: false),
      omni.copyWith(isDefault: true),
    ]);

    expect(tester.widget<Switch>(omniSwitch()).onChanged, isNull);
    expect(find.textContaining('cannot be hidden'), findsOneWidget);
    await tester.tap(omniSwitch());
    await tester.pumpAndSettle();
    expect(cubit.calls, isEmpty);
  });

  testWidgets('the Omni list is first, shown as its symbol and explained',
      (tester) async {
    await showPage(tester, const [groceries, omni]);

    expect(find.text('Omni'), findsNothing);
    expect(find.byTooltip('Omni'), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(sharedListIcon)).semanticLabel,
      'Omni',
    );
    expect(
      find.textContaining('Items in this list are shown in all shopping lists.'),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byIcon(sharedListIcon)).dy,
      lessThan(tester.getTopLeft(find.text('Groceries')).dy),
    );
  });

  testWidgets('the Omni list has no drag handle', (tester) async {
    ApiService.setServerInfoForTesting(const {
      'version': 1,
      'min_frontend_version': 1,
      'shoppinglist_ordering': true,
      'shoppinglist_omni': true,
    });
    await showPage(tester, const [groceries, omni]);

    // only the other list can be dragged
    expect(find.byIcon(Icons.drag_handle), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Groceries'),
        matching: find.byIcon(Icons.drag_handle),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the Omni list cannot be renamed, deleted or get locations',
      (tester) async {
    await showPage(tester, const [groceries, omni]);

    await tester.tap(find.byIcon(sharedListIcon));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ActionChip, 'Rename'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Delete'), findsNothing);
    expect(find.widgetWithIcon(ActionChip, Icons.location_on_rounded),
        findsNothing);
    expect(find.byKey(const Key('showInAll')), findsNothing);
  });
}

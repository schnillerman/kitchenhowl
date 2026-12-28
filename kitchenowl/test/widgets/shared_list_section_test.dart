import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/enums/shoppinglist_sorting.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/shopping_list/sliver_shopinglist_item_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

void main() {
  const bakery = Category(id: 1, name: 'Bakery');
  const drugstore = Category(id: 2, name: 'Drugstore');

  // hides the drugstore category
  const groceries = ShoppingList(
    id: 1,
    name: 'Groceries',
    hiddenCategories: [2],
    items: [ShoppinglistItem(id: 9, name: 'Milk')],
  );
  const everywhere = ShoppingList(
    id: 2,
    name: 'Everywhere',
    showInAll: true,
    items: [
      ShoppinglistItem(id: 10, name: 'Bread', category: bakery),
      ShoppinglistItem(id: 11, name: 'Soap', category: drugstore),
      ShoppinglistItem(id: 12, name: 'Batteries'),
    ],
  );

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The view reads App.settings, which needs an App instance. Its cubits try
    // to use platform plugins which are not available in tests, these errors
    // are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  Future<List<String>> showView(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    List<ShoppingList> sharedLists = const [everywhere],
    ShoppinglistSorting sorting = ShoppinglistSorting.alphabetical,
  }) async {
    final pressed = <String>[];
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
        flutter_l10n.GlobalMaterialLocalizations.delegate,
        TypedLocaleDelegate(),
      ],
      supportedLocales: const [Locale('en')] + AppLocalizations.supportedLocales,
      home: Scaffold(
        body: CustomScrollView(slivers: [
          SliverShopinglistItemView(
            shoppingList: groceries,
            categories: const [bakery, drugstore],
            sorting: sorting,
            isLoading: false,
            selectedListItems: const [],
            sharedLists: sharedLists,
            onPressed: Nullable((item) => pressed.add('own ${item.name}')),
            onSharedPressed: (shared, item) =>
                pressed.add('${shared.name} ${item.name}'),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    return pressed;
  }

  testWidgets('the shared items get a section of their own', (tester) async {
    await showView(tester);

    expect(find.text('Available everywhere (Everywhere)'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Bread'), findsOneWidget);
    expect(find.text('Batteries'), findsOneWidget);
    // the shown list hides the drugstore category
    expect(find.text('Soap'), findsNothing);
  });

  testWidgets('the section follows the categories of the shown list',
      (tester) async {
    await showView(tester, sorting: ShoppinglistSorting.category);

    expect(find.text('Available everywhere (Everywhere)'), findsOneWidget);
    expect(find.text('Bakery'), findsOneWidget);
    expect(find.text('Drugstore'), findsNothing);
    expect(find.text('Soap'), findsNothing);
  });

  testWidgets('a shared item is checked off on the shared list',
      (tester) async {
    final pressed = await showView(tester);

    await tester.tap(find.text('Bread'));
    await tester.tap(find.text('Milk'));

    expect(pressed, ['Everywhere Bread', 'own Milk']);
  });

  testWidgets('no section without shared lists', (tester) async {
    await showView(tester, sharedLists: const []);

    expect(find.textContaining('Available everywhere'), findsNothing);
    expect(find.text('Bread'), findsNothing);
  });

  testWidgets('the section is named in German', (tester) async {
    await showView(tester, locale: const Locale('de'));

    expect(find.text('Überall erhältlich (Everywhere)'), findsOneWidget);
  });
}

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
import 'package:kitchenowl/widgets/shared_list_marker.dart';
import 'package:kitchenowl/widgets/shopping_item.dart';
import 'package:kitchenowl/widgets/shopping_list/shopping_list_choice_chip.dart';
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
    List<ShoppingList> sharedLists = const [everywhere],
    ShoppinglistSorting sorting = ShoppinglistSorting.alphabetical,
  }) async {
    final pressed = <String>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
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

  bool marked(WidgetTester tester, String name) => tester
      .widgetList(find.descendant(
        of: find.widgetWithText(ShoppingItemWidget<ShoppinglistItem>, name),
        matching: find.byIcon(sharedListIcon),
      ))
      .isNotEmpty;

  testWidgets('the shared items are marked among the own ones',
      (tester) async {
    await showView(tester);

    expect(find.textContaining('Available everywhere'), findsNothing);
    expect(marked(tester, 'Milk'), isFalse);
    expect(marked(tester, 'Bread'), isTrue);
    expect(marked(tester, 'Batteries'), isTrue);
    // the shown list hides the drugstore category
    expect(find.text('Soap'), findsNothing);
  });

  testWidgets('screen readers hear which items are shared', (tester) async {
    final semantics = tester.ensureSemantics();
    await showView(tester);

    expect(
      tester.getSemantics(find.text('Bread')).hint,
      'Available everywhere (Everywhere)',
    );
    expect(tester.getSemantics(find.text('Milk')).hint, isEmpty);
    semantics.dispose();
  });

  testWidgets('the shared items are in the categories of the shown list',
      (tester) async {
    await showView(tester, sorting: ShoppinglistSorting.category);

    expect(find.text('Bakery'), findsOneWidget);
    // Milk and Batteries have no category, they share one heading
    expect(find.text('Uncategorized'), findsOneWidget);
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

  testWidgets('no shared items without shared lists', (tester) async {
    await showView(tester, sharedLists: const []);

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Bread'), findsNothing);
  });

  testWidgets('the chip of the shared list only differs by its symbol',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(children: [
          ShoppingListChoiceChip(shoppingList: groceries),
          ShoppingListChoiceChip(shoppingList: everywhere),
        ]),
      ),
    ));

    final chips =
        tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect(chips.first.avatar, isNull);
    expect((chips.last.avatar as Icon).icon, sharedListIcon);
    expect(chips.last.backgroundColor, chips.first.backgroundColor);
    expect(chips.last.selectedColor, chips.first.selectedColor);
  });

  testWidgets('the chip of the Omni list shows its symbol and item count',
      (tester) async {
    // A chip without callback is disabled and shows no tooltip
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(children: [
          ShoppingListChoiceChip(
            shoppingList: everywhere,
            symbolOnly: true,
            onSelected: (_) {},
          ),
        ]),
      ),
    ));

    expect(tester.widget<ChoiceChip>(find.byType(ChoiceChip)).avatar, isNull);
    expect(find.textContaining('Everywhere'), findsNothing);
    expect(find.text(' (3)'), findsOneWidget);
    expect(find.byTooltip('Everywhere'), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(sharedListIcon)).semanticLabel,
      'Everywhere',
    );
  });
}

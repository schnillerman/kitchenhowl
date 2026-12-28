import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_categories_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

/// Records the changes the page asks for instead of sending them
class _HouseholdUpdateCubit extends Cubit<HouseholdUpdateState>
    implements HouseholdUpdateCubit {
  final List<String> calls = [];

  _HouseholdUpdateCubit(super.initialState);

  @override
  Future<bool> addCategory(String name) async {
    calls.add('add $name');
    return true;
  }

  @override
  Future<bool> updateCategory(Category category) async {
    calls.add('rename ${category.id} ${category.name}');
    return true;
  }

  @override
  Future<bool> deleteCategory(Category category) async {
    calls.add('delete ${category.id}');
    return true;
  }

  @override
  Future<bool> updateShoppingList(
    ShoppingList shoppingList, {
    bool updateLocations = false,
    bool updateCategoryOrdering = false,
    bool updateHiddenCategories = false,
    bool updateShowInAll = false,
  }) async {
    if (updateHiddenCategories) {
      calls.add('hidden ${shoppingList.hiddenCategories}');
    }
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const bakery = Category(id: 1, name: 'Bakery');
  const tools = Category(id: 2, name: 'Tools');

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The page reads App.isOffline and App.serverInfo, which need an App
    // instance. Its cubits try to use platform plugins which are not
    // available in tests, these errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  Future<_HouseholdUpdateCubit> showPage(WidgetTester tester) async {
    final cubit = _HouseholdUpdateCubit(const HouseholdUpdateState(
      categories: [bakery, tools],
      shoppingLists: [
        ShoppingList(id: 7, name: 'Groceries', hiddenCategories: [2]),
      ],
    ));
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
          home: const HouseholdSettingsShoppinglistCategoriesPage(
            shoppingListId: 7,
          ),
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();

    return cubit;
  }

  Future<void> enterName(WidgetTester tester, String name) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(TextDialog),
        matching: find.byType(TextField),
      ),
      name,
    );
    await tester.pump();
  }

  testWidgets('a new category is added to the household', (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.add));
    await tester.pumpAndSettle();
    expect(find.textContaining('shown in all shopping lists'), findsOneWidget);
    await enterName(tester, ' Spices ');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['add Spices']);
  });

  testWidgets('adding a hidden category by name shows it again',
      (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.add));
    await tester.pumpAndSettle();
    await enterName(tester, 'tools');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['hidden []']);
  });

  testWidgets('renaming warns that all lists change', (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.text('Bakery'));
    await tester.pumpAndSettle();
    expect(find.textContaining('changes all shopping lists'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'Rename'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('applies to all shopping lists'),
      findsOneWidget,
    );
    await enterName(tester, 'Bread');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['rename 1 Bread']);
  });

  testWidgets('deleting warns that all lists change', (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.text('Bakery'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Delete'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('removed from all shopping lists'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['delete 1']);
  });

  testWidgets('cancelling the deletion keeps the category', (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.text('Bakery'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(cubit.calls, isEmpty);
  });
}

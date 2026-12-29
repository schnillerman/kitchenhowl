import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_categories_page.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:kitchenowl/widgets/dismissible_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reorderables/reorderables.dart';
import 'package:world_countries/world_countries.dart';

/// Records the changes the page asks for instead of sending them
class _HouseholdUpdateCubit extends Cubit<HouseholdUpdateState>
    implements HouseholdUpdateCubit {
  final List<String> calls = [];

  _HouseholdUpdateCubit(super.initialState);

  /// A change of the cubit, for example by a reload, that the page has not
  /// been rebuilt for yet
  void change(HouseholdUpdateState state) => emit(state);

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
    if (updateCategoryOrdering) {
      calls.add('order ${shoppingList.categoryOrdering}');
    }
    if (updateHiddenCategories) {
      calls.add('hidden ${shoppingList.hiddenCategories}');
    }
    return true;
  }

  @override
  Future<bool> setCategoryHidden(
    ShoppingList shoppingList,
    Category category,
    bool hidden,
  ) async {
    calls.add('${hidden ? 'hide' : 'show'} ${category.id}');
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

  Future<_HouseholdUpdateCubit> showPage(
    WidgetTester tester, {
    List<Category> categories = const [bakery, tools],
    List<int> categoryOrdering = const [],
    List<int> hiddenCategories = const [2],
    List<ShoppinglistItem> items = const [],
  }) async {
    final cubit = _HouseholdUpdateCubit(HouseholdUpdateState(
      categories: categories,
      shoppingLists: [
        ShoppingList(
          id: 7,
          name: 'Groceries',
          categoryOrdering: categoryOrdering,
          hiddenCategories: hiddenCategories,
          items: items,
        ),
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

  testWidgets('showing a category again keeps the newest hidden categories',
      (tester) async {
    final cubit = await showPage(tester);
    // the list changed meanwhile, the page still shows the last build
    cubit.change(cubit.state.copyWith(shoppingLists: [
      const ShoppingList(id: 7, name: 'Groceries', hiddenCategories: [2, 3]),
    ]));

    // the button of the last build, when only Tools was hidden
    await tester.tap(find.widgetWithIcon(IconButton, Icons.add));
    await tester.pumpAndSettle();
    await enterName(tester, 'tools');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    // category 3 stays hidden instead of being shown again
    expect(cubit.calls, ['hidden [3]']);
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

  group('alphabetical view', () {
    const apples = Category(id: 3, name: 'Äpfel');
    const drinks = Category(id: 4, name: 'drinks');
    const all = [bakery, tools, apples, drinks];
    // The own order of the list, which differs from the alphabetical one;
    // Tools is hidden and listed below the shown categories in both
    const ordering = [2, 4, 1, 3];
    const ownOrder = ['drinks', 'Bakery', 'Äpfel', 'Tools'];
    const alphabetical = ['Äpfel', 'Bakery', 'drinks', 'Tools'];

    List<String> shownNames(WidgetTester tester) {
      double top(String name) => tester.getTopLeft(find.text(name)).dy;

      return all.map((e) => e.name).toList()
        ..sort((a, b) => top(a).compareTo(top(b)));
    }

    Future<_HouseholdUpdateCubit> showAlphabetically(
      WidgetTester tester,
    ) async {
      final cubit = await showPage(
        tester,
        categories: all,
        categoryOrdering: ordering,
      );
      await tester.tap(find.byTooltip('List alphabetically'));
      await tester.pumpAndSettle();

      return cubit;
    }

    testWidgets('the button switches between both orders', (tester) async {
      final cubit = await showPage(
        tester,
        categories: all,
        categoryOrdering: ordering,
      );
      expect(shownNames(tester), ownOrder);
      expect(find.byIcon(Icons.drag_handle), findsNWidgets(4));

      await tester.tap(find.byTooltip('List alphabetically'));
      await tester.pumpAndSettle();

      expect(shownNames(tester), alphabetical);
      expect(find.byIcon(Icons.drag_handle), findsNothing);

      await tester.tap(find.byTooltip('Show manual order'));
      await tester.pumpAndSettle();

      expect(shownNames(tester), ownOrder);
      expect(find.byIcon(Icons.drag_handle), findsNWidgets(4));
      expect(cubit.calls, isEmpty);
    });

    testWidgets('hidden categories are listed below, alphabetically too',
        (tester) async {
      await showPage(
        tester,
        categories: all,
        categoryOrdering: ordering,
        hiddenCategories: const [3, 4],
      );
      expect(shownNames(tester), ['Tools', 'Bakery', 'drinks', 'Äpfel']);

      await tester.tap(find.byTooltip('List alphabetically'));
      await tester.pumpAndSettle();

      expect(shownNames(tester), ['Bakery', 'Tools', 'Äpfel', 'drinks']);
    });

    testWidgets('dragging keeps the stored order of the other group',
        (tester) async {
      final cubit = await showPage(
        tester,
        categories: all,
        categoryOrdering: ordering,
        hiddenCategories: const [2, 1],
      );
      // stored Tools drinks Bakery Äpfel, shown drinks Äpfel | Tools Bakery
      expect(shownNames(tester), ['drinks', 'Äpfel', 'Tools', 'Bakery']);

      final list = tester.widget<ReorderableSliverList>(
        find.byType(ReorderableSliverList),
      );
      // Äpfel above drinks: Tools and Bakery keep their places
      list.onReorder(1, 0);
      // Bakery dropped among the shown ones becomes the first hidden one;
      // drinks and Äpfel keep their places
      list.onReorder(3, 0);

      expect(cubit.calls, ['order [2, 3, 4, 1]', 'order [1, 2, 4, 3]']);
    });

    testWidgets('the edit action applies to the tapped category',
        (tester) async {
      final cubit = await showAlphabetically(tester);

      await tester.tap(find.text('Äpfel'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, 'Rename'));
      await tester.pumpAndSettle();
      await enterName(tester, 'Apples');
      await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
      await tester.pumpAndSettle();

      expect(cubit.calls, ['rename 3 Apples']);
    });
  });

  group('server with the Omni list', () {
    setUp(() => ApiService.setServerInfoForTesting(const {
          'version': 1,
          'min_frontend_version': 1,
          'shoppinglist_category_ordering': true,
          'shoppinglist_category_visibility': true,
          'shoppinglist_omni': true,
        }));
    tearDown(() => ApiService.setServerInfoForTesting(null));

    Finder switchOf(String name) => find.descendant(
          of: find.ancestor(
            of: find.text(name),
            matching: find.byType(DismissibleCard),
          ),
          matching: find.byType(Switch),
        );

    testWidgets('the hint below the switches says that hiding removes items',
        (tester) async {
      await showPage(tester);

      expect(
        find.text('Hiding a category removes its items from this list. '
            'They stay in the recently used items.'),
        findsOneWidget,
      );
    });

    testWidgets('hiding a category with items asks first and names them',
        (tester) async {
      final cubit = await showPage(tester, hiddenCategories: const [], items: [
        const ShoppinglistItem(id: 10, name: 'Bread', category: bakery),
        const ShoppinglistItem(id: 11, name: 'Rolls', category: bakery),
        const ShoppinglistItem(id: 12, name: 'Hammer', category: tools),
      ]);

      await tester.tap(switchOf('Bakery'));
      await tester.pumpAndSettle();
      expect(
        find.text('Hiding Bakery removes 2 items from this list.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(cubit.calls, isEmpty);

      await tester.tap(switchOf('Bakery'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(cubit.calls, ['hide 1']);
    });

    testWidgets('hiding a category without items does not ask',
        (tester) async {
      final cubit = await showPage(tester, hiddenCategories: const []);

      await tester.tap(switchOf('Bakery'));
      await tester.pumpAndSettle();

      expect(find.byType(KitchenOwlAlertDialog), findsNothing);
      expect(cubit.calls, ['hide 1']);
    });

    testWidgets('showing a category again uses the single command',
        (tester) async {
      final cubit = await showPage(tester);

      await tester.tap(switchOf('Tools'));
      await tester.pumpAndSettle();

      expect(cubit.calls, ['show 2']);
    });
  });
}

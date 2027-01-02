import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/cubits/settings_user_cubit.dart';
import 'package:kitchenowl/enums/oidc_provider.dart';
import 'package:kitchenowl/enums/token_type_enum.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/expense_category.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/models/tag.dart';
import 'package:kitchenowl/models/token.dart';
import 'package:kitchenowl/models/user.dart';
import 'package:kitchenowl/pages/icon_selection_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_category_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_expense_category_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_categories_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_locations_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_tags_page.dart';
import 'package:kitchenowl/pages/settings_user_linked_accounts_page.dart';
import 'package:kitchenowl/pages/settings_user_sessions_page.dart';
import 'package:material_ui/material_ui.dart';

const _inset = 48.0;

/// A loaded household, without any server connection
class _HouseholdCubit extends Cubit<HouseholdUpdateState>
    implements HouseholdUpdateCubit {
  _HouseholdCubit()
      : super(HouseholdUpdateState(
          shoppingLists: [
            for (int i = 1; i <= 30; i++)
              ShoppingList(
                id: i,
                name: 'List $i',
                locations: [
                  for (int j = 0; j < 30; j++)
                    ShoppingListLocation(
                      name: 'Location $j',
                      latitude: j.toDouble(),
                      longitude: 0,
                    ),
                ],
              ),
          ],
          categories: [
            for (int i = 1; i <= 30; i++)
              Category(id: i, name: 'Category $i'),
          ],
          tags: {
            for (int i = 1; i <= 30; i++) Tag(id: i, name: 'Tag $i'),
          },
          expenseCategories: [
            for (int i = 1; i <= 30; i++)
              ExpenseCategory(id: i, name: 'Expense category $i'),
          ],
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A user with many sessions, without any server connection
class _UserCubit extends Cubit<SettingsUserState> implements SettingsUserCubit {
  _UserCubit()
      : super(SettingsUserState(
          user: User(
            id: 1,
            name: 'Self',
            username: 'self',
            tokens: [
              for (int i = 1; i <= 30; i++)
                Token(id: i, name: 'Session $i', type: TokenTypeEnum.refresh),
            ],
          ),
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Some pages read App.serverInfo, which needs an App instance. Its cubits
    // try to use platform plugins which are not available in tests, these
    // errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  /// Scrolls [page] to its end and checks that the content ends above the
  /// system navigation bar
  Future<void> expectClearOfNavigationBar(
    WidgetTester tester,
    Widget page, {
    double height = 600,
  }) async {
    tester.view.physicalSize = Size(800, height);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: _inset);
    tester.view.viewPadding = const FakeViewPadding(bottom: _inset);
    addTearDown(tester.view.reset);
    final household = _HouseholdCubit();
    addTearDown(household.close);

    await tester.pumpWidget(
      BlocProvider<HouseholdUpdateCubit>.value(
        value: household,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
            flutter_l10n.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales:
              const [Locale('en')] + AppLocalizations.supportedLocales,
          home: page,
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();

    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    // Repeat as the extent of lazy slivers is only estimated at first
    for (int i = 0; i < 3; i++) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
    }

    // The page has to be long enough to scroll
    expect(position.maxScrollExtent, greaterThan(0));
    // All content lies above the inset, which is the last part of the page
    final inset = tester.getRect(
      find.descendant(
        of: find.byType(SliverBottomInset),
        matching: find.byType(SizedBox),
      ),
    );
    expect(inset.top, height - _inset);
    expect(inset.height, _inset);
  }

  final householdPages = <String, Widget>{
    'categories': const HouseholdSettingsCategoryPage(),
    'expense categories': const HouseholdSettingsExpenseCategoryPage(),
    'tags': const HouseholdSettingsTagsPage(),
    'shopping lists': const HouseholdSettingsShoppinglistPage(),
    'category order':
        const HouseholdSettingsShoppinglistCategoriesPage(shoppingListId: 1),
    'locations':
        const HouseholdSettingsShoppinglistLocationsPage(shoppingListId: 1),
    'icon selection': const IconSelectionPage(name: 'Item'),
  };

  for (final MapEntry(key: name, value: page) in householdPages.entries) {
    testWidgets('$name ends above the system navigation bar', (tester) async {
      await expectClearOfNavigationBar(tester, page);
    });
  }

  testWidgets('sessions end above the system navigation bar', (tester) async {
    final cubit = _UserCubit();
    addTearDown(cubit.close);

    await expectClearOfNavigationBar(
      tester,
      SettingsUserSessionsPage(cubit: cubit),
    );
  });

  testWidgets('linked accounts end above the system navigation bar',
      (tester) async {
    final cubit = _UserCubit();
    addTearDown(cubit.close);

    // Only few providers exist, so the screen has to be small
    await expectClearOfNavigationBar(
      tester,
      SettingsLinkedAccountsPage(
        cubit: cubit,
        oidcProvider: OIDCProivder.values,
      ),
      height: 200,
    );
  });
}

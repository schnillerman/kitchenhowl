import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_category_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

/// Records the changes the page asks for instead of sending them
class _HouseholdUpdateCubit extends Cubit<HouseholdUpdateState>
    implements HouseholdUpdateCubit {
  final List<String> calls = [];

  _HouseholdUpdateCubit(super.initialState);

  @override
  Future<bool> updateCategory(Category category) async {
    calls.add('rename ${category.id} ${category.name}');
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // The manual order, which differs from the alphabetical one
  const categories = [
    Category(id: 1, name: 'Tools'),
    Category(id: 2, name: 'bakery'),
    Category(id: 3, name: 'Äpfel'),
  ];

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The page reads App.isOffline and App.serverInfo, which need an App
    // instance. Its cubits try to use platform plugins which are not
    // available in tests, these errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  Future<_HouseholdUpdateCubit> showPage(WidgetTester tester) async {
    final cubit = _HouseholdUpdateCubit(
      const HouseholdUpdateState(categories: categories),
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
          home: const HouseholdSettingsCategoryPage(),
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();

    return cubit;
  }

  List<String> shownNames(WidgetTester tester) {
    final names = categories.map((e) => e.name).toList();
    double top(String name) => tester.getTopLeft(find.text(name)).dy;

    return names..sort((a, b) => top(a).compareTo(top(b)));
  }

  testWidgets('the manual order is shown first', (tester) async {
    await showPage(tester);

    expect(shownNames(tester), ['Tools', 'bakery', 'Äpfel']);
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(3));
  });

  testWidgets('the button switches between both orders', (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.byTooltip('List alphabetically'));
    await tester.pumpAndSettle();

    expect(shownNames(tester), ['Äpfel', 'bakery', 'Tools']);
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    expect(cubit.state.categories, categories);

    await tester.tap(find.byTooltip('Show manual order'));
    await tester.pumpAndSettle();

    expect(shownNames(tester), ['Tools', 'bakery', 'Äpfel']);
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(3));
    expect(cubit.calls, isEmpty);
  });

  testWidgets('a tapped category is edited in the alphabetical list',
      (tester) async {
    final cubit = await showPage(tester);

    await tester.tap(find.byTooltip('List alphabetically'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Äpfel'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(TextDialog),
        matching: find.byType(TextField),
      ),
      'Apples',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['rename 3 Apples']);
  });
}

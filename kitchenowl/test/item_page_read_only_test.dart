import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/pages/item_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

void main() {
  const baking = Category(id: 1, name: 'Baking');
  const dairy = Category(id: 2, name: 'Dairy');

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The item page reads App.isOffline, which needs an App instance. Its
    // cubits try to use platform plugins which are not available in tests,
    // these errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  Future<void> pumpItemPage(
    WidgetTester tester, {
    required bool categoryEditable,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
          flutter_l10n.GlobalMaterialLocalizations.delegate,
          TypedLocaleDelegate(),
        ],
        supportedLocales:
            const [Locale('en')] + AppLocalizations.supportedLocales,
        // Without an item id the page does not contact the server
        home: ItemPage(
          item: const RecipeItem(name: 'Flour', category: baking),
          categories: const [baking, dairy],
          readOnly: true,
          categoryEditable: categoryEditable,
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();
  }

  DropdownButton<Category?> dropdown(WidgetTester tester) =>
      tester.widget(find.byType(DropdownButton<Category?>));

  testWidgets('read-only item page can keep the category editable',
      (tester) async {
    await pumpItemPage(tester, categoryEditable: true);

    final description = tester.widget<TextField>(find.byType(TextField));
    expect(description.readOnly, isTrue);
    expect(description.showCursor, isFalse);
    expect(description.autofocus, isFalse);

    await tester.tap(find.byType(DropdownButton<Category?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dairy').last);
    await tester.pumpAndSettle();

    expect(dropdown(tester).value, dairy);
  });

  testWidgets('read-only item page disables the category', (tester) async {
    await pumpItemPage(tester, categoryEditable: false);

    expect(dropdown(tester).onChanged, isNull);
  });
}

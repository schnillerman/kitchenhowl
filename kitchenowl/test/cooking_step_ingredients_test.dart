import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/recipe.dart';
import 'package:kitchenowl/pages/recipe_cooking_page.dart';
import 'package:kitchenowl/widgets/shopping_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

void main() {
  const wakelockChannel =
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle';

  setUp(() {
    // The cooking view keeps the screen on, there is no platform in tests.
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMessageHandler(
          wakelockChannel,
          (_) async => const StandardMessageCodec().encodeMessage(<Object?>[]),
        );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMessageHandler(wakelockChannel, null);
  });

  const recipe = Recipe(
    name: 'Pancakes',
    description: 'Get everything ready.\n\n'
        '1. Mix @flour{200 g} and @milk.\n'
        '2. Wait.\n'
        '3. Fry in @butter.\n'
        '4. Season with @salt_fine.\n',
    items: [
      RecipeItem(id: 1, name: 'Butter'),
      RecipeItem(id: 2, name: 'Flour', description: '500 g'),
      RecipeItem(id: 3, name: 'Milk'),
      RecipeItem(id: 4, name: 'Salt (fine)'),
    ],
  );

  Future<void> pumpCookingPage(WidgetTester tester) async {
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
        home: RecipeCookingPage(recipe: recipe),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<RecipeItem> gridItems(WidgetTester tester) => tester
      .widgetList<ShoppingItemWidget<RecipeItem>>(
        find.byType(ShoppingItemWidget<RecipeItem>),
      )
      .map((widget) => widget.item)
      .toList();

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows only the ingredients linked in the step', (tester) async {
    await pumpCookingPage(tester);

    // The introduction links nothing
    expect(gridItems(tester), isEmpty);
    expect(find.byType(Divider), findsNothing);

    await next(tester);
    expect(gridItems(tester).map((e) => e.name), ['Flour', 'Milk']);
    expect(gridItems(tester).first.description, '200 g');

    await next(tester);
    expect(gridItems(tester), isEmpty);
    expect(find.byType(Divider), findsNothing);

    await next(tester);
    expect(gridItems(tester).map((e) => e.name), ['Butter']);

    await next(tester);
    expect(gridItems(tester).map((e) => e.name), ['Salt (fine)']);
  });
}

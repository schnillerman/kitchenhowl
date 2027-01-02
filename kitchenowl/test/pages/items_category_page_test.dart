import 'dart:async';
import 'dart:convert';

import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/items_category_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

import '../fake_http_client.dart';

void main() {
  const frozen = Category(id: 2, name: 'Frozen');

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The widgets read App settings; errors of platform plugins which are not
    // available in tests are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  testWidgets('selected items are moved, failed ones stay selected',
      (tester) async {
    final requests = <String, Object?>{};
    useHttpClient(FakeHttpClient((method, path, body) {
      requests[path] = jsonDecode(body);

      return (path == '/item/2' ? 500 : 200, '{}');
    }));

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
        home: const ItemsCategoryPage<Item>(
          items: [
            Item(id: 1, name: 'Peas'),
            Item(id: 2, name: 'Spinach'),
            Item(id: 3, name: 'Salt'),
          ],
          categories: [frozen],
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();

    await tester.tap(find.text('Peas'));
    await tester.tap(find.text('Spinach'));
    await tester.pump();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.text('Change category'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Frozen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('all shopping lists'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Change category'),
    ));
    await tester.pumpAndSettle();

    expect(requests.keys, ['/item/1', '/item/2']);
    expect((requests['/item/1'] as Map)['category']['id'], 2);
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('1 item could not be moved'), findsOneWidget);
    // Let the snack bar close
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  group('moving items to another list', () {
    const market = ShoppingList(id: 2, name: 'Market');
    late List<(List<ShoppinglistItem>, ShoppingList)> moves;

    /// Opens the page from a start page, so that it can close itself
    Future<void> openPage(WidgetTester tester, {required bool succeeds}) async {
      moves = [];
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
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => ItemsCategoryPage<ShoppinglistItem>(
                    items: const [
                      ShoppinglistItem(id: 1, name: 'Peas', description: '2'),
                      ShoppinglistItem(id: 3, name: 'Salt'),
                    ],
                    categories: [frozen],
                    canChangeCategory: false,
                    moveTargets: const [market],
                    onMoveToList: (items, target) async {
                      moves.add((items, target));

                      return succeeds;
                    },
                  ),
                )),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    Future<void> moveFirstItem(WidgetTester tester) async {
      await tester.tap(find.text('Peas'));
      await tester.pump();
      await tester.tap(find.text('Move to list'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Market'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Move 1 item to "Market"?'), findsOneWidget);
      expect(find.textContaining('both descriptions'), findsOneWidget);
      expect(moves, isEmpty);

      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Move to list'),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('the selected items are moved and the page closes',
        (tester) async {
      await openPage(tester, succeeds: true);
      // Offline: the category cannot be changed, but items can be moved
      expect(
        tester
            .widget<ButtonStyleButton>(find.ancestor(
              of: find.text('Change category'),
              matching: find.bySubtype<ButtonStyleButton>(),
            ))
            .onPressed,
        isNull,
      );

      expect(find.byIcon(Icons.move_down_rounded), findsOneWidget);

      await moveFirstItem(tester);

      expect(moves.single.$1.map((e) => e.id), [1]);
      expect(moves.single.$1.single.description, '2');
      expect(moves.single.$2.id, market.id);
      expect(find.byType(ItemsCategoryPage<ShoppinglistItem>), findsNothing);
      expect(find.text('1 item moved'), findsOneWidget);
      // Let the snack bar close
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('the page stays open if the items could not be moved',
        (tester) async {
      await openPage(tester, succeeds: false);
      await moveFirstItem(tester);

      expect(moves, hasLength(1));
      expect(find.byType(ItemsCategoryPage<ShoppinglistItem>), findsOneWidget);
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.text('1 item could not be moved'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });
}

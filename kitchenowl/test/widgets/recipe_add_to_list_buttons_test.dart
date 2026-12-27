import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/recipe_add_to_list_buttons.dart';
import 'package:material_ui/material_ui.dart';

const _groceries = ShoppingList(id: 1, name: 'Groceries');
const _market = ShoppingList(id: 2, name: 'Weekend market');
const _long = ShoppingList(
  id: 3,
  name: 'A shopping list with a very long name for the big monthly shopping',
);

/// The buttons in a space of [width] px at the start of the screen
Widget _app({
  required List<ShoppingList> lists,
  ShoppingList? target,
  int selected = 2,
  Future<void> Function()? onAdd,
  void Function(ShoppingList)? onSelected,
  double width = 400,
  double textScale = 1,
  Locale locale = const Locale('en'),
}) =>
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
        flutter_l10n.GlobalMaterialLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')] + AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: RecipeAddToListButtons(
              selectedCount: selected,
              shoppingLists: lists,
              targetShoppingList: target,
              onAdd: onAdd ?? () async {},
              onTargetSelected: onSelected ?? (_) {},
            ),
          ),
        ),
      ),
    );

Finder _button(String text) => find.widgetWithText(ElevatedButton, text);

final _add = _button('Add 2 ingredients');
final _arrow = find.byKey(RecipeAddToListButtons.arrowKey);

void main() {
  testWidgets('one list shows only the add button', (tester) async {
    await tester.pumpWidget(
      _app(lists: const [_groceries], target: _groceries),
    );
    await tester.pumpAndSettle();

    expect(_add, findsOneWidget);
    expect(find.text('Groceries'), findsNothing);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsNothing);
    expect(_arrow, findsNothing);
    // over the full width, as before
    expect(tester.getSize(_add).width, 400);
  });

  testWidgets('the list button below the add button names the target',
      (tester) async {
    await tester.pumpWidget(
      _app(lists: const [_groceries, _market], target: _market),
    );
    await tester.pumpAndSettle();

    final list = _button('Weekend market');
    expect(list, findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsOneWidget);
    expect(find.byTooltip('Target shopping list'), findsOneWidget);

    final addRect = tester.getRect(_add);
    final listRect = tester.getRect(list);
    // stacked, left-aligned and equally wide
    expect(addRect.bottom, lessThan(listRect.top));
    expect(addRect.left, 0);
    expect(listRect.left, 0);
    expect(addRect.width, listRect.width);
    expect(listRect.width, lessThan(400 - RecipeAddToListButtons.arrowWidth));

    // the arrow is drawn in a strip to the right of both buttons
    final arrowRect = tester.getRect(_arrow);
    expect(arrowRect.top, closeTo(addRect.top, 0.01));
    expect(arrowRect.bottom, closeTo(listRect.bottom, 0.01));
    expect(
      arrowRect.right,
      closeTo(listRect.right + RecipeAddToListButtons.arrowWidth, 0.01),
    );
  });

  testWidgets('the arrow is not announced by screen readers', (tester) async {
    await tester.pumpWidget(
      _app(lists: const [_groceries, _market], target: _market),
    );
    await tester.pumpAndSettle();

    final paint = tester.widget<CustomPaint>(_arrow);
    expect(paint.painter, isNull);
    expect(paint.foregroundPainter, isNotNull);
    expect(paint.foregroundPainter!.semanticsBuilder, isNull);
  });

  testWidgets('the drop-down chooses the target without adding',
      (tester) async {
    ShoppingList? chosen;
    int added = 0;
    await tester.pumpWidget(_app(
      lists: const [_groceries, _market],
      target: _market,
      onAdd: () async => added++,
      onSelected: (list) => chosen = list,
    ));
    await tester.pumpAndSettle();

    await tester.tap(_button('Weekend market'));
    await tester.pumpAndSettle();

    // all lists are offered, the current target is checked
    expect(find.widgetWithText(MenuItemButton, 'Groceries'), findsOneWidget);
    expect(
      find.widgetWithText(MenuItemButton, 'Weekend market'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.widgetWithText(MenuItemButton, 'Groceries'));
    await tester.pumpAndSettle();

    expect(chosen, _groceries);
    expect(added, 0);
    expect(find.byType(MenuItemButton), findsNothing);
  });

  testWidgets('the add button adds only with a selection', (tester) async {
    int added = 0;
    await tester.pumpWidget(_app(
      lists: const [_groceries, _market],
      target: _groceries,
      selected: 0,
      onAdd: () async => added++,
    ));
    await tester.pumpAndSettle();

    final empty = _button('Add 0 ingredients');
    expect(tester.widget<ElevatedButton>(empty).onPressed, isNull);

    await tester.pumpWidget(_app(
      lists: const [_groceries, _market],
      target: _groceries,
      onAdd: () async => added++,
    ));
    await tester.pumpAndSettle();

    await tester.tap(_add);
    await tester.pumpAndSettle();
    expect(added, 1);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('a long list name fits a phone at text scale $textScale',
        (tester) async {
      await tester.pumpWidget(_app(
        lists: const [_groceries, _long],
        target: _long,
        width: 320,
        textScale: textScale,
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final list = _button(_long.name);
      expect(list, findsOneWidget);
      expect(
        tester.getRect(list).right,
        lessThanOrEqualTo(320 - RecipeAddToListButtons.arrowWidth),
      );
      expect(tester.getRect(_arrow).right, lessThanOrEqualTo(320));

      // the menu keeps the long name inside the screen, too
      await tester.tap(list);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('German texts', (tester) async {
    await tester.pumpWidget(_app(
      lists: const [_groceries, _market],
      target: _market,
      locale: const Locale('de'),
    ));
    await tester.pumpAndSettle();

    expect(_button('Füge 2 Zutaten hinzu'), findsOneWidget);
    expect(find.byTooltip('Ziel-Einkaufsliste'), findsOneWidget);
  });
}

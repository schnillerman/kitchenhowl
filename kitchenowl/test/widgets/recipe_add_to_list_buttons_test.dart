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

Finder _button(String text) => find.ancestor(
      of: find.text(text),
      matching: find.bySubtype<ButtonStyleButton>(),
    );

final _add = _button('2 ingredients');
final _chevron = find.byIcon(Icons.chevron_right_rounded);

void main() {
  testWidgets('one list shows only the add button', (tester) async {
    await tester.pumpWidget(
      _app(lists: const [_groceries], target: _groceries),
    );
    await tester.pumpAndSettle();

    final add = _button('Add 2 ingredients');
    expect(add, findsOneWidget);
    expect(find.text('Groceries'), findsNothing);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsNothing);
    expect(_chevron, findsNothing);
    // over the full width, as before
    expect(tester.getSize(add).width, 400);
  });

  testWidgets('the add and the list button stand in one row', (tester) async {
    await tester.pumpWidget(
      _app(lists: const [_groceries, _market], target: _market),
    );
    await tester.pumpAndSettle();

    final list = _button('Weekend market');
    expect(tester.widget(_add), isA<FilledButton>());
    expect(tester.widget(list), isA<OutlinedButton>());
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsOneWidget);
    expect(find.byTooltip('Target shopping list'), findsOneWidget);

    final addRect = tester.getRect(_add);
    final chevronRect = tester.getRect(_chevron);
    final listRect = tester.getRect(list);
    expect(addRect.left, 0);
    expect(chevronRect.left, addRect.right);
    expect(listRect.left, chevronRect.right);
    // the list button takes the remaining width
    expect(listRect.right, 400);
    expect(listRect.center.dy, closeTo(addRect.center.dy, 0.01));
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

    final empty = _button('0 ingredients');
    expect(tester.widget<FilledButton>(empty).onPressed, isNull);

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

  for (final textScale in [1.0, 2.0, 3.0]) {
    testWidgets('a long list name fits a phone at text scale $textScale',
        (tester) async {
      await tester.pumpWidget(_app(
        lists: const [_groceries, _long],
        target: _long,
        width: 288,
        textScale: textScale,
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final list = _button(_long.name);
      expect(list, findsOneWidget);
      expect(tester.getRect(list).right, lessThanOrEqualTo(288));
      expect(
        tester.getSize(_add).width,
        lessThanOrEqualTo(288 * RecipeAddToListButtons.maxAddShare),
      );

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

    expect(_button('2 Zutaten'), findsOneWidget);
    expect(find.byTooltip('Ziel-Einkaufsliste'), findsOneWidget);
  });
}

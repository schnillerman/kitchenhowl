import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/recipe.dart';
import 'package:kitchenowl/pages/recipe_cooking_page.dart';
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
    name: 'Tea',
    description: '1. Boil water.\n2. Add the tea.\n',
  );

  Future<void> openCookingPage(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double statusBar = 0,
  }) async {
    // A small phone, the bar has to fit its width
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(top: statusBar);
    tester.view.viewPadding = FakeViewPadding(top: statusBar);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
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
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RecipeCookingPage(recipe: recipe),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    // The localizations load asynchronously
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('one bar at the bottom holds all controls', (tester) async {
    await openCookingPage(tester);

    // The title bar holds no second close or back button
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(IconButton),
      ),
      findsNothing,
    );
    for (final finder in [
      find.byType(CloseButton),
      find.byType(LinearProgressIndicator),
      find.byIcon(Icons.text_increase_rounded),
      find.byIcon(Icons.text_decrease_rounded),
      find.text('1 / 2'),
      find.text('Next'),
    ]) {
      expect(tester.getCenter(finder).dy, greaterThan(500));
    }
    expect(find.text('Back'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      1,
    );

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
  });

  for (final MapEntry(key: language, value: title) in const {
    'en': 'Preparation',
    'de': 'Zubereitung',
  }.entries) {
    testWidgets('the $language title bar names the view', (tester) async {
      await openCookingPage(tester, locale: Locale(language));

      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(title)),
        findsOneWidget,
      );
    });
  }

  testWidgets('the steps start below the title bar', (tester) async {
    const statusBar = 24.0;
    await openCookingPage(tester, statusBar: statusBar);

    final appBar = tester.getRect(find.byType(AppBar));
    // The title bar draws behind the status bar like on other pages
    expect(appBar.top, 0);
    expect(
      tester.getRect(find.text('Preparation')).top,
      greaterThanOrEqualTo(statusBar),
    );
    expect(
      tester
          .getRect(find.textContaining('Boil water', findRichText: true).first)
          .top,
      greaterThanOrEqualTo(appBar.bottom),
    );
  });

  testWidgets('close leaves the cooking view', (tester) async {
    await openCookingPage(tester);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeCookingPage), findsNothing);
  });
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_cubit.dart';
import 'package:kitchenowl/enums/views_enum.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/pages/household_page/household_navigation_rail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_countries/world_countries.dart';

/// Only provides the household, without any server connection.
class _HouseholdCubit extends Cubit<HouseholdState> implements HouseholdCubit {
  _HouseholdCubit()
      : super(const HouseholdState(household: Household(id: 1, name: 'Home')));

  @override
  Future<void> refresh() => Future.value();
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The view icons read App.isOffline, which needs an App instance. Its
    // cubits try to use platform plugins which are not available in tests,
    // these errors are irrelevant here.
    runZonedGuarded(() => App(), (_, __) {});
  });

  Future<List<ViewsEnum>> pumpRail(
    WidgetTester tester, {
    required bool extendedRail,
  }) async {
    final cubit = _HouseholdCubit();
    addTearDown(cubit.close);
    final selected = <ViewsEnum>[];

    await tester.pumpWidget(
      BlocProvider<HouseholdCubit>.value(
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
          home: Scaffold(
            body: Row(
              children: [
                HouseholdNavigationRail(
                  extendedRail: extendedRail,
                  selectedIndex: 0,
                  pages: ViewsEnum.values,
                  onPageSelected: (_, tapped, __) => selected.add(tapped),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return selected;
  }

  testWidgets('navigation rail ends with the settings button', (tester) async {
    final selected = await pumpRail(tester, extendedRail: false);

    expect(find.byIcon(Icons.menu_rounded), findsNothing);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(selected, [ViewsEnum.more]);
  });

  testWidgets('navigation drawer only offers the settings', (tester) async {
    final selected = await pumpRail(tester, extendedRail: true);

    expect(find.text('Switch household'), findsNothing);
    expect(find.text('Profile'), findsNothing);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(selected, [ViewsEnum.more]);
  });
}

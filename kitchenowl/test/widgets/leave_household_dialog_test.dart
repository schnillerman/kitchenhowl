import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/member.dart';
import 'package:kitchenowl/widgets/leave_household_dialog.dart';
import 'package:material_ui/material_ui.dart';

const _self = Member(id: 1, name: 'Self', username: 'self', owner: true);
const _other = Member(id: 2, name: 'Other', username: 'other', admin: false);

/// Opens the dialog and returns a getter for its result
Future<LeaveHouseholdChoice? Function()> _open(
  WidgetTester tester,
  List<Member> members,
) async {
  LeaveHouseholdChoice? result;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
        flutter_l10n.GlobalMaterialLocalizations.delegate,
      ],
      supportedLocales:
          const [Locale('en')] + AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<LeaveHouseholdChoice>(
                context: context,
                builder: (context) => LeaveHouseholdDialog(members: members),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  return () => result;
}

void main() {
  test('detects the last admin', () {
    expect(isLastAdmin(const [_self], 1), isTrue);
    expect(isLastAdmin(const [_self, _other], 1), isTrue);
    expect(isLastAdmin(const [_self, _other], 2), isFalse);
    expect(isLastAdmin([_self, _other.copyWith(admin: true)], 1), isFalse);
  });

  testWidgets('a member has to be chosen to hand over', (tester) async {
    final result = await _open(tester, const [_other]);
    final makeAdmin = find.widgetWithText(FilledButton, 'Make admin and leave');

    expect(tester.widget<FilledButton>(makeAdmin).onPressed, isNull);

    await tester.tap(find.byType(DropdownButton<Member>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();
    await tester.tap(makeAdmin);
    await tester.pumpAndSettle();

    expect(result()?.newAdmin, _other);
  });

  testWidgets('the sole member can only cancel or delete', (tester) async {
    final result = await _open(tester, const []);

    expect(find.byType(DropdownButton<Member>), findsNothing);
    expect(find.text('Make admin and leave'), findsNothing);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Delete household'));
    await tester.pumpAndSettle();

    expect(result(), isNotNull);
    expect(result()!.newAdmin, isNull);
  });
}

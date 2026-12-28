import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/widgets/show_snack_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a snackbar with an action stays and shows how to dismiss it',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSnackbar(
              context: context,
              width: null,
              duration: const Duration(seconds: 8),
              content: const Text('2 items checked off'),
              action: SnackBarAction(label: 'Undo', onPressed: () {}),
            ),
            child: const Text('show'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    expect(find.text('2 items checked off'), findsOneWidget);

    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(find.text('2 items checked off'), findsOneWidget);
    expect(find.byIcon(Icons.swipe_down_rounded), findsOneWidget);

    await tester.drag(find.text('2 items checked off'), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(find.text('2 items checked off'), findsNothing);
  });
}

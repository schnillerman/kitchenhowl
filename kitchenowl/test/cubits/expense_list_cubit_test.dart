import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/expense_list_cubit.dart';
import 'package:kitchenowl/enums/expenselist_sorting.dart';
import 'package:kitchenowl/models/expense.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/services/transaction.dart';
import 'package:kitchenowl/services/transaction_handler.dart';
import 'package:kitchenowl/services/transactions/expense.dart';
import 'package:shared_preferences/shared_preferences.dart';

const household = Household(id: 1);

/// Lets the test decide when a request for the expenses is answered.
class DelayedExpenseTransactionHandler extends TransactionHandler {
  final List<TransactionExpenseGetAll> requests = [];
  final List<Completer<List<Expense>>> responses = [];

  DelayedExpenseTransactionHandler() : super.internal();

  @override
  Future<T> runTransaction<T>(Transaction<T> t,
      {bool forceOffline = false, bool saveTransaction = true}) {
    if (t is TransactionExpenseGetAll) {
      final response = Completer<List<Expense>>();
      requests.add(t as TransactionExpenseGetAll);
      responses.add(response);

      return response.future as Future<T>;
    }

    return t.runLocal();
  }

  Future<void> respond(int index, String name) async {
    responses[index].complete([Expense(name: name, paidById: 1)]);
    await pumpEventQueue();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DelayedExpenseTransactionHandler handler;
  late ExpenseListCubit cubit;
  // The expenses of every emitted state
  late List<List<String>> shown;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    handler = DelayedExpenseTransactionHandler();
    cubit = ExpenseListCubit(household, handler);
    shown = [];
    cubit.stream.listen(
        (state) => shown.add(state.expenses.map((e) => e.name).toList()));
    await pumpEventQueue();
  });

  tearDown(() => cubit.close());

  test("The latest sorting wins over a running refresh", () async {
    cubit.setSorting(ExpenselistSorting.personal);
    await handler.respond(0, "outdated");
    await handler.respond(1, "personal");

    expect(handler.requests.last.sorting, ExpenselistSorting.personal);
    expect(cubit.state.sorting, ExpenselistSorting.personal);
    expect(cubit.state.expenses.map((e) => e.name), ["personal"]);
    expect(shown, everyElement(isNot(contains("outdated"))));
  });

  test("A search typed during the first load is kept", () async {
    cubit.setSearch("bread");
    await handler.respond(0, "outdated");
    await handler.respond(1, "Bread");

    expect(handler.requests.last.search, "bread");
    expect(cubit.state.search, "bread");
    expect(cubit.state.expenses.map((e) => e.name), ["Bread"]);
  });

  test("A change during a running refresh is loaded afterwards", () async {
    var done = false;
    final added = cubit
        .add(const Expense(name: "New", paidById: 1))
        .then((_) => done = true);
    await pumpEventQueue();
    await handler.respond(0, "Old");

    expect(done, false);
    expect(handler.requests.length, 2);

    await handler.respond(1, "New");
    await added;

    expect(cubit.state.expenses.map((e) => e.name), ["New"]);
  });
}

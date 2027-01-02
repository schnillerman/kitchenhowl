import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/enums/expenselist_sorting.dart';
import 'package:kitchenowl/enums/timeframe.dart';
import 'package:kitchenowl/models/expense.dart';
import 'package:kitchenowl/models/expense_category.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/expense_overview.dart';
import 'package:kitchenowl/services/storage/storage.dart';
import 'package:kitchenowl/services/transaction_handler.dart';
import 'package:kitchenowl/services/transactions/expense.dart';

class ExpenseListCubit extends Cubit<ExpenseListCubitState> {
  final Household household;
  final TransactionHandler _transactionHandler;
  Future<void>? _refreshThread;
  bool _refreshRequested = false;

  ExpenseListCubit(this.household, [TransactionHandler? transactionHandler])
      : _transactionHandler =
            transactionHandler ?? TransactionHandler.getInstance(),
        super(const LoadingExpenseListCubitState()) {
    PreferenceStorage.getInstance().readInt(key: 'expenseSorting').then((i) {
      if (i != null && state.sorting.index != i) {
        setSorting(
          ExpenselistSorting.values[i % ExpenselistSorting.values.length],
          false,
        );
      } else {
        refresh();
      }
    });
  }

  Future<void> remove(Expense expense) async {
    await _transactionHandler
        .runTransaction(TransactionExpenseRemove(expense: expense));
    await refresh();
  }

  Future<void> add(Expense expense) async {
    await _transactionHandler.runTransaction(TransactionExpenseAdd(
      household: household,
      expense: expense,
    ));
    await refresh();
  }

  Future<void> update(Expense expense) async {
    await _transactionHandler
        .runTransaction(TransactionExpenseUpdate(expense: expense));
    await refresh();
  }

  void incrementSorting() {
    setSorting(ExpenselistSorting
        .values[(state.sorting.index + 1) % ExpenselistSorting.values.length]);
  }

  void setSorting(ExpenselistSorting sorting, [bool savePreference = true]) {
    if (savePreference) {
      PreferenceStorage.getInstance()
          .writeInt(key: 'expenseSorting', value: sorting.index);
    }
    emit(state.copyWith(sorting: sorting));
    refresh();
  }

  void setTimeframe(Timeframe? timeframe) {
    emit(state.copyWith(timeframe: timeframe));
    refresh();
  }

  void setFilter(ExpenseCategory? category, bool selected) {
    final filter = List.of(state.filter);
    if (selected) {
      filter.add(category);
    } else {
      filter.removeWhere((e) => e?.id == category?.id);
    }
    emit(state.copyWith(filter: filter));
    refresh();
  }

  void clearFilter() {
    if (state.filter.isNotEmpty) {
      emit(state.copyWith(filter: const []));
      refresh();
    }
  }

  void setSearch(String search) {
    search = search.trim();
    if (search != state.search) {
      emit(state.copyWith(search: search));
      refresh();
    }
  }

  Future<void> loadMore() async {
    if (state.allLoaded) return;

    final requested = state;
    final moreExpenses = await _transactionHandler
        .runTransaction(TransactionExpenseGetAll(
      household: household,
      sorting: requested.sorting,
      startAfter: requested.expenses.last.date,
      filter: requested.filter,
      search: requested.search,
    ));
    // Drop the page if the list or the user's choice changed in the meantime
    if (isClosed ||
        state.sorting != requested.sorting ||
        state.search != requested.search ||
        !identical(state.filter, requested.filter) ||
        !identical(state.expenses, requested.expenses)) {
      return;
    }
    emit(state.copyWith(
      expenses: List.from(state.expenses + moreExpenses),
      allLoaded: moreExpenses.length < 30,
    ));
  }

  /// Completes once a refresh that started after this call has been applied.
  Future<void> refresh() {
    _refreshRequested = true;

    return _refreshThread ??= _refreshUntilCurrent();
  }

  Future<void> _refreshUntilCurrent() async {
    try {
      while (_refreshRequested && !isClosed) {
        _refreshRequested = false;
        await _refresh();
      }
    } finally {
      _refreshThread = null;
    }
  }

  Future<void> _refresh() async {
    final sorting = state.sorting;
    final timeframe = state.timeframe;
    final filter = state.filter;
    final search = state.search;
    final categories = _transactionHandler
        .runTransaction(TransactionExpenseCategoriesGet(household: household));
    final expenses = _transactionHandler
        .runTransaction(TransactionExpenseGetAll(
      household: household,
      sorting: sorting,
      filter: filter,
      search: search,
    ));

    Future<ExpenseOverview> monthOverview = _transactionHandler
        .runTransaction(TransactionExpenseGetOverview(
          household: household,
          sorting: sorting,
          timeframe: timeframe,
          steps: 1,
        ))
        .then<ExpenseOverview>((v) => v[0] ?? const ExpenseOverview());

    final loadedExpenses = await expenses;
    final loadedCategories = await categories;
    final overview = await monthOverview;

    // Another refresh was requested while loading, so this result is outdated
    if (_refreshRequested || isClosed) return;

    emit(ExpenseListCubitState(
      expenses: loadedExpenses,
      sorting: sorting,
      categories: loadedCategories,
      allLoaded: loadedExpenses.length < 30,
      expenseOverview: Map.from(state.expenseOverview)..[sorting] = overview,
      timeframe: timeframe,
      filter: filter,
      search: search,
    ));
  }
}

class ExpenseListCubitState extends Equatable {
  final List<Expense> expenses;
  final ExpenselistSorting sorting;
  final List<ExpenseCategory> categories;
  final Map<ExpenselistSorting, ExpenseOverview> expenseOverview;
  final bool allLoaded;
  final Timeframe timeframe;
  final List<ExpenseCategory?> filter;
  final String search;

  const ExpenseListCubitState({
    this.expenses = const [],
    this.sorting = ExpenselistSorting.all,
    this.allLoaded = false,
    this.categories = const [],
    required this.expenseOverview,
    this.timeframe = Timeframe.monthly,
    this.filter = const [],
    this.search = "",
  });

  ExpenseListCubitState copyWith({
    List<Expense>? expenses,
    ExpenselistSorting? sorting,
    bool? allLoaded,
    List<ExpenseCategory>? categories,
    Map<ExpenselistSorting, ExpenseOverview>? expenseOverview,
    Timeframe? timeframe,
    List<ExpenseCategory?>? filter,
    String? search,
  }) =>
      ExpenseListCubitState(
        expenses: expenses ?? this.expenses,
        sorting: sorting ?? this.sorting,
        allLoaded: allLoaded ?? this.allLoaded,
        categories: categories ?? this.categories,
        expenseOverview: expenseOverview ?? this.expenseOverview,
        timeframe: timeframe ?? this.timeframe,
        filter: filter ?? this.filter,
        search: search ?? this.search,
      );

  @override
  List<Object?> get props =>
      <Object>[sorting, expenseOverview, timeframe, filter, search] +
      categories +
      expenses;
}

class LoadingExpenseListCubitState extends ExpenseListCubitState {
  const LoadingExpenseListCubitState({
    super.sorting,
    super.timeframe,
    super.filter,
    super.search,
  }) : super(expenseOverview: const {
          ExpenselistSorting.all: ExpenseOverview(),
          ExpenselistSorting.personal: ExpenseOverview(),
        });

  @override
  ExpenseListCubitState copyWith({
    List<Expense>? expenses,
    ExpenselistSorting? sorting,
    bool? allLoaded,
    List<ExpenseCategory>? categories,
    Map<ExpenselistSorting, ExpenseOverview>? expenseOverview,
    Timeframe? timeframe,
    List<ExpenseCategory?>? filter,
    String? search,
  }) =>
      LoadingExpenseListCubitState(
        sorting: sorting ?? this.sorting,
        timeframe: timeframe ?? this.timeframe,
        filter: filter ?? this.filter,
        search: search ?? this.search,
      );
}

import 'package:collection/collection.dart';
import 'package:kitchenowl/enums/views_enum.dart';
import 'package:kitchenowl/helpers/named_bytearray.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/expense_category.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/import_settings.dart';
import 'package:kitchenowl/models/member.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/models/tag.dart';
import 'package:kitchenowl/services/api/api_service.dart';

import 'household_add_update_cubit.dart';

class HouseholdUpdateCubit
    extends HouseholdAddUpdateCubit<HouseholdUpdateState> {
  final Household household;

  HouseholdUpdateCubit(this.household)
      : super(LoadingHouseholdUpdateState(
          name: household.name,
          image: household.image,
          featureExpenses: household.featureExpenses ?? true,
          featurePlanner: household.featurePlanner ?? true,
          viewOrdering: household.viewOrdering ?? ViewsEnum.values,
          language: household.language,
          currency: household.currency,
          description: household.description ?? "",
          link: household.link ?? "",
        )) {
    refresh();
    ApiService.getInstance()
        .getSupportedLanguages()
        .then((value) {
      if (!isClosed) emit(state.copyWith(supportedLanguages: value));
    });
    ApiService.getInstance().onShoppinglistAdd(onShoppinglistAdd);
    ApiService.getInstance().onShoppinglistUpdate(onShoppinglistAdd);
    ApiService.getInstance().onShoppinglistDelete(onShoppinglistDelete);
  }

  @override
  Future<void> close() {
    ApiService.getInstance().offShoppinglistAdd(onShoppinglistAdd);
    ApiService.getInstance().offShoppinglistUpdate(onShoppinglistAdd);
    ApiService.getInstance().offShoppinglistDelete(onShoppinglistDelete);
    return super.close();
  }

  void onShoppinglistAdd(dynamic data) {
    // the reload after the last pending save covers this change as well
    if (_pendingSaves == 0) refresh();
  }

  void onShoppinglistDelete(dynamic data) {
    if (_pendingSaves == 0) refresh();
  }

  /// Counts the calls of [refresh] so that an older call that finishes last
  /// cannot overwrite the result of a newer one
  int _refreshGeneration = 0;

  /// Saves of [updateShoppingList] that the server has not answered yet
  int _pendingSaves = 0;

  /// Completes with the latest save of [updateShoppingList]. The saves are
  /// sent one after another so that the server applies them in order.
  Future<void> _lastSave = Future.value();

  /// Reloads the household and its lists. A request that fails (for example
  /// while the session token is refreshed) keeps the values that are already
  /// shown instead of replacing them with empty lists. While a shopping list is
  /// being saved, the shown lists are kept as the server may not know the
  /// change yet.
  Future<void> refresh() async {
    final generation = ++_refreshGeneration;
    Future<Household?> fHousehold = ApiService.getInstance()
        .getHousehold(this.household)
        .then((res) => res.household);

    Future<List<ShoppingList>?> shoppingLists =
        ApiService.getInstance().getShoppingLists(this.household);
    Future<Set<Tag>?> tags =
        ApiService.getInstance().getAllTags(this.household);
    Future<List<Category>?> categories =
        ApiService.getInstance().getCategories(this.household);
    Future<List<ExpenseCategory>?> expenseCategories =
        ApiService.getInstance().getExpenseCategories(this.household);

    final household = await fHousehold;
    final newShoppingLists = await shoppingLists;
    final newTags = await tags;
    final newCategories = await categories;
    final newExpenseCategories = await expenseCategories;

    if (isClosed || generation != _refreshGeneration) return;

    emit(HouseholdUpdateState(
      name: household?.name ?? state.name,
      featureExpenses: household == null
          ? state.featureExpenses
          : household.featureExpenses ?? true,
      featurePlanner: household == null
          ? state.featurePlanner
          : household.featurePlanner ?? true,
      viewOrdering: household == null
          ? state.viewOrdering
          : household.viewOrdering ?? ViewsEnum.values,
      language: household == null ? state.language : household.language,
      currency: household == null ? state.currency : household.currency,
      image: household == null ? state.image : household.image,
      shoppingLists: _pendingSaves > 0
          ? state.shoppingLists
          : newShoppingLists ?? state.shoppingLists,
      tags: newTags ?? state.tags,
      categories: newCategories ?? state.categories,
      expenseCategories: newExpenseCategories ?? state.expenseCategories,
      supportedLanguages: state.supportedLanguages,
      link: household == null ? state.link : household.link ?? "",
      description:
          household == null ? state.description : household.description ?? "",
    ));
  }

  @override
  void setName(String name) {
    if (name.replaceAll(" ", "").isNotEmpty) {
      emit(state.copyWith(name: name.trim()));
      saveHousehold();
    }
  }

  void setLink(String link) {
    emit(state.copyWith(link: link.trim()));
    saveHousehold();
  }

  void setDescription(String description) {
    emit(state.copyWith(description: description.trim()));
    saveHousehold();
  }

  @override
  void setImage(NamedByteArray image) async {
    final imageUrl =
        image.isEmpty ? '' : await ApiService.getInstance().uploadBytes(image);
    emit(state.copyWith(image: imageUrl));
    saveHousehold();
  }

  @override
  void setView(ViewsEnum view, bool value) {
    if (view == ViewsEnum.planner) {
      emit(state.copyWith(featurePlanner: value));
      saveHousehold();
    }
    if (view == ViewsEnum.balances) {
      emit(state.copyWith(featureExpenses: value));
      saveHousehold();
    }
  }

  @override
  void reorderView(int oldIndex, int newIndex) {
    final l = List.of(state.viewOrdering);
    l.insert(newIndex, l.removeAt(oldIndex));
    emit(state.copyWith(viewOrdering: l));
    saveHousehold();
  }

  @override
  void resetViewOrder() {
    emit(state.copyWith(viewOrdering: ViewsEnum.values));
    saveHousehold();
  }

  Future<bool> saveHousehold() {
    return ApiService.getInstance().updateHousehold(household.copyWith(
      name: state.name,
      image: state.image,
      language: state.language,
      currency: state.currency,
      featureExpenses: state.featureExpenses,
      featurePlanner: state.featurePlanner,
      viewOrdering: state.viewOrdering,
      link: state.link,
      description: state.description,
    ));
  }

  Future<bool> addTag(String name) async {
    final res =
        await ApiService.getInstance().addTag(household, Tag(name: name));
    refresh();

    return res;
  }

  Future<bool> deleteTag(Tag tag) async {
    final res = await ApiService.getInstance().deleteTag(tag);
    refresh();

    return res;
  }

  Future<bool> updateTag(Tag tag) async {
    final res = await ApiService.getInstance().updateTag(tag);
    refresh();

    return res;
  }

  Future<bool> mergeTag(Tag tag, Tag other) async {
    final res = await ApiService.getInstance().mergeTag(tag, other);
    refresh();

    return res;
  }

  Future<bool> deleteShoppingList(ShoppingList shoppingList) async {
    if (household.defaultShoppingList == shoppingList) return false;
    final res = await ApiService.getInstance().deleteShoppingList(shoppingList);
    refresh();

    return res;
  }

  Future<bool> addShoppingList(String name) async {
    final res = await ApiService.getInstance()
        .addShoppingList(household, ShoppingList(name: name));
    refresh();

    return res;
  }

  /// Shows the change right away and saves it. The household is reloaded once
  /// after the last pending save, which also reverts a failed change. A list
  /// switched on with [updateShowInAll] switches it off for the other lists,
  /// as the server does.
  Future<bool> updateShoppingList(
    ShoppingList shoppingList, {
    bool updateLocations = false,
    bool updateCategoryOrdering = false,
    bool updateHiddenCategories = false,
    bool updateShowInAll = false,
  }) async {
    final onlySharedList = updateShowInAll && shoppingList.showInAll;
    emit(state.copyWith(
      shoppingLists: state.shoppingLists
          .map((e) => e.id == shoppingList.id
              ? shoppingList
              : onlySharedList && e.showInAll
                  ? e.copyWith(showInAll: false)
                  : e)
          .toList(),
    ));

    return _send(() => ApiService.getInstance().updateShoppingList(
          shoppingList,
          updateLocations: updateLocations,
          updateCategoryOrdering: updateCategoryOrdering,
          updateHiddenCategories: updateHiddenCategories,
          updateShowInAll: updateShowInAll,
        ));
  }

  /// Hides [category] in [shoppingList] or shows it again, with the single
  /// command of servers with the Omni list. Hiding removes the items of that
  /// category from the list, shown right away like [updateShoppingList].
  Future<bool> setCategoryHidden(
    ShoppingList shoppingList,
    Category category,
    bool hidden,
  ) {
    _replaceShoppingList(shoppingList.id, (e) {
      final ids = e.hiddenCategories.whereNot((id) => id == category.id);

      return e.copyWith(
        hiddenCategories: [
          ...ids,
          if (hidden && category.id != null) category.id!,
        ],
        items: hidden
            ? e.items.whereNot((i) => i.category?.id == category.id).toList()
            : null,
      );
    });

    return _send(() => ApiService.getInstance()
        .setCategoryHidden(shoppingList, category, hidden));
  }

  /// Hides the Omni list [shoppingList] or shows it again. Hiding removes
  /// all its items; the server refuses it while the list is the default.
  Future<bool> setOmniListHidden(ShoppingList shoppingList, bool hidden) {
    _replaceShoppingList(
      shoppingList.id,
      (e) => e.copyWith(hidden: hidden, items: hidden ? const [] : null),
    );

    return _send(() =>
        ApiService.getInstance().setShoppingListHidden(shoppingList, hidden));
  }

  void _replaceShoppingList(int? id, ShoppingList Function(ShoppingList) f) =>
      emit(state.copyWith(
        shoppingLists:
            state.shoppingLists.map((e) => e.id == id ? f(e) : e).toList(),
      ));

  /// Sends one change of a shopping list after the ones before it, and
  /// reloads once after the last pending one
  Future<bool> _send(Future<bool> Function() change) async {
    _pendingSaves++;
    final save = _lastSave.then((_) => change());
    _lastSave = save.then<void>((_) {}, onError: (_) {});

    try {
      return await save;
    } finally {
      if (--_pendingSaves == 0) refresh();
    }
  }

  /// Moves a list and saves the order of all lists. With [omniFirst] the Omni
  /// list stays in first place and the indices count the lists after it.
  Future<bool> reorderShoppingList(
    int oldIndex,
    int newIndex, {
    bool omniFirst = false,
  }) async {
    final l = omniFirst
        ? ShoppingList.omniFirst(state.shoppingLists)
        : List<ShoppingList>.of(state.shoppingLists);
    final fixed = omniFirst ? l.where((e) => e.isOmni).length : 0;
    l.insert(newIndex + fixed, l.removeAt(oldIndex + fixed));
    emit(state.copyWith(shoppingLists: l));

    final res =
        await ApiService.getInstance().reorderShoppingLists(household, l);
    refresh();

    return res;
  }

  Future<bool> sortShoppingListsAlphabetically({
    bool omniFirst = false,
  }) async {
    var l = List<ShoppingList>.of(state.shoppingLists)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (omniFirst) l = ShoppingList.omniFirst(l);
    emit(state.copyWith(shoppingLists: l));

    final res =
        await ApiService.getInstance().reorderShoppingLists(household, l);
    refresh();

    return res;
  }

  Future<bool> setDefaultShoppingList(ShoppingList shoppingList) async {
    final res =
        await ApiService.getInstance().setDefaultShoppingList(shoppingList);
    refresh();

    return res;
  }

  Future<bool> deleteCategory(Category category) async {
    final res = await ApiService.getInstance().deleteCategory(category);
    refresh();

    return res;
  }

  Future<bool> addCategory(String name) async {
    final res = await ApiService.getInstance()
        .addCategory(household, Category(name: name));
    refresh();

    return res;
  }

  Future<bool> updateCategory(Category category) async {
    final res = await ApiService.getInstance().updateCategory(category);
    refresh();

    return res;
  }

  Future<bool> reorderCategory(int oldIndex, int newIndex) async {
    final l = List<Category>.of(state.categories);
    final category = l.removeAt(oldIndex);
    l.insert(newIndex, category);
    emit(state.copyWith(categories: l));

    final res = await ApiService.getInstance()
        .updateCategory(category.copyWith(ordering: newIndex));

    refresh();

    return res;
  }

  Future<bool> mergeCategory(Category category, Category other) async {
    final res = await ApiService.getInstance().mergeCategories(category, other);
    refresh();

    return res;
  }

  Future<bool> deleteExpenseCategory(ExpenseCategory category) async {
    final res = await ApiService.getInstance().deleteExpenseCategory(category);
    refresh();

    return res;
  }

  Future<bool> addExpenseCategory(ExpenseCategory category) async {
    final res =
        await ApiService.getInstance().addExpenseCategory(household, category);
    refresh();

    return res;
  }

  Future<bool> updateExpenseCategory(ExpenseCategory category) async {
    final res = await ApiService.getInstance().updateExpenseCategory(category);
    refresh();

    return res;
  }

  Future<bool> mergeExpenseCategory(
    ExpenseCategory category,
    ExpenseCategory other,
  ) async {
    final res =
        await ApiService.getInstance().mergeExpenseCategories(category, other);
    refresh();

    return res;
  }

  @override
  Future<void> setLanguage(String? langCode) {
    if (state.language?.isNotEmpty ?? false) return Future.value();

    emit(state.copyWith(
      language: langCode,
      currency: langCode,
    ));

    return saveHousehold();
  }

  @override
  Future<void> setCurrency(String? currency) {
    emit(state.copyWith(currency: currency));

    return saveHousehold();
  }

  Future<bool> deleteHousehold() {
    return ApiService.getInstance().deleteHousehold(household);
  }

  Future<String?> getExportHousehold() {
    return ApiService.getInstance().exportHousehold(household);
  }

  Future<void> importHousehold(
    Map<String, dynamic> content, [
    ImportSettings settings = const ImportSettings(),
  ]) async {
    content = {
      if (settings.items) "items": content["items"],
      // older export files have no category order
      if (settings.items && content["categories"] != null)
        "categories": content["categories"],
      if (settings.recipes) "recipes": content["recipes"],
      if (settings.expenses) "expenses": content["expenses"],
      if (settings.shoppinglists) "shoppinglists": content["shoppinglists"],
      if (settings.shoppinglists &&
          content["shoppinglist_category_ordering"] != null)
        "shoppinglist_category_ordering":
            content["shoppinglist_category_ordering"],
      // older export files have no hidden categories
      if (settings.shoppinglists &&
          content["shoppinglist_hidden_categories"] != null)
        "shoppinglist_hidden_categories":
            content["shoppinglist_hidden_categories"],
      // older export files do not say whether the Omni list is hidden
      if (settings.shoppinglists && content["omni_list_hidden"] != null)
        "omni_list_hidden": content["omni_list_hidden"],
    };
    await ApiService.getInstance()
        .importHousehold(household, content, settings.recipesOverwrite);
    // show the imported lists, categories and tags right away
    await refresh();
  }
}

class HouseholdUpdateState extends HouseholdAddUpdateState {
  final String? image;
  final List<ShoppingList> shoppingLists;
  final Set<Tag> tags;
  final List<Category> categories;
  final List<ExpenseCategory> expenseCategories;
  final String link;
  final String description;

  const HouseholdUpdateState({
    super.name,
    this.link = "",
    this.description = "",
    this.image,
    super.language,
    super.currency,
    super.featurePlanner = true,
    super.featureExpenses = true,
    super.viewOrdering = ViewsEnum.values,
    super.supportedLanguages,
    this.shoppingLists = const [],
    this.tags = const {},
    this.categories = const [],
    this.expenseCategories = const [],
  });

  HouseholdUpdateState copyWith({
    String? name,
    String? image,
    String? language,
    String? currency,
    bool? featurePlanner,
    bool? featureExpenses,
    List<ViewsEnum>? viewOrdering,
    Map<String, String>? supportedLanguages,
    List<Member>? member,
    List<ShoppingList>? shoppingLists,
    Set<Tag>? tags,
    List<Category>? categories,
    List<ExpenseCategory>? expenseCategories,
    String? link,
    String? description,
  }) =>
      HouseholdUpdateState(
        name: name ?? this.name,
        image: image ?? this.image,
        language: language ?? this.language,
        currency: currency ?? this.currency,
        featurePlanner: featurePlanner ?? this.featurePlanner,
        featureExpenses: featureExpenses ?? this.featureExpenses,
        viewOrdering: viewOrdering ?? this.viewOrdering,
        supportedLanguages: supportedLanguages ?? this.supportedLanguages,
        shoppingLists: shoppingLists ?? this.shoppingLists,
        tags: tags ?? this.tags,
        categories: categories ?? this.categories,
        expenseCategories: expenseCategories ?? this.expenseCategories,
        link: link ?? this.link,
        description: description ?? this.description,
      );

  @override
  List<Object?> get props =>
      super.props +
      [
        image,
        shoppingLists,
        tags,
        categories,
        expenseCategories,
        link,
        description,
      ];
}

class LoadingHouseholdUpdateState extends HouseholdUpdateState {
  const LoadingHouseholdUpdateState({
    super.name,
    super.image,
    super.featureExpenses,
    super.featurePlanner,
    super.viewOrdering,
    super.language,
    super.currency,
    super.supportedLanguages,
    super.link,
    super.description,
  });

  @override
  HouseholdUpdateState copyWith({
    String? name,
    String? image,
    String? language,
    String? currency,
    bool? featurePlanner,
    bool? featureExpenses,
    List<ViewsEnum>? viewOrdering,
    Map<String, String>? supportedLanguages,
    List<Member>? member,
    List<ShoppingList>? shoppingLists,
    Set<Tag>? tags,
    List<Category>? categories,
    List<ExpenseCategory>? expenseCategories,
    String? link,
    String? description,
  }) =>
      LoadingHouseholdUpdateState(
        name: name ?? this.name,
        image: image ?? this.image,
        language: language ?? this.language,
        currency: currency ?? this.currency,
        featurePlanner: featurePlanner ?? this.featurePlanner,
        featureExpenses: featureExpenses ?? this.featureExpenses,
        viewOrdering: viewOrdering ?? this.viewOrdering,
        supportedLanguages: supportedLanguages ?? this.supportedLanguages,
        link: link ?? this.link,
        description: description ?? this.description,
      );
}

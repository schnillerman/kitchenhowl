import 'dart:async';

import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/enums/shoppinglist_sorting.dart';
import 'package:kitchenowl/helpers/item_name.dart';
import 'package:kitchenowl/helpers/shoppinglist_move.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:kitchenowl/services/location_service.dart';
import 'package:kitchenowl/services/storage/storage.dart';
import 'package:kitchenowl/services/transaction.dart';
import 'package:kitchenowl/services/transactions/category.dart';
import 'package:kitchenowl/services/transactions/shoppinglist.dart';
import 'package:kitchenowl/services/transaction_handler.dart';

/// An item of a shared list (see [ShoppingList.showInAll]) as it is shown in
/// another list, together with the id of the list it is on
typedef SharedShoppinglistItem = ({int shoppinglistId, ShoppinglistItem item});

class ShoppinglistCubit extends Cubit<ShoppinglistCubitState> {
  final Household household;
  Future<void>? _refreshThread;
  String? _refreshCurrentQuery;
  // Counts the refreshes started, only the latest one may show its result
  int _refreshRun = 0;
  // Counts the changes shown before the server or the cache had them. A
  // refresh that read the lists before such a change must not show them,
  // otherwise e.g. an item that was just added disappears again.
  int _localChanges = 0;
  int _refreshLocalChanges = 0;
  // Changes shown whose transaction did not finish yet: until then neither the
  // server nor the cache might have them
  int _changesInFlight = 0;
  bool _refreshSkipped = false;
  Timer? _periodicRefreshTimer;
  Connection? _lastConnectionState;
  // The removal of [removeAll], an undo waits for it
  Future<void>? _pendingRemoval;

  String get query => (state is SearchShoppinglistCubitState)
      ? (state as SearchShoppinglistCubitState).query
      : "";

  ShoppinglistCubit(this.household)
      : super(const LoadingShoppinglistCubitState()) {
    PreferenceStorage.getInstance().readInt(key: 'itemSorting').then((i) {
      if (i != null && state.sorting.index != i) {
        setSorting(
          ShoppinglistSorting.values[i % ShoppinglistSorting.values.length],
          false,
        );
      }
    });
    _initialLoad();
    refresh();
    ApiService.getInstance().onShoppinglistAdd(onShoppinglistAdd);
    ApiService.getInstance().onShoppinglistUpdate(onShoppinglistUpdate);
    ApiService.getInstance().onShoppinglistDelete(onShoppinglistDelete);
    ApiService.getInstance().onShoppinglistItemAdd(onShoppinglistItemAdd);
    ApiService.getInstance().onShoppinglistItemRemove(onShoppinglistItemRemove);
    LocationService.requestedShoppingList
        .addListener(_handleRequestedShoppingList);

    // Refresh data when connection state transitions to authenticated
    _lastConnectionState = ApiService.getInstance().connectionStatus;
    ApiService.getInstance().addListener(_onConnectionChange);

    // Periodic refresh as fallback for missed WebSocket events
    _periodicRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (ApiService.getInstance().isAuthenticated()) {
          refresh();
        }
      },
    );
  }

  void _onConnectionChange() {
    final current = ApiService.getInstance().connectionStatus;
    if (current == Connection.authenticated &&
        _lastConnectionState != Connection.authenticated) {
      _refreshAfterReconnect();
    }
    _lastConnectionState = current;
  }

  // Changes made offline are sent first, so that the reloaded list shows
  // them as the server stored them.
  Future<void> _refreshAfterReconnect() async {
    if (!App.isForcedOffline) {
      await TransactionHandler.getInstance().runOpenTransactions();
    }
    if (!isClosed) await refresh();
  }

  @override
  Future<void> close() async {
    _periodicRefreshTimer?.cancel();
    ApiService.getInstance().removeListener(_onConnectionChange);
    ApiService.getInstance().offShoppinglistAdd(onShoppinglistAdd);
    ApiService.getInstance().offShoppinglistUpdate(onShoppinglistUpdate);
    ApiService.getInstance().offShoppinglistDelete(onShoppinglistDelete);
    ApiService.getInstance().offShoppinglistItemAdd(onShoppinglistItemAdd);
    ApiService.getInstance()
        .offShoppinglistItemRemove(onShoppinglistItemRemove);
    LocationService.requestedShoppingList
        .removeListener(_handleRequestedShoppingList);
    super.close();
  }

  void _handleRequestedShoppingList() {
    final request = LocationService.requestedShoppingList.value;
    if (request == null || request.householdId != household.id) return;
    final shoppingList = state.shoppinglists[request.shoppingListId];
    // Not loaded yet, will be handled after the next load
    if (shoppingList == null) return;
    LocationService.requestedShoppingList.value = null;
    setShoppingList(shoppingList);
  }

  // A list was changed on the server, for example its hidden categories in
  // the categories page. A refresh that is already running may have read the
  // lists before that change, so a new one is started instead of joining it.
  Future<void> onShoppinglistAdd(dynamic data) => refresh(reload: true);

  Future<void> onShoppinglistUpdate(dynamic data) => refresh(reload: true);

  Future<void> onShoppinglistDelete(dynamic data) => refresh(reload: true);

  void onShoppinglistItemAdd(dynamic data) {
    final item = ShoppinglistItem.fromJson(data["item"]);
    _runChange(
      TransactionShoppingListAddItem(
        household: household,
        shoppinglist: ShoppingList.fromJson(data["shoppinglist"]),
        item: item,
      ),
      forceOffline: true,
      saveTransaction: false,
    );
    addLocally(
      ShoppinglistItem.fromJson(data["item"]),
      data["shoppinglist"]["id"],
    );
  }

  void onShoppinglistItemRemove(dynamic data) {
    final item = ShoppinglistItem.fromJson(data["item"]);
    _runChange(
      TransactionShoppingListRemoveItem(
        household: household,
        shoppinglist: ShoppingList.fromJson(data["shoppinglist"]),
        item: item,
      ),
      forceOffline: true,
      saveTransaction: false,
    );
    removeLocally(item, data["shoppinglist"]["id"]);
  }

  Future<void> search(String query) => refresh(query: query);

  /// Sends or stores [send], the change of lists that are shown changed
  /// already. A refresh that read the lists meanwhile shows nothing.
  Future<T> _sendChange<T>(Future<T> Function() send) async {
    _changesInFlight++;
    try {
      return await send();
    } finally {
      _changesInFlight--;
      _localChanges++;
      if (_changesInFlight == 0 && _refreshSkipped && !isClosed) {
        _refreshSkipped = false;
        unawaited(refresh());
      }
    }
  }

  Future<T> _runChange<T>(
    Transaction<T> t, {
    bool forceOffline = false,
    bool saveTransaction = true,
  }) =>
      _sendChange(() => TransactionHandler.getInstance().runTransaction(
            t,
            forceOffline: forceOffline,
            saveTransaction: saveTransaction,
          ));

  Future<void> add(Item item) async {
    final shoppinglist = state.selectedShoppinglist;
    addLocally(ShoppinglistItem.fromItem(item: item));
    // Read the state again, it now contains the added item
    final _state = state;
    if (_state is SearchShoppinglistCubitState) {
      emit(_state.toStateWithoutSearch());
    }
    if (shoppinglist == null) return;
    await _runChange(TransactionShoppingListAddItem(
      household: household,
      shoppinglist: shoppinglist,
      item: item,
    ));
    await refresh();
  }

  /// Adds a recent item to the selected list again. Unless
  /// [keepDescription] is set, it is added without its last description
  /// (e.g. the quantity of an earlier recipe).
  Future<void> addRecent(
    ItemWithDescription item, {
    bool keepDescription = false,
  }) =>
      add(keepDescription ? item : item.copyWith(description: ''));

  void addLocally(ShoppinglistItem item, [int? shoppinglistId]) {
    final _state = state;
    shoppinglistId ??= _state.selectedShoppinglist?.id;
    if (shoppinglistId == null) return;
    final shoppinglist = _state.shoppinglists[shoppinglistId];
    if (shoppinglist == null) return;

    _localChanges++;
    final l = List.of(shoppinglist.items);
    // Items added by name have no id until the server created them
    l.removeWhere(
        (e) => (item.id != null && e.id == item.id) || e.name == item.name);
    l.add(item);
    ShoppinglistSorting.sortShoppinglistItems(l, state.sorting);
    final recent = List.of(shoppinglist.recentItems);
    recent.removeWhere((e) => e.name == item.name);
    if (_state is SearchShoppinglistCubitState) {
      final result = List.of(_state.result);
      final index = result.indexWhere(item.isSameItem);
      if (index >= 0) {
        result.removeAt(index);
        result.insert(
          index,
          item,
        );
      }
      emit(_state.copyWith(
        shoppinglists: _replaceAndUpdateShoppingLists(_state.shoppinglists,
            shoppinglist.copyWith(items: l, recentItems: recent)),
        result: result,
      ));
    } else {
      emit(state.copyWith(
        shoppinglists: _replaceAndUpdateShoppingLists(_state.shoppinglists,
            shoppinglist.copyWith(items: l, recentItems: recent)),
      ));
    }
  }

  Future<void> remove(ShoppinglistItem item) async {
    final _state = state;
    removeLocally(item);
    if (!await _runChange(TransactionShoppingListRemoveItem(
      household: household,
      shoppinglist: _state.selectedShoppinglist!,
      item: item,
    ))) {
      await refresh();
    }
  }

  void removeLocally(ShoppinglistItem item, [int? shoppinglistId]) {
    final _state = state;
    shoppinglistId ??= _state.selectedShoppinglist?.id;
    if (shoppinglistId == null) return;
    final shoppinglist = _state.shoppinglists[shoppinglistId];
    if (shoppinglist == null) return;

    _localChanges++;
    final l = List.of(shoppinglist.items);
    l.removeWhere((e) => e.name == item.name);
    final recent = List.of(shoppinglist.recentItems);
    recent.removeWhere((e) => e.name == item.name);
    recent.insert(0, ItemWithDescription.fromItem(item: item));
    if (_state is SearchShoppinglistCubitState) {
      final result = List.of(_state.result);
      final index = result.indexOf(item);
      if (index >= 0) {
        result.removeAt(index);
        result.insert(
          index,
          ItemWithDescription.fromItem(
            item: item,
            description: item.description,
          ),
        );
      }
      emit(_state.copyWith(
          shoppinglists: _replaceAndUpdateShoppingLists(_state.shoppinglists,
              shoppinglist.copyWith(items: l, recentItems: recent)),
          result: result));
    } else {
      emit(state.copyWith(
        shoppinglists: _replaceAndUpdateShoppingLists(_state.shoppinglists,
            shoppinglist.copyWith(items: l, recentItems: recent)),
      ));
    }
  }

  void selectItem(ShoppinglistItem item) {
    final l = List.of(state.selectedListItems);
    if (l.contains(item)) {
      l.remove(item);
    } else {
      l.insert(0, item);
    }
    emit(state.copyWith(selectedListItems: l));
  }

  /// Checks off [item] of the shared list with the id [shoppinglistId] while
  /// another list is shown: it leaves the shared list, and so every list, and
  /// becomes a recent item of the shared list. Works offline.
  Future<void> removeShared(int shoppinglistId, ShoppinglistItem item) async {
    final shoppinglist = state.shoppinglists[shoppinglistId];
    if (shoppinglist == null) return;
    removeLocally(item, shoppinglistId);
    emit(state.copyWith(
      selectedSharedItems: state.selectedSharedItems
          .where((e) => !_isSharedItem(e, shoppinglistId, item))
          .toList(),
    ));
    if (!await _runChange(TransactionShoppingListRemoveItem(
      household: household,
      shoppinglist: shoppinglist,
      item: item,
    ))) {
      await refresh();
    }
  }

  /// Marks or unmarks [item] of the shared list with the id [shoppinglistId],
  /// like [selectItem] for the items of the shown list
  void selectSharedItem(int shoppinglistId, ShoppinglistItem item) {
    final l = List.of(state.selectedSharedItems);
    final index =
        l.indexWhere((e) => _isSharedItem(e, shoppinglistId, item));
    if (index >= 0) {
      l.removeAt(index);
    } else {
      l.insert(0, (shoppinglistId: shoppinglistId, item: item));
    }
    emit(state.copyWith(selectedSharedItems: l));
  }

  static bool _isSharedItem(
    SharedShoppinglistItem shared,
    int shoppinglistId,
    ShoppinglistItem item,
  ) =>
      shared.shoppinglistId == shoppinglistId && _sameEntry(shared.item, item);

  // Items added offline by name have no id yet
  static bool _sameEntry(ShoppinglistItem a, ShoppinglistItem b) =>
      a.isSameItem(b) || a.name == b.name;

  /// Checks off the marked items of shared lists, one removal per list
  Future<void> _confirmRemoveShared() async {
    final selected = state.selectedSharedItems;
    if (selected.isEmpty) return;
    emit(state.copyWith(selectedSharedItems: const []));
    final byList = groupBy(selected, (e) => e.shoppinglistId);
    for (final MapEntry(key: id, value: entries) in byList.entries) {
      final shoppinglist = state.shoppinglists[id];
      if (shoppinglist == null) continue;
      final items = entries.map((e) => e.item).toList();
      for (final item in items) {
        removeLocally(item, id);
      }
      if (!await _runChange(TransactionShoppingListRemoveItems(
        household: household,
        shoppinglist: shoppinglist,
        items: items,
      ))) {
        await refresh();
      }
    }
  }

  Future<void> confirmRemove() async {
    await _confirmRemoveShared();
    final _state = state;
    if (_state.selectedShoppinglist == null ||
        _state.selectedListItems.isEmpty) {
      return;
    }
    _localChanges++;
    final selectedItems = _state.selectedListItems
        .sorted((a, b) => a.id?.compareTo(b.id ?? 0) ?? -1);
    final l = List.of(_state.selectedShoppinglist!.items);
    l.removeWhere(selectedItems.contains);
    final recent = List.of(_state.selectedShoppinglist!.recentItems);
    recent.insertAll(
      0,
      selectedItems.map((e) => ItemWithDescription.fromItem(item: e)),
    );

    if (_state is SearchShoppinglistCubitState) {
      final result = List.of(_state.result);
      for (final item in selectedItems) {
        final index = result.indexOf(item);
        if (index >= 0) {
          result.removeAt(index);
          result.insert(
            index,
            ItemWithDescription.fromItem(item: item),
          );
        }
      }
      emit(_state.copyWith(
        shoppinglists: _replaceAndUpdateShoppingLists(
            _state.shoppinglists,
            _state.selectedShoppinglist!
                .copyWith(items: l, recentItems: recent)),
        result: result,
        selectedListItems: [],
      ));
    } else {
      emit(_state.copyWith(
          shoppinglists: _replaceAndUpdateShoppingLists(
              _state.shoppinglists,
              _state.selectedShoppinglist!
                  .copyWith(items: l, recentItems: recent)),
          selectedListItems: []));
    }
    if (!await _runChange(TransactionShoppingListRemoveItems(
      household: household,
      shoppinglist: _state.selectedShoppinglist!,
      items: selectedItems,
    ))) {
      await refresh();
    }
  }

  /// Checks off every item the selected list shows, as if each was bought:
  /// its own ones and the ones of shared lists. They become recent items of
  /// the list they were on. Returns the checked off items by the id of their
  /// list, so that [restoreItems] can undo it. Works offline: the removal is
  /// sent once the server is reachable.
  Map<int, List<ShoppinglistItem>> removeAll() {
    final _state = state;
    final selected = _state.selectedShoppinglist;
    if (selected == null) return const {};

    final removals = [
      (selected, List.of(selected.items)),
      for (final shared in _state.sharedShoppinglists)
        (shared, List.of(selected.offeredSharedItems(shared))),
    ].where((e) => e.$1.id != null && e.$2.isNotEmpty).toList();
    if (removals.isEmpty) return const {};

    _localChanges++;
    var shoppinglists = _state.shoppinglists;
    for (final (list, items) in removals) {
      bool isRemoved(Item item) => items.any((e) => e.name == item.name);
      shoppinglists = _replaceAndUpdateShoppingLists(
        shoppinglists,
        list.copyWith(
          items: list.items.whereNot(isRemoved).toList(),
          recentItems: [
            ...items.map((e) => ItemWithDescription.fromItem(item: e)),
            ...list.recentItems.whereNot(isRemoved),
          ],
        ),
      );
    }
    emit(_state.copyWith(
      shoppinglists: shoppinglists,
      selectedListItems: [],
      selectedSharedItems: [],
    ));
    _pendingRemoval = _sendRemovals(removals);

    return {for (final (list, items) in removals) list.id!: items};
  }

  // One after the other, each one updates the stored lists
  Future<void> _sendRemovals(
    List<(ShoppingList, List<ShoppinglistItem>)> removals,
  ) async {
    bool failed = false;
    for (final (shoppinglist, items) in removals) {
      if (!await _runChange(TransactionShoppingListRemoveItems(
        household: household,
        shoppinglist: shoppinglist,
        items: items,
      ))) {
        failed = true;
      }
    }
    if (failed) await refresh();
  }

  /// Puts [removed] items back on their lists (by list id) with their
  /// descriptions, e.g. to undo [removeAll]. Works offline.
  Future<void> restoreItems(Map<int, List<ShoppinglistItem>> removed) async {
    final restoring = <(ShoppingList, ShoppinglistItem)>[];
    for (final MapEntry(key: id, value: items) in removed.entries) {
      final shoppinglist = state.shoppinglists[id];
      if (shoppinglist == null) continue;
      for (final item in items) {
        addLocally(item, id);
        restoring.add((shoppinglist, item));
      }
    }
    if (restoring.isEmpty) return;

    // The items are sent again only after their removal was handled, so that
    // the server never receives both in the wrong order
    await _pendingRemoval;
    for (final (shoppinglist, item) in restoring) {
      await _runChange(TransactionShoppingListAddItem(
        household: household,
        shoppinglist: shoppinglist,
        item: item,
      ));
    }
    await refresh();
  }

  /// Creates a shopping list named [name] and selects it. Needs the server;
  /// returns false if it did not create the list.
  Future<bool> addShoppingList(String name) async {
    final known = state.shoppinglists.keys.toSet();
    if (!await ApiService.getInstance()
        .addShoppingList(household, ShoppingList(name: name))) {
      return false;
    }

    ShoppingList? created;
    // A refresh that was already running might not know the new list yet
    for (int i = 0; i < 2 && created == null; i++) {
      await refresh();
      created = state.shoppinglists.values.firstWhereOrNull(
        (e) => !known.contains(e.id) && e.name == name,
      );
    }
    if (created != null) setShoppingList(created);

    return true;
  }

  /// Moves [items] of the selected list to [target]. An item that is on
  /// [target] already keeps its entry there and the descriptions of both are
  /// merged. Works offline: the move is sent once the server is reachable.
  Future<bool> moveItems(
    List<ShoppinglistItem> items,
    ShoppingList target,
  ) async {
    final source = state.selectedShoppinglist;
    final latestTarget = state.shoppinglists[target.id];
    if (source == null ||
        latestTarget == null ||
        source.id == latestTarget.id) {
      return false;
    }
    // The latest entries, their descriptions might have changed meanwhile
    final moving = items
        .map((e) => source.items.firstWhereOrNull(e.isSameItem))
        .nonNulls
        .toList();
    if (moving.isEmpty) return false;

    _localChanges++;
    final moved = moveItemsBetweenLists(source, latestTarget, moving);
    final _state = state;
    final shoppinglists = _replaceAndUpdateShoppingLists(
      _replaceAndUpdateShoppingLists(_state.shoppinglists, moved.source),
      moved.target,
    );
    emit(_state.copyWith(
      shoppinglists: shoppinglists,
      selectedListItems: _state.selectedListItems
          .where((e) => !moving.any(e.isSameItem))
          .toList(),
    ));

    final res = await _runChange(TransactionShoppingListMoveItems(
      household: household,
      source: source,
      target: latestTarget,
      items: moving,
    ));
    await refresh();

    return res;
  }

  void incrementSorting() {
    setSorting(ShoppinglistSorting
        .values[(state.sorting.index + 1) % ShoppinglistSorting.values.length]);
  }

  void setSorting(ShoppinglistSorting sorting, [bool savePreference = true]) {
    if (state is! SearchShoppinglistCubitState &&
        state.selectedShoppinglist != null &&
        state.selectedShoppinglist?.items != const []) {
      state.shoppinglists.forEach((_, l) =>
          ShoppinglistSorting.sortShoppinglistItems(l.items, sorting));
    }
    if (savePreference) {
      PreferenceStorage.getInstance()
          .writeInt(key: 'itemSorting', value: sorting.index);
    }
    emit(state.copyWith(sorting: sorting));
  }

  void setShoppingList(ShoppingList shoppingList) {
    if (shoppingList.id != null) {
      PreferenceStorage.getInstance().writeInt(
        key: 'selectedShoppinglist',
        value: shoppingList.id!,
      );
    }
    emit(state.copyWith(
      selectedListItems:
          shoppingList.id != state.selectedShoppinglistId ? [] : null,
      selectedSharedItems:
          shoppingList.id != state.selectedShoppinglistId ? [] : null,
      selectedShoppinglistId: shoppingList.id,
    ));
  }

  /// Shows [category] again in the selected list. Returns false if the server
  /// did not save it.
  ///
  /// The server replaces the whole set of hidden categories, so the set is
  /// taken from the server first: the shown lists may be older (cache, a
  /// change made in the categories page) and would bring back categories
  /// hidden meanwhile.
  Future<bool> showCategory(Category category) async {
    final shoppingList = state.selectedShoppinglist;
    if (shoppingList == null || !shoppingList.hidesCategory(category)) {
      return true;
    }

    final current = (await ApiService.getInstance().getShoppingLists(household))
        ?.firstWhereOrNull((e) => e.id == shoppingList.id);
    // without the current set nothing is sent, the old one could overwrite it
    if (current == null || isClosed) return false;

    final updated = shoppingList.copyWith(
      hiddenCategories: current.hiddenCategories
          .whereNot((id) => id == category.id)
          .toList(),
    );
    _localChanges++;
    emit(state.copyWith(
      shoppinglists:
          _replaceAndUpdateShoppingLists(state.shoppinglists, updated),
    ));
    final res = await _sendChange(() => ApiService.getInstance()
        .updateShoppingList(updated, updateHiddenCategories: true));
    await refresh();

    return res;
  }

  /// Reloads the lists. A running refresh is reused unless [reload] is set,
  /// which callers use after the lists changed on the server: the running
  /// refresh may have read them before that change.
  Future<void> refresh({String? query, bool reload = false}) {
    final state = this.state;
    if (state is SearchShoppinglistCubitState) {
      query = query ?? state.query;
    }
    // A running refresh is reused only if it can know every change shown
    if (reload ||
        _refreshThread == null ||
        query != _refreshCurrentQuery ||
        _refreshLocalChanges != _localChanges) {
      _refreshCurrentQuery = query;
      _refreshLocalChanges = _localChanges;
      final run = ++_refreshRun;
      _refreshThread = _runRefresh(query, run);
    }

    return _refreshThread!;
  }

  // Never leaves a finished or failed refresh behind, which would be reused
  // by every later call and so stop all further refreshes
  Future<void> _runRefresh(String? query, int run) async {
    try {
      await _refresh(query, run, _localChanges);
    } catch (e) {
      debugPrint("Refreshing the shopping lists failed: $e");
    } finally {
      if (run == _refreshRun) _refreshThread = null;
    }
  }

  Future<Map<int, ShoppingList>> fetchShoppingLists(
      [bool forceOffline = false]) async {
    final shoppingLists = await TransactionHandler.getInstance()
        .runTransaction(
          TransactionShoppingListGet(household: household),
          forceOffline: forceOffline,
        )
        // a hidden Omni list is not shown, nor are its items in other lists
        .then((lists) => Map.fromEntries(lists
            .where((e) => !e.hidden)
            .map((e) => e.id != null ? MapEntry(e.id!, e) : null)
            .nonNulls));

    shoppingLists.forEach((_, l) =>
        ShoppinglistSorting.sortShoppinglistItems(l.items, state.sorting));
    if (!forceOffline && shoppingLists.isNotEmpty) {
      LocationService.syncGeofences(household, shoppingLists.values);
    }

    return shoppingLists;
  }

  Future<List<Category>> fetchCategories([bool forceOffline = false]) {
    return TransactionHandler.getInstance().runTransaction(
      TransactionCategoriesGet(household: household),
      forceOffline: forceOffline,
    );
  }

  Future<void> _initialLoad() async {
    final shoppingLists = await fetchShoppingLists(true);

    ShoppingList? shoppingList = state.selectedShoppinglist;
    if (await PreferenceStorage.getInstance()
            .readBool(key: "restoreLastShoppingList") ??
        false) {
      int? id = await PreferenceStorage.getInstance()
          .readInt(key: "selectedShoppinglist");
      if (id != null) {
        shoppingList ??=
            shoppingLists.values.firstWhereOrNull((s) => s.id == id);
      }
    }
    // the default list is flagged by the server (fallback: lowest id), not the first in the manual order
    shoppingList ??= ShoppingList.defaultOf(shoppingLists.values);

    if (shoppingList == null) return;

    Future<List<Category>> categories = fetchCategories(true);

    final resState = LoadingShoppinglistCubitState(
      shoppinglists: shoppingLists,
      selectedShoppinglistId: shoppingList.id,
      categories: await categories,
      sorting: state.sorting,
      selectedListItems: state.selectedListItems
          .map((e) =>
              shoppingList!.items.firstWhereOrNull(e.isSameItem))
          .nonNulls
          .toList(),
    );

    if (state is LoadingShoppinglistCubitState) {
      emit(resState);
      _handleRequestedShoppingList();
    }
  }

  Future<void> _refresh(String? query, int run, int localChanges) async {
    // Get required information
    late ShoppinglistCubitState resState;
    if (state.selectedShoppinglistId == null ||
        (state.selectedShoppinglist?.items.isEmpty ?? true) &&
            (state.selectedShoppinglist?.recentItems.isEmpty ?? true) &&
            (query == null || query.isEmpty)) {
      emit(LoadingShoppinglistCubitState(
        selectedShoppinglistId: state.selectedShoppinglistId,
        shoppinglists: state.shoppinglists,
        sorting: state.sorting,
        categories: state.categories,
        selectedListItems: state.selectedListItems,
        selectedSharedItems: state.selectedSharedItems,
      ));
    }

    final shoppingLists = await fetchShoppingLists();

    int? selectedShoppinglistId = state.selectedShoppinglistId;
    if (selectedShoppinglistId != null &&
        !shoppingLists.containsKey(selectedShoppinglistId)) {
      selectedShoppinglistId = null;
    }
    selectedShoppinglistId ??= ShoppingList.defaultOf(shoppingLists.values)?.id;

    if (selectedShoppinglistId == null) return;

    final shoppinglist = shoppingLists[selectedShoppinglistId];

    Future<List<Category>> categories = fetchCategories();

    if (query != null && query.isNotEmpty) {
      // Split query into name and description
      final splitIndex = query.indexOf(',');
      String queryName = query.trim();
      String? queryDescription;
      if (splitIndex >= 0) {
        queryName = query.substring(0, splitIndex).trim();
        queryDescription = query.substring(splitIndex + 1).trim();
      }

      Future<List<Item>> searchItems = TransactionHandler.getInstance()
          .runTransaction(
            TransactionShoppingListSearchItem(
              household: household,
              query: queryName,
            ),
          )
          .then((items) => items
              .map((e) => ItemWithDescription.fromItem(
                    item: e,
                    description: queryDescription,
                  ))
              .toList());

      List<Item> loadedItems = await searchItems;

      _mergeShoppinglistItems(loadedItems, shoppinglist?.items);
      if (loadedItems.isEmpty ||
          !loadedItems.any((e) =>
              normalizeItemName(e.name) == normalizeItemName(queryName))) {
        loadedItems.add(ItemWithDescription(
          name: queryName,
          description: queryDescription ?? '',
        ));
      }
      resState = SearchShoppinglistCubitState(
        shoppinglists: shoppingLists,
        selectedShoppinglistId: selectedShoppinglistId,
        result: loadedItems,
        query: query,
        categories: await categories,
        sorting: state.sorting,
        selectedListItems: state.selectedListItems
            .map((e) =>
                shoppinglist?.items.firstWhereOrNull(e.isSameItem))
            .nonNulls
            .toList(),
        selectedSharedItems: _latestSharedItems(shoppingLists),
      );
    } else {
      resState = ShoppinglistCubitState(
        shoppinglists: shoppingLists,
        selectedShoppinglistId: selectedShoppinglistId,
        categories: await categories,
        sorting: state.sorting,
        selectedListItems: state.selectedListItems
            .map((e) =>
                shoppinglist?.items.firstWhereOrNull(e.isSameItem))
            .nonNulls
            .toList(),
        selectedSharedItems: _latestSharedItems(shoppingLists),
      );
    }
    // A newer refresh shows its result instead
    if (isClosed || run != _refreshRun) return;
    // A change made meanwhile stays shown, a new refresh reads it once the
    // server or the cache has it
    if (localChanges != _localChanges || _changesInFlight > 0) {
      if (_changesInFlight > 0) {
        _refreshSkipped = true;
      } else {
        unawaited(refresh(query: query));
      }
      return;
    }
    emit(resState);
    _handleRequestedShoppingList();
  }

  /// The marked items of shared lists that are still on their list, with
  /// their latest values
  List<SharedShoppinglistItem> _latestSharedItems(
    Map<int, ShoppingList> shoppingLists,
  ) =>
      state.selectedSharedItems
          .map((e) {
            final item = shoppingLists[e.shoppinglistId]
                ?.items
                .firstWhereOrNull((i) => _sameEntry(i, e.item));
            return item == null
                ? null
                : (shoppinglistId: e.shoppinglistId, item: item);
          })
          .nonNulls
          .toList();

  void _mergeShoppinglistItems(
    List<Item> items,
    List<ShoppinglistItem>? shoppinglist,
  ) {
    if (shoppinglist == null || shoppinglist.isEmpty) return;
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final shoppinglistItem = shoppinglist.firstWhereOrNull(
          (e) => item.id != null ? e.id == item.id : e.name == item.name);
      if (shoppinglistItem != null) {
        items.removeAt(i);
        items.insert(i, shoppinglistItem);
      }
    }
  }

  Map<int, ShoppingList> _replaceAndUpdateShoppingLists(
      Map<int, ShoppingList> shoppinglists, ShoppingList shoppingList) {
    if (shoppingList.id == null) return shoppinglists;

    final res = Map.of(shoppinglists);
    res[shoppingList.id!] = shoppingList;
    return res;
  }
}

class ShoppinglistCubitState extends Equatable {
  final Map<int, ShoppingList> shoppinglists;
  final int? selectedShoppinglistId;
  final List<Category> categories;
  final ShoppinglistSorting sorting;
  final List<ShoppinglistItem> selectedListItems;

  /// Marked items of shared lists shown in the selected list
  final List<SharedShoppinglistItem> selectedSharedItems;
  final ShoppingList? _selectedShoppinglist;

  const ShoppinglistCubitState._({
    this.shoppinglists = const {},
    this.categories = const [],
    this.sorting = ShoppinglistSorting.alphabetical,
    this.selectedListItems = const [],
    this.selectedSharedItems = const [],
    this.selectedShoppinglistId = null,
  }) : this._selectedShoppinglist = null;

  ShoppinglistCubitState({
    this.shoppinglists = const {},
    required this.selectedShoppinglistId,
    this.categories = const [],
    this.sorting = ShoppinglistSorting.alphabetical,
    this.selectedListItems = const [],
    this.selectedSharedItems = const [],
  }) : _selectedShoppinglist = shoppinglists[selectedShoppinglistId];

  ShoppingList? get selectedShoppinglist => _selectedShoppinglist;

  /// The shared lists whose items the selected list shows as well
  List<ShoppingList> get sharedShoppinglists =>
      selectedShoppinglist?.sharedListsOf(shoppinglists.values) ?? const [];

  /// Whether the selected list shows any item of a shared list
  bool get hasSharedItems => sharedShoppinglists
      .any((e) => selectedShoppinglist!.offeredSharedItems(e).isNotEmpty);

  ShoppinglistCubitState copyWith({
    Map<int, ShoppingList>? shoppinglists,
    int? selectedShoppinglistId,
    List<Category>? categories,
    ShoppinglistSorting? sorting,
    List<ShoppinglistItem>? selectedListItems,
    List<SharedShoppinglistItem>? selectedSharedItems,
  }) =>
      ShoppinglistCubitState(
        shoppinglists: shoppinglists ?? this.shoppinglists,
        selectedShoppinglistId:
            selectedShoppinglistId ?? this.selectedShoppinglistId,
        categories: categories ?? this.categories,
        sorting: sorting ?? this.sorting,
        selectedListItems: selectedListItems ?? this.selectedListItems,
        selectedSharedItems: selectedSharedItems ?? this.selectedSharedItems,
      );

  @override
  List<Object?> get props => [
        shoppinglists,
        selectedShoppinglistId,
        categories,
        sorting,
        selectedListItems,
        selectedSharedItems,
      ];
}

class LoadingShoppinglistCubitState extends ShoppinglistCubitState {
  const LoadingShoppinglistCubitState({
    super.sorting,
    super.selectedShoppinglistId,
    super.shoppinglists,
    super.categories,
    super.selectedListItems,
    super.selectedSharedItems,
  }) : super._();

  @override
  ShoppinglistCubitState copyWith({
    Map<int, ShoppingList>? shoppinglists,
    int? selectedShoppinglistId,
    List<ShoppinglistItem>? listItems,
    List<ItemWithDescription>? recentItems,
    List<Category>? categories,
    ShoppinglistSorting? sorting,
    List<ShoppinglistItem>? selectedListItems,
    List<SharedShoppinglistItem>? selectedSharedItems,
  }) =>
      LoadingShoppinglistCubitState(
        sorting: sorting ?? this.sorting,
        shoppinglists: shoppinglists ?? this.shoppinglists,
        selectedShoppinglistId:
            selectedShoppinglistId ?? this.selectedShoppinglistId,
        categories: categories ?? this.categories,
        selectedListItems: selectedListItems ?? this.selectedListItems,
        selectedSharedItems: selectedSharedItems ?? this.selectedSharedItems,
      );
}

class SearchShoppinglistCubitState extends ShoppinglistCubitState {
  final String query;
  final List<Item> result;

  SearchShoppinglistCubitState({
    super.shoppinglists = const {},
    required super.selectedShoppinglistId,
    super.categories = const [],
    super.sorting = ShoppinglistSorting.alphabetical,
    this.query = "",
    this.result = const [],
    super.selectedListItems,
    super.selectedSharedItems,
  });

  @override
  ShoppinglistCubitState copyWith({
    Map<int, ShoppingList>? shoppinglists,
    int? selectedShoppinglistId,
    List<Category>? categories,
    ShoppinglistSorting? sorting,
    List<Item>? result,
    List<ShoppinglistItem>? selectedListItems,
    List<SharedShoppinglistItem>? selectedSharedItems,
  }) =>
      SearchShoppinglistCubitState(
        shoppinglists: shoppinglists ?? this.shoppinglists,
        selectedShoppinglistId:
            selectedShoppinglistId ?? this.selectedShoppinglistId,
        sorting: sorting ?? this.sorting,
        categories: categories ?? this.categories,
        query: query,
        result: result ?? this.result,
        selectedListItems: selectedListItems ?? this.selectedListItems,
        selectedSharedItems: selectedSharedItems ?? this.selectedSharedItems,
      );

  ShoppinglistCubitState toStateWithoutSearch() => ShoppinglistCubitState(
        shoppinglists: shoppinglists,
        selectedShoppinglistId:
            selectedShoppinglistId ?? this.selectedShoppinglistId,
        sorting: sorting,
        categories: categories,
        selectedListItems: selectedListItems,
        selectedSharedItems: selectedSharedItems,
      );

  @override
  List<Object?> get props => super.props + [result, query];
}

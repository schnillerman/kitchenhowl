import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';
import 'package:kitchenowl/cubits/settings_cubit.dart';
import 'package:kitchenowl/cubits/shoppinglist_cubit.dart';
import 'package:kitchenowl/enums/shoppinglist_sorting.dart';
import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_categories_page.dart';
import 'package:kitchenowl/pages/items_category_page.dart';
import 'package:kitchenowl/services/location_service.dart';
import 'package:kitchenowl/widgets/choice_scroll.dart';
import 'package:kitchenowl/widgets/shopping_list/shopping_list_choice_chip.dart';
import 'package:kitchenowl/widgets/shopping_list/sliver_shopinglist_item_view.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class ShoppinglistPage extends StatefulWidget {
  const ShoppinglistPage({super.key});

  @override
  _ShoppinglistPageState createState() => _ShoppinglistPageState();
}

class _ShoppinglistPageState extends State<ShoppinglistPage>
    with WidgetsBindingObserver {
  final TextEditingController searchController = TextEditingController();
  bool _checkingLocation = false;
  // The shopping list whose location the user is currently at and that was
  // already offered/switched to. Reset once the user leaves the location.
  int? _handledLocationShoppingListId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    searchController.text = cubit.query;
    if (BlocProvider.of<SettingsCubit>(context).state.shoppingListKeepAwake) {
      WakelockPlus.enable();
    }
    if (cubit.state.shoppinglists.isNotEmpty) {
      _checkLocation();
    } else {
      cubit.stream
          .firstWhere((state) => state.shoppinglists.isNotEmpty)
          .then((_) => _checkLocation())
          .catchError((_) {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkLocation();
  }

  /// Switches to the shopping list assigned to the current location
  Future<void> _checkLocation() async {
    if (_checkingLocation || !mounted) return;
    final settings = BlocProvider.of<SettingsCubit>(context).state.location;
    if (!settings.enabled || !settings.autoSwitch) return;
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    if (!cubit.state.shoppinglists.values
        .any((list) => list.locations.isNotEmpty)) {
      return;
    }

    _checkingLocation = true;
    try {
      final position = await LocationService.getCurrentPosition();
      if (position == null || !mounted) return;
      final match = LocationService.findShoppingListAt(
        cubit.state.shoppinglists.values,
        position.latitude,
        position.longitude,
      );
      if (match == null) {
        _handledLocationShoppingListId = null;
        return;
      }
      final (shoppingList, location) = match;
      if (shoppingList.id == _handledLocationShoppingListId) return;
      _handledLocationShoppingListId = shoppingList.id;
      if (shoppingList.id == cubit.state.selectedShoppinglistId) return;

      if (settings.confirmSwitch) {
        final confirmed = await askForConfirmation(
          context: context,
          title: Text(AppLocalizations.of(context)!.locationSwitchConfirmTitle),
          content: Text(
            AppLocalizations.of(context)!.locationSwitchConfirmContent(
              (location.name?.isNotEmpty ?? false)
                  ? location.name!
                  : shoppingList.name,
              shoppingList.name,
            ),
          ),
          confirmText: AppLocalizations.of(context)!.yes,
          confirmBackgroundColor: null,
          confirmForegroundColor: null,
        );
        if (!confirmed || !mounted) return;
        cubit.setShoppingList(shoppingList);
      } else {
        cubit.setShoppingList(shoppingList);
        showSnackbar(
          context: context,
          width: null,
          content: Text(
            AppLocalizations.of(context)!.locationSwitched(shoppingList.name),
          ),
        );
      }
    } finally {
      _checkingLocation = false;
    }
  }

  /// Opens the categories of [shoppingList]: order, visibility, and adding,
  /// renaming or deleting categories of the household
  Future<void> _manageCategories(ShoppingList shoppingList) async {
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => BlocProvider(
        create: (context) => HouseholdUpdateCubit(cubit.household),
        child: HouseholdSettingsShoppinglistCategoriesPage(
          shoppingListId: shoppingList.id!,
        ),
      ),
    ));
    if (mounted) cubit.refresh(reload: true);
  }

  /// Selection mode to change the category of several items of the list or
  /// to move them to another list
  Future<void> _selectItems(ShoppinglistCubitState state) async {
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    final settings = BlocProvider.of<SettingsCubit>(context).state;
    final source = state.selectedShoppinglist!;
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      builder: (context) => ItemsCategoryPage<ShoppinglistItem>(
        items: source.items,
        canChangeCategory: !App.isOffline,
        moveTargets: state.shoppinglists.values
            .where((list) => list.id != source.id)
            .toList(),
        onMoveToList: cubit.moveItems,
        categories: source.sortCategories(state.categories),
        shoppingListStyle: ShoppingListStyle(
          listStyle: settings.listStyle,
          isList: settings.shoppingListListView,
          gridSize: settings.gridSize,
          allRaised: true,
        ),
      ),
    ));
    await cubit.refresh();
  }

  /// Checks off all items the selected list shows, shared ones included,
  /// after a confirmation. The snackbar offers to undo it.
  Future<void> _checkOffAll(ShoppinglistCubitState state) async {
    final shoppingList = state.selectedShoppinglist!;
    final count = state.sharedShoppinglists.fold(
      shoppingList.items.length,
      (sum, shared) => sum + shoppingList.offeredSharedItems(shared).length,
    );
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    final confirmed = await askForConfirmation(
      context: context,
      title: Text(AppLocalizations.of(context)!.shoppingListCheckOffAll),
      content: Text(
        AppLocalizations.of(context)!.shoppingListCheckOffAllConfirmation(
          count,
          shoppingList.name,
        ),
      ),
      confirmText: AppLocalizations.of(context)!.shoppingListCheckOffAll,
    );
    if (!confirmed || !mounted) return;

    final removed = cubit.removeAll();
    if (removed.isEmpty) return;
    showSnackbar(
      context: context,
      width: null,
      duration: const Duration(seconds: 8),
      content: Text(
        AppLocalizations.of(context)!.shoppingListCheckedOffAll(
          removed.values.fold(0, (sum, items) => sum + items.length),
        ),
      ),
      action: SnackBarAction(
        label: AppLocalizations.of(context)!.undo,
        onPressed: () => cubit.restoreItems(removed),
      ),
    );
  }

  /// Asks for a name, creates the shopping list and selects it
  Future<void> _addShoppingList() async {
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    final name = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => TextDialog(
        title: AppLocalizations.of(context)!.addShoppingList,
        doneText: AppLocalizations.of(context)!.add,
        hintText: AppLocalizations.of(context)!.name,
        isInputValid: (s) => s.trim().isNotEmpty,
      ),
    );
    if (name == null || name.trim().isEmpty) return;

    final created = await cubit.addShoppingList(name.trim());
    if (created) return;
    if (!mounted) return;
    showSnackbar(
      context: context,
      content: Text(AppLocalizations.of(context)!.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = BlocProvider.of<ShoppinglistCubit>(context);
    // rebuilds when the server answers after the page was built
    final serverInfo = context.watch<ServerInfoCubit>().state;
    final manageCategories = serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistCategoryOrdering &&
        !App.isOffline;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 70,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: BlocListener<ShoppinglistCubit, ShoppinglistCubitState>(
                bloc: cubit,
                listener: (context, state) {
                  if (state is! SearchShoppinglistCubitState &&
                      state is! LoadingShoppinglistCubitState) {
                    if (searchController.text.isNotEmpty) {
                      searchController.clear();
                    }
                  }
                },
                child: SearchTextField(
                  controller: searchController,
                  onSearch: (s) => cubit.search(s),
                  onSubmitted: () {
                    final state = cubit.state;
                    if (state is SearchShoppinglistCubitState) {
                      if (state.result.first is! ShoppinglistItem) {
                        cubit.add(state.result.first);
                      }
                    } else {
                      cubit.search(searchController.text);
                    }
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<ShoppinglistCubit, ShoppinglistCubitState>(
              bloc: cubit,
              builder: (context, state) {
                // Lists with items first, then the empty ones. Within both
                // groups the order from the household settings is kept (the
                // map keeps the order sent by the server). The Omni list is
                // always the first one.
                final shoppinglistOmni = serverInfo.shoppinglistOmni;
                var shoppingLists = [
                  ...state.shoppinglists.values
                      .where((list) => list.items.isNotEmpty),
                  ...state.shoppinglists.values
                      .where((list) => list.items.isEmpty),
                ];
                if (shoppinglistOmni) {
                  shoppingLists = ShoppingList.omniFirst(shoppingLists);
                }
                final selectedIndex = shoppingLists.indexWhere(
                  (list) => list.id == state.selectedShoppinglistId,
                );
                final header = LeftRightWrap(
                  left: (state.shoppinglists.length < 2)
                      ? const SizedBox()
                      : ChoiceScroll(
                          // The header moves in the widget tree with the state
                          // of the page: keep the scroll offset across this
                          key: const PageStorageKey('shoppingListRow'),
                          selectedIndex:
                              selectedIndex < 0 ? null : selectedIndex,
                          children: shoppingLists
                              .map(
                                (shoppinglist) => ShoppingListChoiceChip(
                                  shoppingList: shoppinglist,
                                  symbolOnly:
                                      shoppinglistOmni && shoppinglist.isOmni,
                                  selected: shoppinglist.id ==
                                      state.selectedShoppinglistId,
                                  onSelected: (bool selected) {
                                    if (selected) {
                                      cubit.setShoppingList(
                                        shoppinglist,
                                      );
                                    }
                                  },
                                ),
                              )
                              .toList(),
                        ),
                  right: Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Creating a list needs the server
                        if (!App.isOffline)
                          IconButton(
                            icon: const Icon(Icons.playlist_add_rounded),
                            tooltip:
                                AppLocalizations.of(context)!.addShoppingList,
                            onPressed: _addShoppingList,
                          ),
                        if (manageCategories &&
                            state.selectedShoppinglist?.id != null)
                          IconButton(
                            icon: const Icon(Icons.category_rounded),
                            tooltip: AppLocalizations.of(context)!
                                .shoppingListManageCategories,
                            onPressed: () => _manageCategories(
                              state.selectedShoppinglist!,
                            ),
                          ),
                        // Moving to another list also works offline
                        if ((!App.isOffline ||
                                state.shoppinglists.length > 1) &&
                            (state.selectedShoppinglist?.items.isNotEmpty ??
                                false))
                          IconButton(
                            icon: const Icon(Icons.drive_file_move_rounded),
                            tooltip: AppLocalizations.of(context)!.itemsSelect,
                            onPressed: () => _selectItems(state),
                          ),
                        // Checking off also works offline
                        if ((state.selectedShoppinglist?.items.isNotEmpty ??
                                false) ||
                            state.hasSharedItems)
                          IconButton(
                            icon: const Icon(Icons.checklist_rounded),
                            tooltip: AppLocalizations.of(context)!
                                .shoppingListCheckOffAll,
                            onPressed: () => _checkOffAll(state),
                          ),
                        TrailingIconTextButton(
                          onPressed: cubit.incrementSorting,
                          text: switch (state.sorting) {
                            ShoppinglistSorting.alphabetical =>
                              AppLocalizations.of(context)!.sortingAlphabetical,
                            ShoppinglistSorting.algorithmic =>
                              AppLocalizations.of(context)!.sortingAlgorithmic,
                            _ => AppLocalizations.of(context)!.category,
                          },
                          icon: const Icon(Icons.sort),
                        ),
                      ],
                    ),
                  ),
                );

                if (state is! SearchShoppinglistCubitState &&
                    state is! LoadingShoppinglistCubitState &&
                    (state.selectedShoppinglist?.items.isEmpty ?? true) &&
                    !state.hasSharedItems &&
                    ((state.selectedShoppinglist?.offeredRecentItems.isEmpty ??
                            true) ||
                        (App.settings.recentItemsCount == 0))) {
                  return Column(
                    children: [
                      header,
                      const Spacer(),
                      const Icon(Icons.remove_shopping_cart_rounded),
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.of(context)!.shoppingListEmpty,
                        textAlign: TextAlign.center,
                      ),
                      const Spacer(),
                    ],
                  );
                }
                return BlocBuilder<SettingsCubit, SettingsState>(
                  buildWhen: (previous, current) =>
                      previous.shoppingListListView !=
                          current.shoppingListListView ||
                      previous.listStyle != current.listStyle ||
                      previous.gridSize != current.gridSize,
                  builder: (context, settingsState) => PageTransitionSwitcher(
                    transitionBuilder: (
                      Widget child,
                      Animation<double> animation,
                      Animation<double> secondaryAnimation,
                    ) {
                      return SharedAxisTransition(
                        animation: animation,
                        secondaryAnimation: secondaryAnimation,
                        transitionType: SharedAxisTransitionType.vertical,
                        fillColor: Colors.transparent,
                        child: child,
                      );
                    },
                    child: (state is SearchShoppinglistCubitState)
                        ? RefreshIndicator(
                            onRefresh: cubit.refresh,
                            child: CustomScrollView(
                              primary: true,
                              slivers: [
                                SliverItemGridList(
                                  shoppingListStyle: ShoppingListStyle(
                                    listStyle: settingsState.listStyle,
                                    isList: settingsState.shoppingListListView,
                                    gridSize: settingsState.gridSize,
                                  ),
                                  items: state.result,
                                  // all items are found, but only the
                                  // categories of this list are offered
                                  categories: state.selectedShoppinglist
                                          ?.offeredCategories(
                                              state.categories) ??
                                      state.categories,
                                  shoppingList: state.selectedShoppinglist,
                                  onRefresh: () => cubit.refresh(),
                                  selected: (item) =>
                                      item is ShoppinglistItem &&
                                      (App.settings.shoppingListTapToRemove ||
                                          !state.selectedListItems
                                              .contains(item)),
                                  isLoading:
                                      state is LoadingShoppinglistCubitState,
                                  onPressed: Nullable((Item item) {
                                    if (item is ShoppinglistItem) {
                                      if (App
                                          .settings.shoppingListTapToRemove) {
                                        cubit.remove(item);
                                      } else {
                                        cubit.selectItem(item);
                                      }
                                    } else {
                                      cubit.add(item);
                                    }
                                  }),
                                ),
                                const SliverSafeArea(
                                  top: false,
                                  sliver: SliverToBoxAdapter(
                                    child: SizedBox.shrink(),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : NestedScrollView(
                            headerSliverBuilder:
                                (context, innerBoxIsScrolled) => [
                              SliverToBoxAdapter(child: header),
                            ],
                            body: RefreshIndicator(
                              onRefresh: cubit.refresh,
                              displacement: 0,
                              child: PageTransitionSwitcher(
                                transitionBuilder: (
                                  Widget child,
                                  Animation<double> animation,
                                  Animation<double> secondaryAnimation,
                                ) {
                                  return SharedAxisTransition(
                                    animation: animation,
                                    secondaryAnimation: secondaryAnimation,
                                    transitionType:
                                        SharedAxisTransitionType.vertical,
                                    fillColor: Colors.transparent,
                                    child: child,
                                  );
                                },
                                child: CustomScrollView(
                                  key: PageStorageKey<int?>(
                                      state.selectedShoppinglistId),
                                  slivers: [
                                    SliverShopinglistItemView(
                                      shoppingListStyle: ShoppingListStyle(
                                        listStyle: settingsState.listStyle,
                                        isList:
                                            settingsState.shoppingListListView,
                                        gridSize: settingsState.gridSize,
                                      ),
                                      categories: state.categories,
                                      isLoading: state
                                          is LoadingShoppinglistCubitState,
                                      selectedListItems:
                                          state.selectedListItems,
                                      sorting: state.sorting,
                                      shoppingList: state.selectedShoppinglist,
                                      sharedLists: state.sharedShoppinglists,
                                      isSharedItemSelected: (shared, item) =>
                                          state.selectedSharedItems.any((e) =>
                                              e.shoppinglistId == shared.id &&
                                              (e.item.isSameItem(item) ||
                                                  e.item.name == item.name)),
                                      onSharedPressed: (shared, item) {
                                        if (App.settings
                                            .shoppingListTapToRemove) {
                                          cubit.removeShared(shared.id!, item);
                                        } else {
                                          cubit.selectSharedItem(
                                              shared.id!, item);
                                        }
                                      },
                                      onPressed: Nullable((Item item) {
                                        if (item is ShoppinglistItem) {
                                          if (App.settings
                                              .shoppingListTapToRemove) {
                                            cubit.remove(item);
                                          } else {
                                            cubit.selectItem(item);
                                          }
                                        } else {
                                          cubit.add(item);
                                        }
                                      }),
                                      onRecentPressed: Nullable(
                                        (ItemWithDescription item) =>
                                            cubit.addRecent(
                                          item,
                                          keepDescription: App.settings
                                              .recentItemsKeepDescription,
                                        ),
                                      ),
                                      onShowCategory: (category) async {
                                        if (!await cubit
                                                .showCategory(category) &&
                                            context.mounted) {
                                          showSnackbar(
                                            context: context,
                                            content: Text(
                                              AppLocalizations.of(context)!
                                                  .error,
                                            ),
                                          );
                                        }
                                      },
                                      onRefresh: cubit.refresh,
                                    ),
                                    const SliverSafeArea(
                                      top: false,
                                      sliver: SliverToBoxAdapter(
                                        child: SizedBox.shrink(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

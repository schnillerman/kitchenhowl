import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/household_add_update/household_update_cubit.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_categories_page.dart';
import 'package:kitchenowl/pages/settings_household/household_settings_shoppinglist_locations_page.dart';
import 'package:kitchenowl/widgets/dismissible_card.dart';
import 'package:kitchenowl/widgets/shared_list_marker.dart';
import 'package:reorderables/reorderables.dart';
import 'package:sliver_tools/sliver_tools.dart';

enum _ShoppinglistAction {
  rename,
  locations,
  categories,
  showInAll,
  setDefault,
  delete;
}

class HouseholdSettingsShoppinglistPage extends StatelessWidget {
  const HouseholdSettingsShoppinglistPage({super.key});

  static Future<bool> confirmDeleteShoppingList(
      BuildContext context, ShoppingList shoppinglist) async {
    return await askForConfirmation(
        context: context,
        title: Text(
          AppLocalizations.of(context)!.shoppingListDelete,
        ),
        content: SingleChildScrollView(
          child: ListBody(
            children: [
              Text(
                AppLocalizations.of(context)!.shoppingListDeleteConfirmation(
                  shoppinglist.name,
                ),
              ),
              if (shoppinglist.items.length > 0) const SizedBox(height: 20),
              if (shoppinglist.items.length > 0)
                Text(AppLocalizations.of(context)!
                    .shoppingListContainsEntries(shoppinglist.items.length))
            ],
          ),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final serverInfo = App.serverInfo;
    final shoppinglistOrdering = serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistOrdering;
    final shoppinglistDefault = serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistDefault;
    final shoppinglistCategoryOrdering =
        serverInfo is ConnectedServerInfoState &&
            serverInfo.shoppinglistCategoryOrdering;
    // servers with the Omni list have no switch per list
    final shoppinglistOmni =
        serverInfo is ConnectedServerInfoState && serverInfo.shoppinglistOmni;
    final shoppinglistShowInAll = serverInfo is ConnectedServerInfoState &&
        serverInfo.shoppinglistShowInAll &&
        !shoppinglistOmni;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Text(AppLocalizations.of(context)!.shoppingLists),
            actions: [
              if (shoppinglistOrdering)
                IconButton(
                  icon: const Icon(Icons.sort_by_alpha_rounded),
                  tooltip:
                      AppLocalizations.of(context)!.shoppingListSortAlphabetically,
                  onPressed: () async {
                    final ok = await BlocProvider.of<HouseholdUpdateCubit>(context)
                        .sortShoppingListsAlphabetically(
                            omniFirst: shoppinglistOmni);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(AppLocalizations.of(context)!.error)),
                      );
                    }
                  },
                ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: AppLocalizations.of(context)!.addShoppingList,
                onPressed: () async {
                  final res = await showDialog<String>(
                    context: context,
                    builder: (BuildContext context) {
                      return TextDialog(
                        title: AppLocalizations.of(context)!.addShoppingList,
                        doneText: AppLocalizations.of(context)!.add,
                        hintText: AppLocalizations.of(context)!.name,
                        isInputValid: (s) => s.isNotEmpty,
                      );
                    },
                  );
                  if (res != null) {
                    BlocProvider.of<HouseholdUpdateCubit>(context)
                        .addShoppingList(res);
                  }
                },
              ),
            ],
          ),
          if (shoppinglistOmni)
            SliverCrossAxisConstrained(
              maxCrossAxisExtent: 600,
              child: SliverToBoxAdapter(
                child: BlocBuilder<HouseholdUpdateCubit, HouseholdUpdateState>(
                  builder: (context, state) => _buildOmniSwitch(
                    context,
                    state,
                  ),
                ),
              ),
            ),
          SliverCrossAxisConstrained(
            maxCrossAxisExtent: 600,
            child: BlocBuilder<HouseholdUpdateCubit, HouseholdUpdateState>(
              buildWhen: (prev, curr) =>
                  prev.shoppingLists != curr.shoppingLists ||
                  prev is LoadingHouseholdUpdateState,
              builder: (context, state) {
                if (state is LoadingHouseholdUpdateState) {
                  return const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                // The default list cannot be deleted. It is flagged by the
                // server (fallback: lowest id) and can be anywhere in the order.
                final defaultId =
                    ShoppingList.defaultOf(state.shoppingLists)?.id;

                // the Omni list is always the first one and cannot be moved
                final shoppingLists = shoppinglistOmni
                    ? ShoppingList.omniFirst(state.shoppingLists)
                    : state.shoppingLists;
                final fixed = shoppinglistOmni
                    ? shoppingLists.where((e) => e.isOmni).length
                    : 0;

                Widget buildShoppingList(BuildContext context, int i) {
                  final shoppingList = shoppingLists.elementAt(i);
                  final isDefault = shoppingList.id == defaultId;
                  // cannot be renamed or deleted and has no store locations
                  final isOmni = shoppinglistOmni && shoppingList.isOmni;

                  return DismissibleCard(
                    key: ValueKey<int?>(shoppingList.id),
                    isDismissable: !isDefault && !isOmni,
                    confirmDismiss: (direction) async =>
                        await confirmDeleteShoppingList(
                            context, shoppingList),
                    onDismissed: (direction) {
                      BlocProvider.of<HouseholdUpdateCubit>(context)
                          .deleteShoppingList(shoppingList);
                    },
                    title: isOmni
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            heightFactor: 1,
                            child: Tooltip(
                              message: shoppingList.name,
                              child: Icon(
                                sharedListIcon,
                                semanticLabel: shoppingList.name,
                              ),
                            ),
                          )
                        : Text(shoppingList.name),
                    subtitle: _buildSubtitle(
                      context,
                      shoppingList,
                      isDefault,
                      isOmni,
                    ),
                    displayDraggable: shoppinglistOrdering && !isOmni,
                    onTap: () async {
                      _handleAction(
                        context,
                        shoppingLists,
                        i,
                        await showKitchenOwlBottomSheet(
                          context: context,
                          showDragHandle: true,
                          builder: (context) => SafeArea(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Text(
                                      shoppingList.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ),
                                  const Divider(),
                                  if (shoppinglistShowInAll)
                                    SwitchListTile(
                                      key: const Key('showInAll'),
                                      title: Text(
                                        AppLocalizations.of(context)!
                                            .shoppingListShowInAll,
                                      ),
                                      subtitle: Text(
                                        AppLocalizations.of(context)!
                                            .shoppingListShowInAllDescription,
                                      ),
                                      value: shoppingList.showInAll,
                                      onChanged: (_) => Navigator.of(context)
                                          .pop(_ShoppinglistAction.showInAll),
                                    ),
                                  Wrap(
                                    alignment: WrapAlignment.start,
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (!isOmni)
                                        ActionChip(
                                          avatar:
                                              const Icon(Icons.edit_rounded),
                                          label: Text(
                                            AppLocalizations.of(context)!
                                                .rename,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(
                                                  _ShoppinglistAction.rename),
                                        ),
                                      if (!isOmni)
                                        ActionChip(
                                          avatar: const Icon(
                                              Icons.location_on_rounded),
                                          label: Text(
                                            AppLocalizations.of(context)!
                                                .shoppingListLocations,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(
                                                  _ShoppinglistAction
                                                      .locations),
                                        ),
                                      if (shoppinglistCategoryOrdering)
                                        ActionChip(
                                          avatar: const Icon(
                                              Icons.category_rounded),
                                          label: Text(
                                            AppLocalizations.of(context)!
                                                .shoppingListCategoryOrder,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(
                                                  _ShoppinglistAction
                                                      .categories),
                                        ),
                                      if (shoppinglistDefault &&
                                          !isDefault &&
                                          !shoppingList.hidden)
                                        ActionChip(
                                          avatar: const Icon(
                                              Icons.star_rounded),
                                          label: Text(
                                            AppLocalizations.of(context)!
                                                .shoppingListSetDefault,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(
                                                  _ShoppinglistAction
                                                      .setDefault),
                                        ),
                                      if (!isDefault && !isOmni)
                                        ActionChip(
                                          avatar: const Icon(
                                              Icons.delete_rounded),
                                          label: Text(
                                            AppLocalizations.of(context)!
                                                .delete,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(
                                                  _ShoppinglistAction
                                                      .delete),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }

                if (!shoppinglistOrdering) {
                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      childCount: shoppingLists.length,
                      buildShoppingList,
                    ),
                  );
                }

                final reorderableList = ReorderableSliverList(
                  onReorder: (oldIndex, newIndex) async {
                    final ok = await BlocProvider.of<HouseholdUpdateCubit>(
                            context)
                        .reorderShoppingList(
                      oldIndex,
                      newIndex,
                      omniFirst: shoppinglistOmni,
                    );
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(AppLocalizations.of(context)!.error)),
                      );
                    }
                  },
                  buildDraggableFeedback: (_, c, w) => ConstrainedBox(
                    constraints: c,
                    child: w,
                  ),
                  delegate: ReorderableSliverChildBuilderDelegate(
                    childCount: shoppingLists.length - fixed,
                    (context, i) => buildShoppingList(context, i + fixed),
                  ),
                );

                // outside of the reorderable list, so nothing moves before it
                return MultiSliver(
                  children: [
                    for (var i = 0; i < fixed; i++)
                      SliverToBoxAdapter(child: buildShoppingList(context, i)),
                    reorderableList,
                  ],
                );
              },
            ),
          ),
          const SliverBottomInset(),
        ],
      ),
    );
  }

  Widget? _buildSubtitle(
    BuildContext context,
    ShoppingList shoppingList,
    bool isDefault,
    bool isOmni,
  ) {
    final parts = [
      if (isDefault) '(${AppLocalizations.of(context)!.defaultWord})',
      // the Omni list has its own explanation below
      if (!isOmni && shoppingList.showInAll && !shoppingList.hidden)
        AppLocalizations.of(context)!.shoppingListShownInAll,
      if (shoppingList.hidden)
        AppLocalizations.of(context)!.shoppingListOmniHidden,
      if (shoppingList.locations.isNotEmpty)
        AppLocalizations.of(context)!
            .shoppingListLocationsCount(shoppingList.locations.length),
    ];

    final lines = [
      if (parts.isNotEmpty) parts.join(' · '),
      if (isOmni) AppLocalizations.of(context)!.shoppingListOmniExplanation,
    ];

    return lines.isEmpty ? null : Text(lines.join('\n'));
  }

  /// The switch that hides the Omni list, with its hint below. It is locked
  /// while the Omni list is the default list.
  Widget _buildOmniSwitch(BuildContext context, HouseholdUpdateState state) {
    final omni = state.shoppingLists.firstWhereOrNull((e) => e.isOmni);
    if (omni == null) return const SizedBox();
    final isDefault = ShoppingList.defaultOf(state.shoppingLists)?.id == omni.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('omniShown'),
          title: Text(AppLocalizations.of(context)!.shoppingListOmniShow),
          subtitle: Text(isDefault
              ? AppLocalizations.of(context)!.shoppingListOmniDefaultLocked
              : AppLocalizations.of(context)!.shoppingListOmniShowDescription),
          value: !omni.hidden,
          onChanged: isDefault
              ? null
              : (shown) => setOmniShown(context, omni, shown),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            AppLocalizations.of(context)!.shoppingListOmniHideHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  /// Shows or hides [omni]. Hiding asks first if it removes items.
  static Future<void> setOmniShown(
    BuildContext context,
    ShoppingList omni,
    bool shown,
  ) async {
    final cubit = BlocProvider.of<HouseholdUpdateCubit>(context);
    final count = omni.items.length;
    if (!shown &&
        count > 0 &&
        !await askForConfirmation(
          context: context,
          title: Text(AppLocalizations.of(context)!.shoppingListOmniHide),
          content: Text(AppLocalizations.of(context)!
              .shoppingListOmniHideConfirmation(count)),
          confirmText: AppLocalizations.of(context)!.remove,
        )) {
      return;
    }
    final ok = await cubit.setOmniListHidden(omni, !shown);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.error)),
      );
    }
  }

  //ignore: long-method
  Future<void> _handleAction(
    BuildContext context,
    List<ShoppingList> shoppingLists,
    int shoppingListIndex,
    _ShoppinglistAction? action,
  ) async {
    if (action == null) return;
    switch (action) {
      case _ShoppinglistAction.rename:
        final res = await showDialog<String>(
          context: context,
          builder: (BuildContext context) {
            return TextDialog(
              title: AppLocalizations.of(context)!.shoppingListEdit,
              doneText: AppLocalizations.of(context)!.rename,
              hintText: AppLocalizations.of(context)!.name,
              initialText: shoppingLists.elementAt(shoppingListIndex).name,
              isInputValid: (s) =>
                  s.trim().isNotEmpty &&
                  s != shoppingLists.elementAt(shoppingListIndex).name,
            );
          },
        );

        if (res != null) {
          BlocProvider.of<HouseholdUpdateCubit>(context).updateShoppingList(
            shoppingLists.elementAt(shoppingListIndex).copyWith(name: res),
          );
        }
        break;
      case _ShoppinglistAction.locations:
        final cubit = BlocProvider.of<HouseholdUpdateCubit>(context);
        Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => BlocProvider.value(
            value: cubit,
            child: HouseholdSettingsShoppinglistLocationsPage(
              shoppingListId: shoppingLists.elementAt(shoppingListIndex).id!,
            ),
          ),
        ));
        break;
      case _ShoppinglistAction.categories:
        final cubit = BlocProvider.of<HouseholdUpdateCubit>(context);
        Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => BlocProvider.value(
            value: cubit,
            child: HouseholdSettingsShoppinglistCategoriesPage(
              shoppingListId: shoppingLists.elementAt(shoppingListIndex).id!,
            ),
          ),
        ));
        break;
      case _ShoppinglistAction.showInAll:
        final shoppingList = shoppingLists.elementAt(shoppingListIndex);
        final ok = await BlocProvider.of<HouseholdUpdateCubit>(context)
            .updateShoppingList(
          shoppingList.copyWith(showInAll: !shoppingList.showInAll),
          updateShowInAll: true,
        );
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.error)),
          );
        }
        break;
      case _ShoppinglistAction.setDefault:
        final ok = await BlocProvider.of<HouseholdUpdateCubit>(context)
            .setDefaultShoppingList(shoppingLists.elementAt(shoppingListIndex));
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.error)),
          );
        }
        break;
      case _ShoppinglistAction.delete:
        if (await confirmDeleteShoppingList(
            context, shoppingLists.elementAt(shoppingListIndex))) {
          BlocProvider.of<HouseholdUpdateCubit>(context).deleteShoppingList(
            shoppingLists.elementAt(shoppingListIndex),
          );
        }
        break;
    }
  }
}

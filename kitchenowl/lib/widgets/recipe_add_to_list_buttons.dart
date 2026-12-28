import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:material_ui/material_ui.dart';

/// Buttons of the recipe view which add the selected ingredients to a
/// shopping list.
///
/// With more than one list the add button and the drop-down button which
/// chooses the target list and shows its name stand in one row, linked by a
/// ">". With one list only the add button is shown, over the full width.
class RecipeAddToListButtons extends StatelessWidget {
  /// Share of the row the add button may take at most, so that the list
  /// button keeps some room with large text
  static const maxAddShare = 0.55;

  final int selectedCount;
  final List<ShoppingList> shoppingLists;
  final ShoppingList? targetShoppingList;

  /// Adds the selected ingredients, null disables the add button.
  final Future<void> Function()? onAdd;

  /// Chooses the target list; it does not add anything.
  final void Function(ShoppingList shoppingList) onTargetSelected;

  const RecipeAddToListButtons({
    super.key,
    required this.selectedCount,
    required this.shoppingLists,
    required this.targetShoppingList,
    required this.onAdd,
    required this.onTargetSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (shoppingLists.length <= 1) {
      return SizedBox(
        width: double.infinity,
        child: LoadingElevatedButton(
          onPressed: selectedCount == 0 ? null : onAdd,
          child: Text(
            AppLocalizations.of(context)!.addNumberIngredients(selectedCount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * maxAddShare,
            ),
            child: LoadingFilledButton(
              onPressed: selectedCount == 0 ? null : onAdd,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_rounded, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      AppLocalizations.of(context)!
                          .numberIngredients(selectedCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // decoration only, the buttons say what they do
          const ExcludeSemantics(child: Icon(Icons.chevron_right_rounded)),
          Expanded(
            child: _TargetListButton(
              shoppingLists: shoppingLists,
              targetShoppingList: targetShoppingList,
              onSelected: onTargetSelected,
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens a drop-down of the lists and shows the name of the chosen one
class _TargetListButton extends StatelessWidget {
  final List<ShoppingList> shoppingLists;
  final ShoppingList? targetShoppingList;
  final void Function(ShoppingList shoppingList) onSelected;

  const _TargetListButton({
    required this.shoppingLists,
    required this.targetShoppingList,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.targetShoppingList;
    // keeps long names inside the screen
    final maxNameWidth = MediaQuery.sizeOf(context).width * 0.7;

    return MenuAnchor(
      menuChildren: [
        for (final list in shoppingLists)
          Semantics(
            selected: list.id == targetShoppingList?.id,
            child: MenuItemButton(
              leadingIcon: Icon(
                list.id == targetShoppingList?.id ? Icons.check_rounded : null,
              ),
              onPressed: () => onSelected(list),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxNameWidth),
                child: Text(
                  list.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
      ],
      builder: (context, controller, child) => Tooltip(
        message: label,
        child: OutlinedButton(
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  targetShoppingList?.name ?? label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_drop_down_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/shared_list_outline.dart';

class ShoppingListChoiceChip extends StatelessWidget {
  final ShoppingList shoppingList;
  final bool selected;
  final void Function(bool)? onSelected;

  const ShoppingListChoiceChip({
    super.key,
    required this.shoppingList,
    this.selected = false,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
      ),
      child: ChoiceChip(
        showCheckmark: false,
        label: Text(
          shoppingList.name +
              (shoppingList.items.isNotEmpty
                  ? " (${shoppingList.items.length})"
                  : ""),
          style: TextStyle(
            color: selected ? colorScheme.onPrimary : null,
          ),
        ),
        selected: selected,
        elevation: shoppingList.items.isNotEmpty ? 2 : 0,
        selectedColor: colorScheme.secondary,
        // The shared list has the amber outline of its items in other lists
        side: shoppingList.showInAll
            ? BorderSide(
                color: sharedListColor(context),
                width: sharedListOutlineWidth,
              )
            : null,
        onSelected: onSelected,
      ),
    );
  }
}

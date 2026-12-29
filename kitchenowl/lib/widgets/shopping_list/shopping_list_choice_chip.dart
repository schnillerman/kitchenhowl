import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/shared_list_marker.dart';

class ShoppingListChoiceChip extends StatelessWidget {
  final ShoppingList shoppingList;
  final bool selected;
  final void Function(bool)? onSelected;

  /// Shows the symbol of the shared list instead of its name (Omni list)
  final bool symbolOnly;

  const ShoppingListChoiceChip({
    super.key,
    required this.shoppingList,
    this.selected = false,
    this.onSelected,
    this.symbolOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected ? colorScheme.onPrimary : null;
    final count = shoppingList.items.isNotEmpty
        ? " (${shoppingList.items.length})"
        : "";

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
      ),
      child: ChoiceChip(
        showCheckmark: false,
        label: symbolOnly
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    sharedListIcon,
                    size: 18,
                    color: color,
                    semanticLabel: shoppingList.name,
                  ),
                  if (count.isNotEmpty)
                    Text(count, style: TextStyle(color: color)),
                ],
              )
            : Text(
                shoppingList.name + count,
                style: TextStyle(color: color),
              ),
        tooltip: symbolOnly ? shoppingList.name : null,
        selected: selected,
        elevation: shoppingList.items.isNotEmpty ? 2 : 0,
        selectedColor: colorScheme.secondary,
        // The shared list carries the symbol of its items in other lists
        avatar: shoppingList.showInAll && !symbolOnly
            ? Icon(
                sharedListIcon,
                color: color,
              )
            : null,
        onSelected: onSelected,
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:kitchenowl/widgets/dashed_outline.dart';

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
    // The shared list is amber like the outline of its items in other lists,
    // in a lighter shade while it is not selected
    final shared = shoppingList.showInAll;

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
            // dark text on the full amber, the theme's text on the light one
            color: selected
                ? (shared ? Colors.black : colorScheme.onPrimary)
                : (shared ? colorScheme.onSurface : null),
          ),
        ),
        selected: selected,
        elevation: shoppingList.items.isNotEmpty ? 2 : 0,
        backgroundColor: shared
            ? Color.alphaBlend(
                sharedListChipColor.withAlpha(80),
                colorScheme.surface,
              )
            : null,
        selectedColor: shared ? sharedListChipColor : colorScheme.secondary,
        onSelected: onSelected,
      ),
    );
  }
}

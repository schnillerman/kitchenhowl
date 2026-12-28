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
    // The shared list has the color of its items in other lists, in a lighter
    // shade while it is not selected
    final accent = shoppingList.showInAll ? sharedListColor(context) : null;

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
            color: selected
                ? (accent != null
                    ? colorScheme.onTertiary
                    : colorScheme.onPrimary)
                : null,
          ),
        ),
        selected: selected,
        elevation: shoppingList.items.isNotEmpty ? 2 : 0,
        backgroundColor: accent == null
            ? null
            : Color.alphaBlend(accent.withAlpha(128), colorScheme.surface),
        selectedColor: accent ?? colorScheme.secondary,
        onSelected: onSelected,
      ),
    );
  }
}

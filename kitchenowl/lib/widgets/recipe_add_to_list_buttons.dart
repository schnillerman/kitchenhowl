import 'dart:math' as math;

import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/shoppinglist.dart';
import 'package:material_ui/material_ui.dart';

/// Buttons of the recipe view which add the selected ingredients to a
/// shopping list.
///
/// With more than one list the add button stands above a drop-down button
/// which chooses the target list and shows its name. Both are left-aligned,
/// because list names can be long, and a slim curved arrow to their right
/// leads from the add button to the list it adds to. With one list only the
/// add button is shown, over the full width.
class RecipeAddToListButtons extends StatelessWidget {
  /// Key of the arrow between the two buttons
  static const arrowKey = ValueKey('recipeTargetListArrow');

  /// Vertical space between the two buttons
  static const gap = 8.0;

  /// Width of the strip to the right of the buttons which holds the arrow
  static const arrowWidth = 28.0;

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
    final addButton = LoadingElevatedButton(
      onPressed: selectedCount == 0 ? null : onAdd,
      child: Text(
        AppLocalizations.of(context)!.addNumberIngredients(selectedCount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    if (shoppingLists.length <= 1) {
      return SizedBox(width: double.infinity, child: addButton);
    }

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: CustomPaint(
        key: arrowKey,
        // decoration only, the buttons say what they do
        foregroundPainter: _TargetListArrowPainter(
          color: Theme.of(context).colorScheme.primary,
          textDirection: Directionality.of(context),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: arrowWidth),
          // both as wide as the wider one, so the arrow touches both
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                addButton,
                const SizedBox(height: gap),
                _TargetListButton(
                  shoppingLists: shoppingLists,
                  targetShoppingList: targetShoppingList,
                  onSelected: onTargetSelected,
                ),
              ],
            ),
          ),
        ),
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
        child: ElevatedButton(
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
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

/// Draws a slim arrow in the strip at the end of its area, from the middle
/// of the upper button down to the middle of the lower button.
///
/// The curve is the middle part of a half ellipse whose long axis is
/// vertical: its direction turns by 60 degrees, so it bends gently without
/// the sharp turns at the ends of a full half ellipse. Both buttons are
/// assumed to have the same height, which holds for one-line buttons.
class _TargetListArrowPainter extends CustomPainter {
  /// Total turn of the direction along the curve
  static const turn = math.pi / 3;

  /// Ratio of the short to the long axis of the ellipse
  static const axisRatio = 0.5;

  static const strokeWidth = 1.5;
  static const headLength = 6.0;
  static const headAngle = 0.5;

  /// Space between the buttons and the start of the arrow
  static const startOffset = 4.0;

  final Color color;
  final TextDirection textDirection;

  const _TargetListArrowPainter({
    required this.color,
    required this.textDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const gap = RecipeAddToListButtons.gap;
    const strip = RecipeAddToListButtons.arrowWidth;
    // middle of the upper and of the lower button
    final inset = (size.height - gap) / 4;
    final top = inset;
    final height = size.height - 2 * inset;
    if (height <= 0 || size.width < strip) return;

    if (textDirection == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    // ellipse x = a cos t, y = b sin t for t in [-t0, t0]; its direction
    // turns from vertical by atan(a / b * tan t), so turn / 2 at t0
    final t0 = math.atan(math.tan(turn / 2) / axisRatio);
    final b = height / (2 * math.sin(t0));
    final a = axisRatio * b;
    final x0 = size.width - strip + startOffset;
    // narrows the curve if the strip is too small for it (large text)
    final maxBulge = strip - startOffset - headLength;
    final bulge = a * (1 - math.cos(t0));
    final scaleX = bulge > maxBulge ? maxBulge / bulge : 1.0;
    final middle = top + height / 2;

    Offset point(double t) => Offset(
          x0 + scaleX * a * (math.cos(t) - math.cos(t0)),
          middle + b * math.sin(t),
        );

    const steps = 32;
    final path = Path()..moveTo(point(-t0).dx, point(-t0).dy);
    for (int i = 1; i <= steps; i++) {
      final p = point(-t0 + 2 * t0 * i / steps);
      path.lineTo(p.dx, p.dy);
    }

    final end = point(t0);
    // direction of the curve at its end
    final direction = math.atan2(b * math.cos(t0), -scaleX * a * math.sin(t0));
    for (final side in [-headAngle, headAngle]) {
      final back = direction + math.pi + side;
      path.moveTo(end.dx, end.dy);
      path.lineTo(
        end.dx + headLength * math.cos(back),
        end.dy + headLength * math.sin(back),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TargetListArrowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.textDirection != textDirection;
}

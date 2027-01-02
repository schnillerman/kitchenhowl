import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/item_icons.dart';

/// Marks the chip of the shared list and its items in other lists
const IconData sharedListIcon = ItemIcons.octopus;

/// Shows [sharedListIcon], an octopus reaching into every list, in the upper right corner of [child]
class SharedListMarker extends StatelessWidget {
  final Widget child;

  const SharedListMarker({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned(
            top: 6,
            right: 6,
            child: IgnorePointer(
              child: Icon(
                sharedListIcon,
                size: 18,
                // white on the dark theme, dark on the light one
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      );
}

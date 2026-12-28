import 'package:material_ui/material_ui.dart';

/// Marks the chip of the shared list and its items in other lists
const IconData sharedListIcon = Icons.link_rounded;

/// Shows the muted [sharedListIcon] in the upper right corner of [child]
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
                size: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
}

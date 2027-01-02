import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps every route of the app clear of the Android navigation bar.
///
/// The app draws edge to edge, so the system navigation bar (gesture bar or
/// three buttons) and, in landscape, display cutouts lie on top of the app.
/// Instead of relying on every page, dialog and bottom sheet to add these
/// insets itself, this widget lays out all of them above and beside the
/// system bars and fills the area of the bars with the surface color.
///
/// The insets it applies are removed from the [MediaQuery], so the insets that
/// pages still add for other platforms (for example `SliverBottomInset` or a
/// [SafeArea]) become zero and are never added twice. The status bar is left
/// to the pages: their app bars draw behind it.
class SystemBarsSafeArea extends StatelessWidget {
  final Widget child;

  /// Whether the insets are applied, by default only on Android
  final bool? enabled;

  const SystemBarsSafeArea({super.key, required this.child, this.enabled});

  /// Android is the only platform on which the app draws behind the
  /// navigation bar. iOS keeps its usual layout below the home indicator.
  static bool get appliesByDefault =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    if (!(enabled ?? appliesByDefault)) return child;

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: child,
      ),
    );
  }
}

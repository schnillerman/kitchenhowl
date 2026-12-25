import 'package:material_ui/material_ui.dart';

/// Last sliver of a scrollable page: keeps the content above the system
/// navigation bar, which a [CustomScrollView] does not do by itself
class SliverBottomInset extends StatelessWidget {
  const SliverBottomInset({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
    );
  }
}

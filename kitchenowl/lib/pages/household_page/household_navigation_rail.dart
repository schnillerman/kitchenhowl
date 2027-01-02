import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/enums/views_enum.dart';

import 'household_drawer.dart';

class HouseholdNavigationRail extends StatelessWidget {
  final bool extendedRail;
  final int selectedIndex;
  final List<ViewsEnum> pages;
  final void Function(BuildContext, ViewsEnum, ViewsEnum) onPageSelected;

  const HouseholdNavigationRail({
    super.key,
    required this.extendedRail,
    required this.selectedIndex,
    required this.pages,
    required this.onPageSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (extendedRail) {
      return HouseholdDrawer(
        onPageSelected: onPageSelected,
        pages: pages,
        selectedIndex: selectedIndex,
      );
    }

    return NavigationRail(
      extended: extendedRail,
      destinations: pages
          .map((e) => NavigationRailDestination(
                label: Text(e.toLocalizedString(context)),
                icon: Icon(e.toIcon(context)),
                selectedIcon: Icon(e.toSelectedIcon(context)),
              ))
          .toList(),
      selectedIndex: selectedIndex,
      onDestinationSelected: (i) => onPageSelected(
        context,
        pages[i],
        pages[selectedIndex],
      ),
    );
  }
}

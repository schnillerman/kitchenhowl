import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/cubits/household_cubit.dart';
import 'package:kitchenowl/enums/views_enum.dart';
import 'package:kitchenowl/widgets/household_image.dart';

class HouseholdDrawer extends StatelessWidget {
  final int selectedIndex;
  final List<ViewsEnum> pages;
  final void Function(BuildContext, ViewsEnum, ViewsEnum) onPageSelected;

  const HouseholdDrawer({
    super.key,
    required this.selectedIndex,
    required this.pages,
    required this.onPageSelected,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      selectedIndex: selectedIndex >= pages.length - 1 ? null : selectedIndex,
      onDestinationSelected: (i) => onPageSelected(
        context,
        pages[i],
        pages[selectedIndex],
      ),
      children: [
        BlocBuilder<HouseholdCubit, HouseholdState>(
          builder: (context, state) => Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.household.image != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: HouseholdImage(household: state.household),
                  ),
                Text(
                  state.household.name,
                  style: Theme.of(context).textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
        ...pages.where((e) => e != ViewsEnum.more).map(
          (ViewsEnum destination) {
            return NavigationDrawerDestination(
              label: Text(
                destination.toLocalizedString(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              icon: Icon(destination.toIcon(context)),
              selectedIcon: Icon(destination.toSelectedIcon(context)),
            );
          },
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 0, 28, 10),
          child: Divider(),
        ),
        NavigationDrawerDestination(
          icon: Icon(ViewsEnum.more.toIcon(context)),
          label: Text(
            ViewsEnum.more.toLocalizedString(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

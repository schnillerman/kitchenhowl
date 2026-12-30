import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kitchenowl/cubits/auth_cubit.dart';
import 'package:kitchenowl/cubits/household_list_cubit.dart';
import 'package:kitchenowl/helpers/localized_language.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/widgets/avatar_list.dart';
import 'package:kitchenowl/widgets/household_image.dart';
import 'package:kitchenowl/widgets/leave_household_dialog.dart';

class HouseholdCard extends StatelessWidget {
  final Household household;

  /// Whether this household is still open below the list
  final bool isOpenBelow;

  const HouseholdCard({
    super.key,
    required this.household,
    this.isOpenBelow = false,
  });

  @override
  Widget build(BuildContext context) {
    final user = BlocProvider.of<AuthCubit>(context).getUser();
    final member = household.member?.firstWhereOrNull(
      (m) => user?.id == m.id,
    );

    return Card(
      child: InkWell(
        onTap: () => context.go(
          '/household/${household.id}/${household.viewOrdering?.firstOrNull.toString()}',
          extra: household,
        ),
        onLongPress: () => showKitchenOwlBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.home_rounded),
                  title: Text(household.name),
                  subtitle: household.member == null
                      ? null
                      : Text(
                          "${AppLocalizations.of(ctx)!.members}: ${household.member!.length}",
                        ),
                ),
                const Divider(),
                ElevatedButton(
                  onPressed: member == null
                      ? null
                      : () async {
                          final cubit =
                              BlocProvider.of<HouseholdListCubit>(context);
                          final router = GoRouter.of(context);
                          Navigator.of(ctx).pop();
                          if (await leaveHousehold(context, household, member)) {
                            if (isOpenBelow) {
                              // no way back into the household which was left
                              router.go("/household");
                            } else {
                              await cubit.refresh();
                            }
                          }
                        },
                  child: Text(AppLocalizations.of(ctx)!.householdLeave),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (household.image?.isNotEmpty ?? false)
                    HouseholdImage(
                      household: household,
                      enableMembersTap: false,
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                    child: Text(
                      household.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (user != null &&
                      member != null &&
                      (household.featureExpenses ?? false) &&
                      member.balance != 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                      child: Text(
                        "${AppLocalizations.of(context)!.balances}: ${LocalizedLanguage.currencyFormat(currency: household.currency, locale: household.language).format(member.balance)}",
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            if (household.image?.isEmpty ?? true && household.member != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 16, 16, 0),
                child: AvatarList(
                  users: household.member!,
                  radius: 15,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

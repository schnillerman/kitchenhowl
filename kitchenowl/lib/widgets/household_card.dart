import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/auth_cubit.dart';
import 'package:kitchenowl/cubits/household_list_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/member.dart';
import 'package:kitchenowl/pages/household_update_page.dart';
import 'package:kitchenowl/widgets/avatar_list.dart';
import 'package:kitchenowl/widgets/household_image.dart';

enum _HouseholdAction { edit, leave, delete }

class HouseholdCard extends StatelessWidget {
  final Household household;

  const HouseholdCard({super.key, required this.household});

  @override
  Widget build(BuildContext context) {
    final user = BlocProvider.of<AuthCubit>(context).getUser();
    final member = household.member?.firstWhereOrNull(
      (m) => user?.id == m.id,
    );
    final canManage =
        !App.isOffline && user != null && household.hasAdminRights(user);

    return Card(
      child: InkWell(
        onTap: () => context.go(
          '/household/${household.id}/${household.viewOrdering?.firstOrNull.toString()}',
          extra: household,
        ),
        onLongPress: () => _showActions(context, member, canManage),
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
                        "${AppLocalizations.of(context)!.balances}: ${NumberFormat.simpleCurrency(locale: household.currency ?? household.language).format(member.balance)}",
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

  Future<void> _showActions(
    BuildContext context,
    Member? member,
    bool canManage,
  ) async {
    // The card can leave the tree during a refresh, so keep these first.
    final cubit = BlocProvider.of<HouseholdListCubit>(context);
    final navigator = Navigator.of(context);

    final action = await showKitchenOwlBottomSheet<_HouseholdAction>(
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
            ListTile(
              enabled: canManage,
              leading: const Icon(Icons.edit_rounded),
              title: Text(AppLocalizations.of(ctx)!.edit),
              onTap: () => Navigator.of(ctx).pop(_HouseholdAction.edit),
            ),
            ListTile(
              enabled: member != null,
              leading: const Icon(Icons.logout_rounded),
              title: Text(AppLocalizations.of(ctx)!.householdLeave),
              onTap: () => Navigator.of(ctx).pop(_HouseholdAction.leave),
            ),
            ListTile(
              enabled: canManage,
              leading: const Icon(Icons.delete_rounded),
              title: Text(AppLocalizations.of(ctx)!.householdDelete),
              iconColor: Theme.of(ctx).colorScheme.error,
              textColor: Theme.of(ctx).colorScheme.error,
              onTap: () => Navigator.of(ctx).pop(_HouseholdAction.delete),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case _HouseholdAction.edit:
        await navigator.push(
          MaterialPageRoute(
            builder: (ctx) => HouseholdUpdatePage(household: household),
          ),
        );
        await cubit.refresh();
      case _HouseholdAction.leave:
        if (member == null) return;
        final confirmed = await askForConfirmation(
          context: context,
          title: Text(AppLocalizations.of(context)!.householdLeave),
          content: Text(
            AppLocalizations.of(context)!
                .householdLeaveConfirmation(household.name),
          ),
          confirmText: AppLocalizations.of(context)!.householdLeave,
        );
        if (confirmed) await cubit.leaveHousehold(household, member);
      case _HouseholdAction.delete:
        final confirmed = await askForConfirmation(
          context: context,
          title: Text(AppLocalizations.of(context)!.householdDelete),
          content: Text(
            AppLocalizations.of(context)!
                .householdDeleteConfirmation(household.name),
          ),
          confirmText: AppLocalizations.of(context)!.householdDelete,
        );
        if (confirmed) await cubit.deleteHousehold(household);
    }
  }
}

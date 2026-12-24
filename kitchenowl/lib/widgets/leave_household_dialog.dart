import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/member.dart';
import 'package:kitchenowl/models/user.dart';
import 'package:kitchenowl/services/api/api_service.dart';

/// Whether the household stays without an admin if [userId] leaves it
bool isLastAdmin(List<Member> members, int userId) {
  final self = members.firstWhereOrNull((m) => m.id == userId);
  if (self == null) return false;
  final others = members.where((m) => m.id != userId);

  return others.isEmpty ||
      ((self.admin || self.owner) && !others.any((m) => m.admin || m.owner));
}

/// Asks [user] to confirm and removes them from [household].
/// Returns true only if the server confirmed that the user has left.
Future<bool> leaveHousehold(
  BuildContext context,
  Household household,
  User user,
) async {
  // The given household might come without or with outdated members
  final latest =
      (await ApiService.getInstance().getHousehold(household)).household;
  final current = latest ?? household;
  final members = current.member ?? const <Member>[];
  if (!context.mounted) return false;
  if (members.isEmpty) return _showError(context);

  bool deleteHousehold = false;
  if (isLastAdmin(members, user.id)) {
    final choice = await showDialog<LeaveHouseholdChoice>(
      context: context,
      builder: (context) => LeaveHouseholdDialog(
        members: members.where((m) => m.id != user.id).toList(),
      ),
    );
    if (choice == null) return false;

    final newAdmin = choice.newAdmin;
    if (newAdmin == null) {
      deleteHousehold = true;
    } else if (!await ApiService.getInstance().putHouseholdMember(
      current,
      newAdmin.copyWith(admin: true),
    )) {
      if (!context.mounted) return false;
      return _showError(context);
    }
  } else {
    final confirm = await askForConfirmation(
      context: context,
      title: Text(AppLocalizations.of(context)!.householdLeave),
      content: Text(
        AppLocalizations.of(context)!.householdLeaveConfirmation(current.name),
      ),
      confirmText: AppLocalizations.of(context)!.yes,
    );
    if (!confirm) return false;
  }

  final success = await ApiService.getInstance().removeHouseholdMember(
    current,
    user,
    deleteHousehold: deleteHousehold,
  );
  if (!success && context.mounted) return _showError(context);

  return success;
}

bool _showError(BuildContext context) {
  showSnackbar(
    context: context,
    content: Text(AppLocalizations.of(context)!.error),
  );

  return false;
}

class LeaveHouseholdChoice {
  /// The member who takes over, null to delete the household
  final Member? newAdmin;

  const LeaveHouseholdChoice.makeAdmin(Member this.newAdmin);

  const LeaveHouseholdChoice.delete() : newAdmin = null;
}

/// Shown instead of the plain confirmation if the last admin wants to leave
class LeaveHouseholdDialog extends StatefulWidget {
  /// All members except the one leaving
  final List<Member> members;

  const LeaveHouseholdDialog({super.key, required this.members});

  @override
  State<LeaveHouseholdDialog> createState() => _LeaveHouseholdDialogState();
}

class _LeaveHouseholdDialogState extends State<LeaveHouseholdDialog> {
  Member? newAdmin;

  @override
  Widget build(BuildContext context) {
    return KitchenOwlAlertDialog(
      title: Text(AppLocalizations.of(context)!.householdLeave),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppLocalizations.of(context)!.householdLeaveLastAdmin),
          if (widget.members.isNotEmpty) ...[
            const SizedBox(height: 16),
            DropdownButton<Member>(
              isExpanded: true,
              value: newAdmin,
              hint: Text(AppLocalizations.of(context)!.householdLeaveNewAdmin),
              items: [
                for (final member in widget.members)
                  DropdownMenuItem(
                    value: member,
                    child: Text(member.name),
                  ),
              ],
              onChanged: (member) => setState(() => newAdmin = member),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        if (widget.members.isNotEmpty)
          FilledButton(
            onPressed: newAdmin == null
                ? null
                : () => Navigator.of(context)
                    .pop(LeaveHouseholdChoice.makeAdmin(newAdmin!)),
            child: Text(AppLocalizations.of(context)!.householdLeaveMakeAdmin),
          ),
        FilledButton(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.all<Color>(Colors.redAccent),
            foregroundColor: WidgetStateProperty.all<Color>(Colors.white),
          ),
          onPressed: () => Navigator.of(context)
              .pop(const LeaveHouseholdChoice.delete()),
          child: Text(AppLocalizations.of(context)!.householdDelete),
        ),
      ],
    );
  }
}

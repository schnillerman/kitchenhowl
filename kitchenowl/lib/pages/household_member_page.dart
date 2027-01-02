import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kitchenowl/cubits/auth_cubit.dart';
import 'package:kitchenowl/cubits/household_member_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/member.dart';
import 'package:kitchenowl/models/user.dart';
import 'package:kitchenowl/pages/user_search_page.dart';
import 'package:kitchenowl/widgets/leave_household_dialog.dart';
import 'package:kitchenowl/widgets/settings_household/update_member_bottom_sheet.dart';
import 'package:kitchenowl/widgets/user_list_tile.dart';

class HouseholdMemberPage extends StatefulWidget {
  final Household household;

  const HouseholdMemberPage({super.key, required this.household});

  @override
  _HouseholdMemberPageState createState() => _HouseholdMemberPageState();
}

class _HouseholdMemberPageState extends State<HouseholdMemberPage> {
  late HouseholdMemberCubit cubit;
  late final TextEditingController nameController;

  @override
  void initState() {
    super.initState();
    cubit = HouseholdMemberCubit(widget.household);
    nameController = TextEditingController(text: widget.household.name);
  }

  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  bool _isSelf(Member member) =>
      member.id == BlocProvider.of<AuthCubit>(context).getUser()?.id;

  Future<void> _leave(Member member) async {
    final router = GoRouter.of(context);
    if (await leaveHousehold(context, widget.household, member)) {
      router.go("/household");
    } else if (mounted) {
      await cubit.refresh();
    }
  }

  Future<bool> _removeMember(Member member) async {
    final success = await cubit.removeMember(member);
    if (!success && mounted) {
      showSnackbar(
        context: context,
        content: Text(AppLocalizations.of(context)!.error),
      );
    }

    return success;
  }

  Future<bool> _putMember(Member member) async {
    final success = await cubit.putMember(member);
    if (!success && mounted) {
      final lastAdmin =
          !member.admin && isLastAdmin(cubit.state.member, member.id);
      await askForConfirmation(
        context: context,
        content: Text(
          lastAdmin
              ? AppLocalizations.of(context)!.lastAdminRequired
              : AppLocalizations.of(context)!.error,
        ),
        confirmText: AppLocalizations.of(context)!.okay,
        showCancel: false,
      );
    }

    return success;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HouseholdMemberCubit, HouseholdMemberState>(
      bloc: cubit,
      builder: (context, state) {
        final hasAdminRights = state.member
                .firstWhereOrNull(
                  (e) =>
                      e.id == BlocProvider.of<AuthCubit>(context).getUser()?.id,
                )
                ?.hasAdminRights() ??
            false;

        return Scaffold(
          appBar: AppBar(
            title: Text(AppLocalizations.of(context)!.members),
            actions: [
              if (hasAdminRights)
                LoadingIconButton(
                  icon: const Icon(Icons.add),
                  tooltip: AppLocalizations.of(context)!.memberAdd,
                  onPressed: () async {
                    final user = await Navigator.of(context)
                        .push<User>(MaterialPageRoute(
                      builder: (ctx) => UserSearchPage(
                        disabledUser: cubit.state.member,
                      ),
                    ));
                    if (user == null) return;

                    await _putMember(Member.fromUser(user));
                  },
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints.expand(width: 600),
              child: RefreshIndicator(
                onRefresh: cubit.refresh,
                child: CustomScrollView(
                  primary: true,
                  slivers: [
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        childCount: state.member.length,
                        (context, i) => Dismissible(
                          background: Container(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: Colors.redAccent,
                            ),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          secondaryBackground: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: Colors.redAccent,
                            ),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          key: ValueKey<Member>(state.member[i]),
                          confirmDismiss: (direction) async {
                            final member = state.member[i];
                            if (member.owner) return false;
                            if (_isSelf(member)) {
                              await _leave(member);
                              return false;
                            }

                            final confirm = await askForConfirmation(
                              context: context,
                              title: Text(
                                AppLocalizations.of(context)!.userDelete,
                              ),
                              confirmText: AppLocalizations.of(context)!.remove,
                              content: Text(
                                AppLocalizations.of(context)!
                                    .userDeleteConfirmation(member.name),
                              ),
                            );

                            // Only dismiss if the server removed the member
                            return confirm && await _removeMember(member);
                          },
                          child: UserListTile(
                            user: state.member[i],
                            markSelf: true,
                            trailing: state.member[i].hasAdminRights()
                                ? Icon(Icons.admin_panel_settings_rounded)
                                : null,
                            onTap: () async {
                              showKitchenOwlBottomSheet<void>(
                                context: context,
                                showDragHandle: true,
                                builder: (ctx) => UpdateMemberBottomSheet(
                                  member: state.member[i],
                                  allowEdit: hasAdminRights,
                                  putMember: _putMember,
                                  removeMember: (member) => _isSelf(member)
                                      ? _leave(member)
                                      : _removeMember(member),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

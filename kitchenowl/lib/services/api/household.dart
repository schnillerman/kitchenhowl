import 'dart:convert';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/member.dart';
import 'package:kitchenowl/models/user.dart';
import 'package:kitchenowl/services/api/api_service.dart';

extension HouseholdApi on ApiService {
  // Deleting a household with its recipes and lists takes the server longer
  // than the usual request: the app would count it as failed
  static const Duration _timeoutDeleteHousehold = Duration(seconds: 60);

  static const baseRoute = '/household';

  Future<List<Household>?> getAllHouseholds() async {
    final res = await get(baseRoute);
    if (res.statusCode != 200) return null;

    final body = List.from(jsonDecode(res.body));

    return body.map((e) => Household.fromJson(e)).toList();
  }

  Future<({Household? household, int statusCode})> getHousehold(
      Household household) async {
    final res = await get("$baseRoute/${household.id}");
    if (res.statusCode != 200)
      return (household: null, statusCode: res.statusCode);

    return (
      household: Household.fromJson(jsonDecode(res.body)),
      statusCode: 200,
    );
  }

  Future<bool> updateHousehold(Household household) async {
    final res = await post(
      '$baseRoute/${household.id}',
      jsonEncode(household.toJson()),
    );

    return res.statusCode == 200;
  }

  Future<Household?> addHousehold(Household household) async {
    final res = await post(
      baseRoute,
      jsonEncode(household.toJson()
        ..addAll({
          if (household.member != null)
            "member": household.member!.map((e) => e.id).toList(),
        })),
      timeout: const Duration(seconds: 30),
    );

    if (res.statusCode != 200) return null;

    return Household.fromJson(jsonDecode(res.body));
  }

  Future<bool> deleteHousehold(Household household) async {
    final res = await delete(
      '$baseRoute/${household.id}',
      timeout: _timeoutDeleteHousehold,
    );

    return res.statusCode == 200;
  }

  /// The server refuses to leave a household without an admin, unless
  /// [deleteHousehold] confirms that the household gets deleted.
  Future<bool> removeHouseholdMember(
    Household household,
    User user, {
    bool deleteHousehold = false,
  }) async {
    final res = await delete(
      '$baseRoute/${household.id}/member/${user.id}'
      '${deleteHousehold ? '?delete_household=true' : ''}',
      timeout: deleteHousehold ? _timeoutDeleteHousehold : null,
    );

    return res.statusCode == 200;
  }

  Future<bool> putHouseholdMember(
    Household household,
    Member member,
  ) async {
    final res = await put(
      '$baseRoute/${household.id}/member/${member.id}',
      jsonEncode(member.toJson()),
    );

    return res.statusCode == 200;
  }
}

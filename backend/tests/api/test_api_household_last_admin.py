import pytest

from app.models import (
    Expense,
    Household,
    HouseholdMember,
    Item,
    Planner,
    Recipe,
    Shoppinglist,
    User,
)


def _user_id(client) -> int:
    return client.get("/api/user").get_json()["id"]


def _add_member(household_id: int, username: str, admin: bool = False) -> int:
    user = User.create(username, "password", username)
    member = HouseholdMember()
    member.household_id = household_id
    member.user_id = user.id
    member.admin = admin
    member.save()
    return user.id


def _assert_household_gone(household_id: int):
    assert Household.find_by_id(household_id) is None
    assert HouseholdMember.find_by_household(household_id) == []
    for model in [Shoppinglist, Item, Recipe, Planner, Expense]:
        assert model.query.filter(model.household_id == household_id).count() == 0


@pytest.mark.parametrize("with_other_member", [False, True])
def test_last_admin_leave_needs_confirmation(
    user_client_with_household, household_id, planned_recipe, with_other_member
):
    if with_other_member:
        _add_member(household_id, "other")
    user_id = _user_id(user_client_with_household)
    url = f"/api/household/{household_id}/member/{user_id}"

    for query in ["", "?delete_household=false"]:
        response = user_client_with_household.delete(url + query)
        assert response.status_code == 400

        assert Household.find_by_id(household_id) is not None
        assert HouseholdMember.find_by_ids(household_id, user_id).owner
        assert Recipe.find_by_id(planned_recipe) is not None


@pytest.mark.parametrize("with_other_member", [False, True])
def test_last_admin_leave_confirmed_deletes_household(
    user_client_with_household,
    household_id,
    shoppinglist_id_with_item,
    planned_recipe,
    with_other_member,
):
    if with_other_member:
        _add_member(household_id, "other")
    user_id = _user_id(user_client_with_household)
    response = user_client_with_household.post(
        f"/api/household/{household_id}/expense",
        json={
            "name": "expense",
            "amount": 10,
            "paid_by": {"id": user_id},
            "paid_for": [{"id": user_id}],
        },
    )
    assert response.status_code == 200

    response = user_client_with_household.delete(
        f"/api/household/{household_id}/member/{user_id}?delete_household=true"
    )
    assert response.status_code == 200
    _assert_household_gone(household_id)


def test_leave_with_another_admin_keeps_household(
    user_client_with_household, household_id
):
    other_id = _add_member(household_id, "other", admin=True)
    user_id = _user_id(user_client_with_household)

    response = user_client_with_household.delete(
        f"/api/household/{household_id}/member/{user_id}"
    )
    assert response.status_code == 200
    assert Household.find_by_id(household_id) is not None
    assert HouseholdMember.find_by_ids(household_id, user_id) is None
    assert HouseholdMember.find_by_ids(household_id, other_id).owner


def test_remove_non_admin_member(user_client_with_household, household_id):
    other_id = _add_member(household_id, "other")

    response = user_client_with_household.delete(
        f"/api/household/{household_id}/member/{other_id}"
    )
    assert response.status_code == 200
    assert HouseholdMember.find_by_ids(household_id, other_id) is None
    assert Household.find_by_id(household_id) is not None

import pytest

from app import db
from app.models import (
    Expense,
    File,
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


@pytest.mark.parametrize("by_server_admin", [False, True])
def test_account_deletion_promotes_oldest_member(
    user_client_with_household,
    household_id,
    admin_username,
    admin_password,
    by_server_admin,
):
    user_id = _user_id(user_client_with_household)
    first = User.create("first", "password", "first")
    second = User.create("second", "password", "second")
    # The oldest membership counts, not the oldest account
    for other in [second, first]:
        member = HouseholdMember()
        member.household_id = household_id
        member.user_id = other.id
        member.admin = False
        member.save()
    first_id, second_id = first.id, second.id

    if by_server_admin:
        response = user_client_with_household.post(
            "/api/auth",
            json={"username": admin_username, "password": admin_password},
        )
        token = response.get_json()["access_token"]
        response = user_client_with_household.delete(
            f"/api/user/{user_id}", headers={"Authorization": f"Bearer {token}"}
        )
    else:
        response = user_client_with_household.delete("/api/user")
    assert response.status_code == 200

    assert User.find_by_id(user_id) is None
    heir = HouseholdMember.find_by_ids(household_id, second_id)
    assert heir.admin and heir.owner
    assert not HouseholdMember.find_by_ids(household_id, first_id).admin


def test_account_deletion_deletes_empty_household(
    user_client_with_household, household_id, planned_recipe
):
    response = user_client_with_household.delete("/api/user")
    assert response.status_code == 200
    _assert_household_gone(household_id)


def test_demoting_the_last_admin_is_refused(user_client_with_household, household_id):
    # An admin who is not the owner, in a household without an owner
    user_id = _user_id(user_client_with_household)
    member = HouseholdMember.find_by_ids(household_id, user_id)
    member.owner = False
    member.admin = True
    member.save()
    _add_member(household_id, "other")

    response = user_client_with_household.put(
        f"/api/household/{household_id}/member/{user_id}", json={"admin": False}
    )
    assert response.status_code == 400
    assert HouseholdMember.find_by_ids(household_id, user_id).admin


def test_demoting_with_another_admin_works(user_client_with_household, household_id):
    other_id = _add_member(household_id, "other", admin=True)
    url = f"/api/household/{household_id}/member/{other_id}"

    response = user_client_with_household.put(url, json={"admin": False})
    assert response.status_code == 200
    assert not HouseholdMember.find_by_ids(household_id, other_id).admin


def test_delete_household_leaves_no_data(
    user_client_with_household,
    household_id,
    shoppinglist_id_with_item,
    item_id,
    planned_recipe,
):
    client = user_client_with_household
    user_id = _user_id(client)
    # Shopping list history
    response = client.delete(
        f"/api/shoppinglist/{shoppinglist_id_with_item}/item",
        json={"item_id": item_id},
    )
    assert response.status_code == 200
    response = client.post(
        f"/api/household/{household_id}/expense/categories", json={"name": "c", "color": 1}
    )
    assert response.status_code == 200
    response = client.post(
        f"/api/household/{household_id}/expense",
        json={
            "name": "expense",
            "amount": 10,
            "category": response.get_json()["id"],
            "paid_by": {"id": user_id},
            "paid_for": [{"id": user_id}],
        },
    )
    assert response.status_code == 200
    response = client.post(
        f"/api/household/{household_id}/recipe",
        json={"name": "tagged", "description": "", "tags": ["tag"]},
    )
    assert response.status_code == 200
    File(filename="photo.jpg", created_by=user_id).save()
    for owner in [
        Household.find_by_id(household_id),
        Recipe.find_by_id(planned_recipe),
    ]:
        owner.photo = "photo.jpg"
        owner.save()

    response = client.delete(f"/api/household/{household_id}")
    assert response.status_code == 200

    db.session.expire_all()
    remaining = {
        table.name
        for table in db.metadata.sorted_tables
        if db.session.query(table).count()
    }
    assert remaining <= {"user", "token", "settings", "oidc_link", "oidc_request"}

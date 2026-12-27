import pytest

from app.models import ShoppinglistCategory


@pytest.fixture
def categories(user_client_with_household, household_id):
    """Ids of three new categories"""
    return [
        user_client_with_household.post(
            f"/api/household/{household_id}/category", json={"name": name}
        ).get_json()["id"]
        for name in ("Bakery", "Dairy", "Frozen")
    ]


def _update(client, shoppinglist_id, **data):
    response = client.post(f"/api/shoppinglist/{shoppinglist_id}", json=data)
    assert response.status_code == 200
    return response.get_json()["category_ordering"]


def test_a_new_list_has_no_own_order(user_client_with_household, household_id):
    lists = user_client_with_household.get(
        f"/api/household/{household_id}/shoppinglist"
    ).get_json()

    assert lists[0]["category_ordering"] == []


def test_set_change_and_reset_the_order(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, b, c = categories

    assert _update(client, shoppinglist_id, category_ordering=[c, a, b]) == [c, a, b]
    assert _update(client, shoppinglist_id, category_ordering=[b, c]) == [b, c]
    # an update without the field, as older apps send it, keeps the order
    assert _update(client, shoppinglist_id, name="Renamed") == [b, c]
    assert _update(client, shoppinglist_id, category_ordering=[]) == []


def test_unknown_and_repeated_categories_are_ignored(
    user_client_with_household, shoppinglist_id, categories
):
    a, b, _ = categories

    ordering = _update(
        user_client_with_household,
        shoppinglist_id,
        category_ordering=[b, 999999, a, b],
    )

    assert ordering == [b, a]


def test_deleted_category_leaves_the_order(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, b, c = categories
    _update(client, shoppinglist_id, category_ordering=[a, b, c])

    assert client.delete(f"/api/category/{b}").status_code == 200

    assert _update(client, shoppinglist_id, name="Renamed") == [a, c]


def test_merged_category_keeps_its_position(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, b, c = categories
    _update(client, shoppinglist_id, category_ordering=[b, a])

    response = client.post(f"/api/category/{c}", json={"merge_category_id": b})
    assert response.status_code == 200

    assert _update(client, shoppinglist_id, name="Renamed") == [c, a]


def test_deleting_a_list_removes_its_order(
    user_client_with_household, household_id, categories
):
    client = user_client_with_household
    list_id = client.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": "Second"}
    ).get_json()["id"]
    _update(client, list_id, category_ordering=categories)

    assert client.delete(f"/api/shoppinglist/{list_id}").status_code == 200

    assert ShoppinglistCategory.query.count() == 0


def test_health_reports_shoppinglist_category_ordering(client):
    response = client.get("/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")

    assert response.status_code == 200
    assert response.get_json()["shoppinglist_category_ordering"] is True

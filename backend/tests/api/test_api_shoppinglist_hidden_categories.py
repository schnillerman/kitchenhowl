import pytest

from app.models import ShoppinglistHiddenCategory


@pytest.fixture
def categories(user_client_with_household, household_id):
    """Ids of three new categories"""
    return [
        user_client_with_household.post(
            f"/api/household/{household_id}/category", json={"name": name}
        ).get_json()["id"]
        for name in ("Bakery", "Dairy", "Frozen")
    ]


@pytest.fixture
def second_list_id(user_client_with_household, household_id):
    return user_client_with_household.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": "Second"}
    ).get_json()["id"]


def _update(client, shoppinglist_id, **data):
    response = client.post(f"/api/shoppinglist/{shoppinglist_id}", json=data)
    assert response.status_code == 200
    return response.get_json()["hidden_categories"]


def _hidden(client, household_id, shoppinglist_id):
    lists = client.get(f"/api/household/{household_id}/shoppinglist").get_json()
    return next(e for e in lists if e["id"] == shoppinglist_id)["hidden_categories"]


def test_a_new_list_hides_no_category(user_client_with_household, household_id):
    lists = user_client_with_household.get(
        f"/api/household/{household_id}/shoppinglist"
    ).get_json()

    assert lists[0]["hidden_categories"] == []


def test_hide_and_show_categories(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, b, c = categories

    assert _update(client, shoppinglist_id, hidden_categories=[c, a]) == [a, c]
    assert _update(client, shoppinglist_id, hidden_categories=[c, b]) == [b, c]
    # an update without the field, as older apps send it, keeps the hidden ones
    assert _update(client, shoppinglist_id, name="Renamed") == [b, c]
    assert _update(client, shoppinglist_id, category_ordering=[c, b, a]) == [b, c]
    assert _update(client, shoppinglist_id, hidden_categories=[]) == []


def test_hiding_applies_to_one_list_only(
    user_client_with_household,
    household_id,
    shoppinglist_id,
    second_list_id,
    categories,
):
    client = user_client_with_household
    a, _, _ = categories

    _update(client, shoppinglist_id, hidden_categories=[a])

    assert _hidden(client, household_id, shoppinglist_id) == [a]
    assert _hidden(client, household_id, second_list_id) == []
    # the household keeps all categories
    names = [
        e["name"]
        for e in client.get(f"/api/household/{household_id}/category").get_json()
    ]
    assert {"Bakery", "Dairy", "Frozen"} <= set(names)


def test_a_new_category_is_visible_in_every_list(
    user_client_with_household,
    household_id,
    shoppinglist_id,
    second_list_id,
    categories,
):
    client = user_client_with_household
    a, b, _ = categories
    _update(client, shoppinglist_id, hidden_categories=[a])
    _update(client, second_list_id, hidden_categories=[b])

    client.post(f"/api/household/{household_id}/category", json={"name": "Spices"})

    assert _hidden(client, household_id, shoppinglist_id) == [a]
    assert _hidden(client, household_id, second_list_id) == [b]


def test_unknown_and_repeated_categories_are_ignored(
    user_client_with_household, shoppinglist_id, categories
):
    a, b, _ = categories

    hidden = _update(
        user_client_with_household,
        shoppinglist_id,
        hidden_categories=[b, 999999, a, b],
    )

    assert hidden == [a, b]


def test_renamed_category_stays_hidden(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, _, _ = categories
    _update(client, shoppinglist_id, hidden_categories=[a])

    response = client.post(f"/api/category/{a}", json={"name": "Bread"})
    assert response.status_code == 200

    assert _update(client, shoppinglist_id, name="Renamed") == [a]


def test_deleted_category_is_no_longer_hidden(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, b, c = categories
    _update(client, shoppinglist_id, hidden_categories=[a, b, c])

    assert client.delete(f"/api/category/{b}").status_code == 200

    assert _update(client, shoppinglist_id, name="Renamed") == [a, c]


def test_merged_category_is_hidden_only_where_both_were(
    user_client_with_household,
    shoppinglist_id,
    second_list_id,
    categories,
):
    client = user_client_with_household
    a, b, _ = categories
    _update(client, shoppinglist_id, hidden_categories=[a, b])
    _update(client, second_list_id, hidden_categories=[a])

    response = client.post(f"/api/category/{a}", json={"merge_category_id": b})
    assert response.status_code == 200

    assert _update(client, shoppinglist_id, name="Renamed") == [a]
    assert _update(client, second_list_id, name="Renamed") == []


def test_deleting_a_list_removes_its_hidden_categories(
    user_client_with_household, second_list_id, categories
):
    client = user_client_with_household
    _update(client, second_list_id, hidden_categories=categories)

    assert client.delete(f"/api/shoppinglist/{second_list_id}").status_code == 200

    assert ShoppinglistHiddenCategory.query.count() == 0


# Old clients (the upstream app v0.9.1 and KitchenHowl apps before #210) do not
# know hidden categories: they never send the field and must see every item.


def test_old_client_update_keeps_hidden_categories(
    user_client_with_household, shoppinglist_id, categories
):
    client = user_client_with_household
    a, _, _ = categories
    _update(client, shoppinglist_id, hidden_categories=[a])

    # payload of ShoppingList.toJsonWithLocations() in the upstream app v0.9.1
    response = client.post(
        f"/api/shoppinglist/{shoppinglist_id}",
        json={
            "name": "Hardware store",
            "locations": [
                {"name": "Store", "latitude": 48.1, "longitude": 11.5, "radius": 150}
            ],
        },
    )
    assert response.status_code == 200
    assert response.get_json()["hidden_categories"] == [a]
    # payload of ShoppingList.toJson()
    assert _update(client, shoppinglist_id, name="Hardware") == [a]


def test_old_client_sees_items_of_hidden_categories(
    user_client_with_household, household_id, shoppinglist_id, categories
):
    client = user_client_with_household
    a, _, _ = categories
    response = client.post(
        f"/api/shoppinglist/{shoppinglist_id}/add-item-by-name", json={"name": "Bread"}
    )
    assert response.status_code == 200
    item_id = response.get_json()["id"]
    response = client.post(f"/api/item/{item_id}", json={"category": {"id": a}})
    assert response.status_code == 200
    _update(client, shoppinglist_id, hidden_categories=[a])

    # the server filters nothing: items and recent items keep hidden categories
    lists = client.get(f"/api/household/{household_id}/shoppinglist").get_json()
    shoppinglist = next(e for e in lists if e["id"] == shoppinglist_id)
    assert [e["id"] for e in shoppinglist["items"]] == [item_id]
    items = client.get(f"/api/shoppinglist/{shoppinglist_id}/items").get_json()
    assert [e["id"] for e in items] == [item_id]

    response = client.delete(
        f"/api/shoppinglist/{shoppinglist_id}/item", json={"item_id": item_id}
    )
    assert response.status_code == 200
    lists = client.get(
        f"/api/household/{household_id}/shoppinglist", query_string={"recent_limit": 9}
    ).get_json()
    shoppinglist = next(e for e in lists if e["id"] == shoppinglist_id)
    assert [e["id"] for e in shoppinglist["recentItems"]] == [item_id]
    assert shoppinglist["recentItems"][0]["category"]["id"] == a


def test_export_and_import_ignore_hidden_categories(
    user_client_with_household, household_id, shoppinglist_id, categories
):
    client = user_client_with_household
    _update(client, shoppinglist_id, hidden_categories=categories)

    exported = client.get(f"/api/household/{household_id}/export").get_json()
    # the export schema is unchanged, so older servers can import it
    assert "hidden_categories" not in str(exported)
    user_id = client.get("/api/user").get_json()["id"]
    other_id = client.post(
        "/api/household", json={"name": "other", "member": [user_id]}
    ).get_json()["id"]
    response = client.post(f"/api/household/{other_id}/import", json=exported)
    assert response.status_code == 200

    lists = client.get(f"/api/household/{other_id}/shoppinglist").get_json()
    assert all(e["hidden_categories"] == [] for e in lists)


def test_deleting_a_household_removes_its_hidden_categories(
    user_client_with_household, household_id, shoppinglist_id, categories
):
    client = user_client_with_household
    _update(client, shoppinglist_id, hidden_categories=categories)

    assert client.delete(f"/api/household/{household_id}").status_code == 200

    assert ShoppinglistHiddenCategory.query.count() == 0

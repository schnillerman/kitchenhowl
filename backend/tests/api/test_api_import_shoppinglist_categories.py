import pytest


def _import(client, household_id, data):
    response = client.post(f"/api/household/{household_id}/import", json=data)
    assert response.status_code == 200


def _export(client, household_id):
    response = client.get(f"/api/household/{household_id}/export")
    assert response.status_code == 200
    return response.get_json()


def _add_list(client, household_id, name):
    response = client.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": name}
    )
    assert response.status_code == 200
    return response.get_json()["id"]


def _add_categories(client, household_id, names):
    for name in names:
        response = client.post(
            f"/api/household/{household_id}/category", json={"name": name}
        )
        assert response.status_code == 200


def _category_ids(client, household_id):
    return {
        c["name"]: c["id"]
        for c in client.get(f"/api/household/{household_id}/category").get_json()
    }


def _list(client, household_id, name):
    return next(
        s
        for s in client.get(f"/api/household/{household_id}/shoppinglist").get_json()
        if s["name"] == name
    )


def _names(client, household_id, list_name, field):
    names = {v: k for k, v in _category_ids(client, household_id).items()}
    return [names[i] for i in _list(client, household_id, list_name)[field]]


@pytest.fixture
def weekly(user_client_with_household, household_id):
    """A list "Weekly" and the categories Bakery, Dairy and Frozen"""
    _add_categories(
        user_client_with_household, household_id, ["Bakery", "Dairy", "Frozen"]
    )
    return _add_list(user_client_with_household, household_id, "Weekly")


def test_export_holds_the_category_settings_of_the_lists(
    user_client_with_household, household_id, weekly
):
    client = user_client_with_household
    ids = _category_ids(client, household_id)
    response = client.post(
        f"/api/shoppinglist/{weekly}",
        json={
            "category_ordering": [ids["Frozen"], ids["Bakery"]],
            "hidden_categories": [ids["Dairy"]],
        },
    )
    assert response.status_code == 200

    export = _export(client, household_id)

    # only lists with own settings are listed
    assert export["shoppinglist_category_ordering"] == [
        {"name": "Weekly", "categories": ["Frozen", "Bakery"]}
    ]
    assert export["shoppinglist_hidden_categories"] == [
        {"name": "Weekly", "categories": ["Dairy"]}
    ]
    # fields of their own, which older servers skip; the others keep their shape
    assert all(isinstance(name, str) for name in export["shoppinglists"])


def test_import_restores_the_settings_in_lists_of_the_same_name(
    user_client_with_household, household_id, weekly
):
    client = user_client_with_household
    _import(
        client,
        household_id,
        {
            "shoppinglist_category_ordering": [
                {"name": "Weekly", "categories": ["Frozen", "Unknown", "Bakery"]},
                {"name": "Missing list", "categories": ["Dairy"]},
            ],
            "shoppinglist_hidden_categories": [
                {"name": "Weekly", "categories": ["Dairy", "Unknown"]},
                {"name": "Missing list", "categories": ["Bakery"]},
            ],
        },
    )

    # unknown categories and lists are skipped
    assert _names(client, household_id, "Weekly", "category_ordering") == [
        "Frozen",
        "Bakery",
    ]
    assert _names(client, household_id, "Weekly", "hidden_categories") == ["Dairy"]


def test_export_round_trip_keeps_the_settings(
    user_client_with_household, household_id, weekly
):
    client = user_client_with_household
    ids = _category_ids(client, household_id)
    client.post(
        f"/api/shoppinglist/{weekly}",
        json={
            "category_ordering": [ids["Dairy"], ids["Frozen"]],
            "hidden_categories": [ids["Bakery"]],
        },
    )
    export = _export(client, household_id)

    response = client.post("/api/household", json={"name": "Moved"})
    assert response.status_code == 200
    target = response.get_json()["id"]
    _add_categories(client, target, ["Bakery", "Dairy", "Frozen"])
    _add_list(client, target, "Weekly")
    _import(client, target, export)

    moved = _export(client, target)
    assert (
        moved["shoppinglist_category_ordering"]
        == export["shoppinglist_category_ordering"]
    )
    assert (
        moved["shoppinglist_hidden_categories"]
        == export["shoppinglist_hidden_categories"]
    )


def test_file_without_the_fields_keeps_the_settings(
    user_client_with_household, household_id, weekly
):
    client = user_client_with_household
    ids = _category_ids(client, household_id)
    client.post(
        f"/api/shoppinglist/{weekly}",
        json={
            "category_ordering": [ids["Frozen"]],
            "hidden_categories": [ids["Dairy"]],
        },
    )

    # an export of an older server, or a file re-sent by an older app
    _import(
        client,
        household_id,
        {"items": [{"name": "Milk"}], "shoppinglists": ["Weekly"]},
    )

    assert _names(client, household_id, "Weekly", "category_ordering") == ["Frozen"]
    assert _names(client, household_id, "Weekly", "hidden_categories") == ["Dairy"]

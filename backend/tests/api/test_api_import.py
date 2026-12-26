from app.models import Item


def _import_item(client, household_id, item):
    response = client.post(
        f"/api/household/{household_id}/import", json={"items": [item]}
    )
    assert response.status_code == 200


def test_import_applies_the_category_of_the_file_to_existing_items(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import_item(client, household_id, {"name": "Milk", "category": "Fridge"})

    _import_item(client, household_id, {"name": "Milk", "category": "Dairy"})

    assert Item.find_by_name(household_id, "Milk").category.name == "Dairy"


def test_import_without_category_keeps_the_category_of_an_item(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import_item(client, household_id, {"name": "Milk", "category": "Dairy"})

    _import_item(client, household_id, {"name": "Milk"})

    assert Item.find_by_name(household_id, "Milk").category.name == "Dairy"


def _import(client, household_id, data):
    response = client.post(f"/api/household/{household_id}/import", json=data)
    assert response.status_code == 200


def _category_names(client, household_id):
    return [
        c["name"]
        for c in client.get(f"/api/household/{household_id}/category").get_json()
    ]


def _lists(client, household_id):
    return client.get(f"/api/household/{household_id}/shoppinglist").get_json()


def test_export_holds_the_category_order(user_client_with_household, household_id):
    client = user_client_with_household
    _import(client, household_id, {"categories": ["Frozen", "Bakery", "Dairy"]})
    lists = _lists(client, household_id)
    ids = {
        c["name"]: c["id"]
        for c in client.get(f"/api/household/{household_id}/category").get_json()
    }
    response = client.post(
        f"/api/shoppinglist/{lists[0]['id']}",
        json={"category_ordering": [ids["Dairy"], ids["Frozen"]]},
    )
    assert response.status_code == 200

    export = client.get(f"/api/household/{household_id}/export").get_json()

    assert export["categories"][:3] == ["Frozen", "Bakery", "Dairy"]
    assert export["shoppinglist_category_ordering"] == [
        {"name": lists[0]["name"], "categories": ["Dairy", "Frozen"]}
    ]


def test_import_restores_the_category_orders(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import(
        client,
        household_id,
        {
            "items": [{"name": "Milk", "category": "Dairy"}],
            "categories": ["Frozen", "Dairy", "Bakery"],
            "shoppinglists": ["Weekly"],
            "shoppinglist_category_ordering": [
                {"name": "Weekly", "categories": ["Bakery", "Unknown", "Frozen"]}
            ],
        },
    )

    assert _category_names(client, household_id)[:3] == ["Frozen", "Dairy", "Bakery"]
    names = {
        c["id"]: c["name"]
        for c in client.get(f"/api/household/{household_id}/category").get_json()
    }
    weekly = next(s for s in _lists(client, household_id) if s["name"] == "Weekly")
    assert [names[i] for i in weekly["category_ordering"]] == ["Bakery", "Frozen"]


def test_import_puts_other_categories_after_the_listed_ones(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import(client, household_id, {"categories": ["A", "B", "C"]})

    _import(client, household_id, {"categories": ["C", "A"]})

    names = _category_names(client, household_id)
    assert names[:2] == ["C", "A"]
    assert names.index("B") > 1


def test_export_round_trip_keeps_the_orders(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import(
        client,
        household_id,
        {
            "categories": ["Frozen", "Dairy"],
            "shoppinglists": ["Weekly"],
            "shoppinglist_category_ordering": [
                {"name": "Weekly", "categories": ["Dairy", "Frozen"]}
            ],
        },
    )
    export = client.get(f"/api/household/{household_id}/export").get_json()

    response = client.post("/api/household", json={"name": "Moved"})
    assert response.status_code == 200
    target = response.get_json()["id"]
    _import(client, target, export)

    assert client.get(f"/api/household/{target}/export").get_json()[
        "shoppinglist_category_ordering"
    ] == export["shoppinglist_category_ordering"]
    assert _category_names(client, target)[:2] == ["Frozen", "Dairy"]


def test_old_export_files_still_import(user_client_with_household, household_id):
    client = user_client_with_household
    before = _category_names(client, household_id)

    _import(
        client,
        household_id,
        {"items": [{"name": "Milk"}], "shoppinglists": ["Weekly"]},
    )

    assert _category_names(client, household_id) == before
    assert any(s["name"] == "Weekly" for s in _lists(client, household_id))


def _hidden_names(client, household_id, list_name):
    names = {
        c["id"]: c["name"]
        for c in client.get(f"/api/household/{household_id}/category").get_json()
    }
    shoppinglist = next(
        s for s in _lists(client, household_id) if s["name"] == list_name
    )
    return sorted(names[i] for i in shoppinglist["hidden_categories"])


def test_export_holds_the_hidden_categories(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import(
        client,
        household_id,
        {"categories": ["Dairy", "Frozen"], "shoppinglists": ["Weekly"]},
    )
    ids = {
        c["name"]: c["id"]
        for c in client.get(f"/api/household/{household_id}/category").get_json()
    }
    weekly = next(s for s in _lists(client, household_id) if s["name"] == "Weekly")
    response = client.post(
        f"/api/shoppinglist/{weekly['id']}",
        json={"hidden_categories": [ids["Frozen"]]},
    )
    assert response.status_code == 200

    export = client.get(f"/api/household/{household_id}/export").get_json()

    # only lists that hide something are listed
    assert export["shoppinglist_hidden_categories"] == [
        {"name": "Weekly", "categories": ["Frozen"]}
    ]
    # a field of its own, which older servers skip; the others keep their shape
    assert export["shoppinglist_category_ordering"] == []
    assert all(isinstance(name, str) for name in export["shoppinglists"])


def test_export_round_trip_keeps_the_hidden_categories(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import(
        client,
        household_id,
        {
            "categories": ["Frozen", "Dairy", "Bakery"],
            "shoppinglists": ["Weekly"],
            "shoppinglist_hidden_categories": [
                {"name": "Weekly", "categories": ["Bakery", "Unknown", "Frozen"]},
                {"name": "Missing list", "categories": ["Dairy"]},
            ],
        },
    )
    assert _hidden_names(client, household_id, "Weekly") == ["Bakery", "Frozen"]
    export = client.get(f"/api/household/{household_id}/export").get_json()

    response = client.post("/api/household", json={"name": "Moved"})
    assert response.status_code == 200
    target = response.get_json()["id"]
    _import(client, target, export)

    assert _hidden_names(client, target, "Weekly") == ["Bakery", "Frozen"]


def test_file_without_hidden_categories_keeps_them(
    user_client_with_household, household_id
):
    client = user_client_with_household
    data = {"categories": ["Dairy"], "shoppinglists": ["Weekly"]}
    _import(
        client,
        household_id,
        data
        | {
            "shoppinglist_hidden_categories": [
                {"name": "Weekly", "categories": ["Dairy"]}
            ]
        },
    )

    # an export of an older server, or re-sent by an older app
    _import(client, household_id, data)

    assert _hidden_names(client, household_id, "Weekly") == ["Dairy"]

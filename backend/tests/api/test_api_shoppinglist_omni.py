import pytest

from tests.api.conftest import OMNI_APP_HEADERS


def _lists(client, household_id, headers=OMNI_APP_HEADERS):
    """The lists as sent to the app of [headers], by default one knowing Omni"""
    response = client.get(
        f"/api/household/{household_id}/shoppinglist",
        query_string={"recent_limit": 9},
        headers=headers,
    )
    assert response.status_code == 200
    return {e["id"]: e for e in response.get_json()}


@pytest.fixture
def omni_id(user_client_with_household, household_id):
    omni = [
        e
        for e in _lists(user_client_with_household, household_id).values()
        if e["show_in_all"]
    ]
    assert len(omni) == 1
    return omni[0]["id"]


@pytest.fixture
def bakery(user_client_with_household, household_id):
    return user_client_with_household.post(
        f"/api/household/{household_id}/category", json={"name": "Bakery"}
    ).get_json()["id"]


def _update(client, shoppinglist_id, **data):
    return client.post(f"/api/shoppinglist/{shoppinglist_id}", json=data)


def _add(client, shoppinglist_id, name, category=None):
    response = client.post(
        f"/api/shoppinglist/{shoppinglist_id}/add-item-by-name", json={"name": name}
    )
    assert response.status_code == 200
    item_id = response.get_json()["id"]
    if category:
        response = client.post(
            f"/api/item/{item_id}", json={"category": {"id": category}}
        )
        assert response.status_code == 200
    return item_id


def _hide(client, shoppinglist_id, hidden=True):
    return client.post(
        f"/api/shoppinglist/{shoppinglist_id}/hidden", json={"hidden": hidden}
    )


def _hide_category(client, shoppinglist_id, category_id, hidden=True):
    return client.post(
        f"/api/shoppinglist/{shoppinglist_id}/category/{category_id}/hidden",
        json={"hidden": hidden},
    )


def _item_ids(entry, key="items"):
    return sorted(e["id"] for e in entry[key])


def test_a_new_household_has_an_omni_list_that_is_not_the_default(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    lists = _lists(user_client_with_household, household_id)

    assert lists[omni_id]["name"] == "Omni"
    assert lists[omni_id]["is_default"] is False
    assert lists[omni_id]["hidden"] is False
    assert lists[shoppinglist_id]["is_default"] is True
    assert lists[shoppinglist_id]["show_in_all"] is False
    # the Omni list is returned first, whatever its saved position
    assert list(lists) == [omni_id, shoppinglist_id]
    assert lists[omni_id]["ordering"] > lists[shoppinglist_id]["ordering"]


def test_the_omni_list_cannot_be_renamed_deleted_or_get_locations(
    user_client_with_household, household_id, omni_id
):
    client = user_client_with_household
    location = {"name": "Store", "latitude": 48.1, "longitude": 11.5, "radius": 150}

    assert _update(client, omni_id, name="Everywhere").status_code == 400
    assert _update(client, omni_id, name="Omni", locations=[location]).status_code == 400
    assert client.delete(f"/api/shoppinglist/{omni_id}").status_code == 400

    # what apps send with other changes is accepted: the same name, no locations
    assert _update(client, omni_id, name="Omni").status_code == 200
    assert _update(client, omni_id, name="Omni", locations=[]).status_code == 200
    assert _lists(client, household_id)[omni_id]["name"] == "Omni"


def test_the_omni_list_stays_first_when_another_list_is_moved_before_it(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household

    response = client.post(
        f"/api/household/{household_id}/shoppinglist/reorder",
        json={"ids": [shoppinglist_id, omni_id]},
    )
    assert response.status_code == 200

    lists = _lists(client, household_id)
    assert list(lists) == [omni_id, shoppinglist_id]
    assert lists[shoppinglist_id]["ordering"] < lists[omni_id]["ordering"]


def test_the_omni_list_can_be_moved_and_be_the_default(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household

    response = client.post(
        f"/api/household/{household_id}/shoppinglist/reorder",
        json={"ids": [omni_id, shoppinglist_id]},
    )
    assert response.status_code == 200
    assert client.post(f"/api/shoppinglist/{omni_id}/default").status_code == 200

    lists = _lists(client, household_id)
    assert list(lists) == [omni_id, shoppinglist_id]
    assert lists[omni_id]["is_default"] is True
    # the former default list can be deleted now, the Omni list still cannot
    assert client.delete(f"/api/shoppinglist/{omni_id}").status_code == 400
    assert client.delete(f"/api/shoppinglist/{shoppinglist_id}").status_code == 200


def test_the_flag_of_older_apps_does_not_move_the_omni_list(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household

    assert _update(client, shoppinglist_id, show_in_all=True).status_code == 200
    assert _update(client, omni_id, show_in_all=False).status_code == 200

    lists = _lists(client, household_id)
    assert lists[shoppinglist_id]["show_in_all"] is False
    assert lists[omni_id]["show_in_all"] is True


def test_hiding_the_omni_list_removes_its_items_as_recently_used(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household
    milk = _add(client, omni_id, "Milk")
    soap = _add(client, omni_id, "Soap")
    bread = _add(client, shoppinglist_id, "Bread")

    response = _hide(client, omni_id)
    assert response.status_code == 200
    assert response.get_json()["hidden"] is True

    lists = _lists(client, household_id)
    assert lists[omni_id]["hidden"] is True
    assert lists[omni_id]["items"] == []
    assert _item_ids(lists[omni_id], "recentItems") == sorted([milk, soap])
    # other lists keep their items
    assert _item_ids(lists[shoppinglist_id]) == [bread]

    # shown again, it stays empty
    assert _hide(client, omni_id, False).status_code == 200
    lists = _lists(client, household_id)
    assert lists[omni_id]["hidden"] is False
    assert lists[omni_id]["items"] == []


def test_a_hidden_omni_list_takes_items_of_older_apps(
    user_client_with_household, household_id, omni_id
):
    client = user_client_with_household
    assert _hide(client, omni_id).status_code == 200

    milk = _add(client, omni_id, "Milk")

    assert _item_ids(_lists(client, household_id)[omni_id]) == [milk]


def test_a_hidden_omni_list_is_returned_last(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household

    assert _hide(client, omni_id).status_code == 200
    assert list(_lists(client, household_id)) == [shoppinglist_id, omni_id]

    assert _hide(client, omni_id, False).status_code == 200
    assert list(_lists(client, household_id)) == [omni_id, shoppinglist_id]


def test_apps_without_omni_support_do_not_get_a_hidden_omni_list(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household
    # a shown Omni list is sent to every app, first
    assert list(_lists(client, household_id, {})) == [omni_id, shoppinglist_id]

    assert _hide(client, omni_id).status_code == 200
    assert list(_lists(client, household_id, {})) == [shoppinglist_id]
    assert list(_lists(client, household_id, {"Accept": "*/*"})) == [shoppinglist_id]
    assert list(_lists(client, household_id)) == [shoppinglist_id, omni_id]

    assert _hide(client, omni_id, False).status_code == 200
    assert list(_lists(client, household_id, {})) == [omni_id, shoppinglist_id]


def test_apps_without_omni_support_can_sort_without_the_hidden_omni_list(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household
    other = client.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": "Market"}
    ).get_json()["id"]
    url = f"/api/household/{household_id}/shoppinglist/reorder"
    ids = [other, shoppinglist_id]
    # a shown Omni list must be named
    assert client.post(url, json={"ids": ids}).status_code == 400

    assert _hide(client, omni_id).status_code == 200
    # an app that gets the list must name it
    response = client.post(url, json={"ids": ids}, headers=OMNI_APP_HEADERS)
    assert response.status_code == 400
    assert client.post(url, json={"ids": [other]}).status_code == 400

    assert client.post(url, json={"ids": ids}).status_code == 200
    assert list(_lists(client, household_id)) == [other, shoppinglist_id, omni_id]


def test_the_default_list_cannot_be_hidden(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household
    assert client.post(f"/api/shoppinglist/{omni_id}/default").status_code == 200
    milk = _add(client, omni_id, "Milk")

    assert _hide(client, omni_id).status_code == 400
    lists = _lists(client, household_id)
    assert lists[omni_id]["hidden"] is False
    assert _item_ids(lists[omni_id]) == [milk]


def test_a_hidden_omni_list_cannot_become_the_default(
    user_client_with_household, household_id, omni_id
):
    client = user_client_with_household
    assert _hide(client, omni_id).status_code == 200

    assert client.post(f"/api/shoppinglist/{omni_id}/default").status_code == 400
    assert _lists(client, household_id)[omni_id]["is_default"] is False


def test_only_the_omni_list_can_be_hidden(
    user_client_with_household, household_id, shoppinglist_id
):
    client = user_client_with_household
    other = client.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": "Market"}
    ).get_json()["id"]

    assert _hide(client, other).status_code == 400
    assert _hide(client, shoppinglist_id).status_code == 400
    assert _lists(client, household_id)[other]["hidden"] is False


def test_hiding_a_category_removes_its_items_from_that_list_only(
    user_client_with_household, household_id, shoppinglist_id, omni_id, bakery
):
    client = user_client_with_household
    bread = _add(client, shoppinglist_id, "Bread", bakery)
    batteries = _add(client, shoppinglist_id, "Batteries")
    _add(client, omni_id, "Bread")

    response = _hide_category(client, shoppinglist_id, bakery)
    assert response.status_code == 200
    assert response.get_json()["hidden_categories"] == [bakery]

    lists = _lists(client, household_id)
    # items without a category stay
    assert _item_ids(lists[shoppinglist_id]) == [batteries]
    assert _item_ids(lists[shoppinglist_id], "recentItems") == [bread]
    # the same item on the Omni list stays there
    assert _item_ids(lists[omni_id]) == [bread]
    assert lists[omni_id]["hidden_categories"] == []

    # shown again with the single command, nothing comes back
    response = _hide_category(client, shoppinglist_id, bakery, False)
    assert response.status_code == 200
    assert response.get_json()["hidden_categories"] == []
    assert _item_ids(_lists(client, household_id)[shoppinglist_id]) == [batteries]


def test_hiding_a_category_of_the_omni_list_removes_its_items(
    user_client_with_household, household_id, omni_id, bakery
):
    client = user_client_with_household
    _add(client, omni_id, "Bread", bakery)
    milk = _add(client, omni_id, "Milk")

    assert _hide_category(client, omni_id, bakery).status_code == 200

    assert _item_ids(_lists(client, household_id)[omni_id]) == [milk]


def test_saving_the_whole_set_never_removes_items(
    user_client_with_household, household_id, shoppinglist_id, bakery
):
    client = user_client_with_household
    bread = _add(client, shoppinglist_id, "Bread", bakery)

    # as older apps and apps for older servers save hidden categories
    response = _update(client, shoppinglist_id, hidden_categories=[bakery])
    assert response.status_code == 200

    lists = _lists(client, household_id)
    assert lists[shoppinglist_id]["hidden_categories"] == [bakery]
    assert _item_ids(lists[shoppinglist_id]) == [bread]


def test_hiding_keeps_the_other_hidden_categories(
    user_client_with_household, household_id, shoppinglist_id, bakery
):
    client = user_client_with_household
    dairy = client.post(
        f"/api/household/{household_id}/category", json={"name": "Dairy"}
    ).get_json()["id"]

    assert _hide_category(client, shoppinglist_id, dairy).status_code == 200
    response = _hide_category(client, shoppinglist_id, bakery)

    assert response.get_json()["hidden_categories"] == sorted([bakery, dairy])


def test_a_category_of_another_household_is_not_found(
    user_client_with_household, shoppinglist_id
):
    client = user_client_with_household
    other = client.post("/api/household", json={"name": "Other"}).get_json()["id"]
    foreign = client.post(
        f"/api/household/{other}/category", json={"name": "Foreign"}
    ).get_json()["id"]

    assert _hide_category(client, shoppinglist_id, foreign).status_code == 404
    assert _hide_category(client, shoppinglist_id, 9999).status_code == 404


def test_a_wrong_value_is_rejected(user_client_with_household, omni_id, bakery):
    client = user_client_with_household

    assert (
        client.post(f"/api/shoppinglist/{omni_id}/hidden", json={}).status_code
        == 400
    )
    assert (
        client.post(
            f"/api/shoppinglist/{omni_id}/category/{bakery}/hidden",
            json={"hidden": "sometimes"},
        ).status_code
        == 400
    )


def _import(client, household_id, data):
    response = client.post(f"/api/household/{household_id}/import", json=data)
    assert response.status_code == 200


def test_export_holds_the_omni_list(user_client_with_household, household_id, omni_id):
    client = user_client_with_household
    assert _hide(client, omni_id).status_code == 200

    export = client.get(f"/api/household/{household_id}/export").get_json()

    # read by older servers, which show the items of this list in all lists
    assert export["shoppinglists_shown_in_all"] == ["Omni"]
    assert export["omni_list_hidden"] is True
    assert "Omni" in export["shoppinglists"]


def test_export_round_trip_keeps_the_hidden_omni_list(
    user_client_with_household, household_id, omni_id
):
    client = user_client_with_household
    assert _hide(client, omni_id).status_code == 200
    export = client.get(f"/api/household/{household_id}/export").get_json()

    target = client.post("/api/household", json={"name": "Moved"}).get_json()["id"]
    _import(client, target, export)

    lists = _lists(client, target).values()
    # the Omni list of the new household is reused, not a second one created
    assert [e["name"] for e in lists if e["show_in_all"]] == ["Omni"]
    assert [e["hidden"] for e in lists if e["show_in_all"]] == [True]
    assert sorted(e["name"] for e in lists).count("Omni") == 1


def test_import_never_removes_items_nor_hides_the_default(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household
    milk = _add(client, omni_id, "Milk")

    _import(client, household_id, {"omni_list_hidden": True})
    lists = _lists(client, household_id)
    assert lists[omni_id]["hidden"] is True
    assert _item_ids(lists[omni_id]) == [milk]

    _import(client, household_id, {"omni_list_hidden": False})
    assert client.post(f"/api/shoppinglist/{omni_id}/default").status_code == 200
    _import(client, household_id, {"omni_list_hidden": True})
    assert _lists(client, household_id)[omni_id]["hidden"] is False


def test_import_of_older_files_keeps_the_omni_list(
    user_client_with_household, household_id, shoppinglist_id, omni_id
):
    client = user_client_with_household

    # a file of a server before the Omni list names another shared list
    _import(
        client,
        household_id,
        {"shoppinglists": ["Drugstore"], "shoppinglists_shown_in_all": ["Drugstore"]},
    )

    lists = _lists(client, household_id)
    assert [i for i, e in lists.items() if e["show_in_all"]] == [omni_id]
    others = sorted(e["name"] for e in lists.values() if not e["show_in_all"])
    assert others == sorted(["Drugstore", lists[shoppinglist_id]["name"]])
